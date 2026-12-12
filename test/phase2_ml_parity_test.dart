import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:momow/features/screening/data/demo_trajectory_repository.dart';
import 'package:momow/features/screening/data/model_config_loader.dart';
import 'package:momow/features/screening/data/onnx_inference_service.dart';
import 'package:momow/features/screening/domain/anatomical_region_analyzer.dart';
import 'package:momow/features/screening/domain/bovine_feature_extractor.dart';
import 'package:momow/features/screening/domain/bovine_video_pipeline.dart';

class _FileModelAssetSource implements ModelAssetSource {
  _FileModelAssetSource({this.corruptAssetPath});

  final String? corruptAssetPath;

  @override
  Future<Uint8List> loadBytes(String assetPath) async {
    if (assetPath == corruptAssetPath) {
      return Uint8List.fromList([1, 2, 3, 4]);
    }
    final file = File(assetPath);
    if (!await file.exists()) {
      throw FileSystemException('Asset not found', assetPath);
    }
    return file.readAsBytes();
  }

  @override
  Future<String> loadString(String assetPath) => File(assetPath).readAsString();
}

class _StubInferenceEngine implements InferenceEngine {
  _StubInferenceEngine({
    required this.ready,
    this.rawVideoSupported = false,
  });

  final bool ready;
  final bool rawVideoSupported;
  static const Map<String, double> probs = {
    'RF': 0.9,
    'XGBoost': 0.92,
    'LightGBM': 0.95,
  };

  @override
  InferenceAvailability get availability => ready
      ? const InferenceAvailability.ready(['RF', 'XGBoost', 'LightGBM'])
      : const InferenceAvailability.unavailable(
          userMessage: 'Model tidak ditemukan.',
        );

  @override
  ModelConfig? get config => ModelConfig(
        selectedModel: 'MOMOW-Ensemble',
        models: const {},
        activeModels: const ['RF', 'XGBoost', 'LightGBM'],
        ensembleRule: 'equal weight arithmetic mean',
        threshold: 0.5,
        positiveClass: 1,
        labelRule: 'hard_vote >= 2',
        rawVideoSupported: rawVideoSupported,
        validationNote: 'test',
      );

  @override
  FeatureSchema? get schema => null;

  @override
  Future<InferenceAvailability> validateAndLoad({
    ModelAssetSource? assetSource,
  }) async =>
      availability;

  @override
  Future<InferenceResult> predict(
    Float32List features144, {
    ModelSelectionMode? mode,
  }) async {
    final mean = probs.values.reduce((a, b) => a + b) / probs.length;
    final votes = probs.values.where((p) => p >= 0.5).length;
    return InferenceResult(
      predictedLabel: votes >= 2 ? 1 : 0,
      selectedProbability: mean,
      modelProbabilities: probs,
      modeUsed: mode ?? ModelSelectionMode.ensemble,
      positiveVotes: votes,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  const extractor = BovineFeatureExtractor();

  group('Phase 2 — Python Preprocessing & Feature Parity', () {
    test('All 6 demo samples match Python reference 144 features within 1e-5', () async {
      final trajList = (jsonDecode(
        File('assets/demo/sample_trajectories.json').readAsStringSync(),
      ) as List)
          .asMap()
          .entries
          .map(
            (e) => DemoTrajectorySample.fromJson(
              e.value as Map<String, dynamic>,
              e.key,
            ),
          )
          .toList();

      final refList = (jsonDecode(
        File('assets/demo/reference_predictions.json').readAsStringSync(),
      ) as List)
          .map((e) => ReferencePrediction.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(trajList.length, 6);
      expect(refList.length, 6);

      var overallMaxErr = 0.0;
      for (var i = 0; i < trajList.length; i++) {
        final traj = trajList[i];
        final ref = refList[i];
        expect(traj.id, ref.video);

        final extracted = extractor.extractAll(traj.rawCoordinates);
        expect(extracted.features.length, 144);

        var maxErr = 0.0;
        for (var f = 0; f < 144; f++) {
          final err = (extracted.features[f] - ref.features[f]).abs();
          if (err > maxErr) maxErr = err;
        }
        if (maxErr > overallMaxErr) overallMaxErr = maxErr;
        expect(
          maxErr,
          lessThan(1e-5),
          reason: 'Feature parity error for sample ${traj.id} was $maxErr',
        );
      }
      // Verify finite positive parity
      expect(overallMaxErr, lessThan(1e-5));
    });

    test('Handles missing leading, interior, and trailing NaN coordinates identically', () {
      final row0 = List<double?>.filled(18, null);
      final row1 = List<double?>.generate(18, (k) => k.isEven ? 10.0 + k : 20.0 + k);
      final row2 = List<double?>.filled(18, double.nan);
      final row3 = List<double?>.generate(18, (k) => k.isEven ? 30.0 + k : 40.0 + k);
      final row4 = List<double?>.filled(18, double.infinity);

      final result = extractor.extractAll([row0, row1, row2, row3, row4]);
      expect(result.normalizedPose.length, 90 * 18);
      expect(result.features.length, 144);
      expect(result.features.every((v) => v.isFinite), isTrue);
    });

    test('Rejects trajectory with fewer than 2 frames or all-missing column', () {
      expect(
        () => extractor.preprocess([List<double?>.filled(18, 1.0)]),
        throwsFormatException,
      );
      final allNullCol = [
        List<double?>.filled(18, 1.0)..[3] = null,
        List<double?>.filled(18, 2.0)..[3] = null,
      ];
      expect(() => extractor.preprocess(allNullCol), throwsFormatException);
    });
  });

  group('Phase 2 — Config, Integrity, Anatomy & Pipeline Safety', () {
    test('ModelConfigLoader verifies SHA-256 and rejects tampered model assets', () async {
      const loader = ModelConfigLoader();
      final valid = await loader.loadAndVerify(_FileModelAssetSource());
      expect(valid.config.selectedModel, 'MOMOW-Ensemble');
      expect(valid.config.rawVideoSupported, isFalse);
      expect(valid.schema.featureCount, 144);

      expect(
        () => loader.loadAndVerify(
          _FileModelAssetSource(corruptAssetPath: 'assets/models/xgboost.onnx'),
        ),
        throwsFormatException,
      );
    });

    test('AnatomicalRegionAnalyzer returns observed regions without arbitrary scores', () {
      final trajJson = jsonDecode(
        File('assets/demo/sample_trajectories.json').readAsStringSync(),
      ) as List;
      final samples = [
        for (var i = 0; i < trajJson.length; i++)
          DemoTrajectorySample.fromJson(trajJson[i] as Map<String, dynamic>, i),
      ];

      final healthy = [
        for (final s in samples)
          if (s.datasetLabel == 0) extractor.extractAll(s.rawCoordinates).features,
      ];
      final lame = [
        for (final s in samples)
          if (s.datasetLabel == 1) extractor.extractAll(s.rawCoordinates).features,
      ];

      const analyzer = AnatomicalRegionAnalyzer();
      for (final f in lame) {
        final regions = analyzer.analyzeObservedRegions(
          sampleFeatures: f,
          healthyFeatureVectors: healthy,
        );
        expect(regions, isNotEmpty);
        expect(regions.length, lessThanOrEqualTo(2));
      }
    });

    test('Raw video pipeline refuses fake inference when bovine pose is unavailable', () async {
      final tempDir = await Directory.systemTemp.createTemp('momow_vid_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final fakeVideo = File('${tempDir.path}/sample.mp4')
        ..writeAsBytesSync(List<int>.filled(4096, 1));

      final orchestrator = ScreeningPipelineOrchestrator(
        inferenceEngine: _StubInferenceEngine(ready: true, rawVideoSupported: false),
        demoRepository: DemoTrajectoryRepository(),
      );

      final result = await orchestrator.evaluateRawVideo(
        videoPath: fakeVideo.path,
        duration: const Duration(seconds: 8),
        modelMode: ModelSelectionMode.ensemble,
      );

      expect(result.outcome, ScreeningOutcomeType.poseUnavailable);
      expect(result.isDemo, isFalse);
    });

    test('Missing/unavailable model engine returns honest modelUnavailable state', () async {
      final trajJson = jsonDecode(
        File('assets/demo/sample_trajectories.json').readAsStringSync(),
      ) as List;
      final sample0 = DemoTrajectorySample.fromJson(
        trajJson[0] as Map<String, dynamic>,
        0,
      );

      final orchestrator = ScreeningPipelineOrchestrator(
        inferenceEngine: _StubInferenceEngine(ready: false),
        demoRepository: DemoTrajectoryRepository(),
      );

      final result = await orchestrator.evaluateDemoSample(
        sample: sample0,
        modelMode: ModelSelectionMode.ensemble,
      );
      expect(result.outcome, ScreeningOutcomeType.modelUnavailable);
    });
  });
}
