import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:momow/features/screening/data/demo_trajectory_repository.dart';
import 'package:momow/features/screening/data/model_config_loader.dart';
import 'package:momow/features/screening/data/onnx_inference_service.dart';
import 'package:momow/features/screening/domain/bovine_feature_extractor.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Real flutter_onnxruntime parity against Python reference predictions',
      (tester) async {
    final engine = FlutterOnnxInferenceEngine();
    addTearDown(() async => engine.dispose());

    final availability = await engine.validateAndLoad();
    expect(
      availability.isReady,
      isTrue,
      reason: 'ONNX availability failed: ${availability.technicalReason}',
    );
    expect(availability.validatedModels, containsAll(['RF', 'XGBoost', 'LightGBM']));

    final demoRepo = DemoTrajectoryRepository();
    const extractor = BovineFeatureExtractor();
    final samples = await demoRepo.loadSamples();
    final refs = await demoRepo.loadReferencePredictions();

    expect(samples.length, 6);
    expect(refs.length, 6);

    for (var i = 0; i < samples.length; i++) {
      final sample = samples[i];
      final ref = refs[i];
      expect(sample.id, ref.video);

      // 1) Strict ONNX Runtime parity using reference features
      final strictResult = await engine.predict(
        ref.features,
        mode: ModelSelectionMode.ensemble,
      );
      expect(strictResult.predictedLabel, ref.selectedLabel);
      expect(
        (strictResult.selectedProbability - ref.selectedProbability).abs(),
        lessThan(1e-5),
      );
      for (final modelKey in ['RF', 'XGBoost', 'LightGBM']) {
        final err = (strictResult.modelProbabilities[modelKey]! -
                ref.probabilities[modelKey]!)
            .abs();
        expect(
          err,
          lessThan(1e-5),
          reason: 'Strict $modelKey mismatch on ${sample.id}: $err',
        );
      }

      // 2) End-to-end Dart feature extraction -> ONNX Runtime parity
      final extracted = extractor.extractAll(sample.rawCoordinates);
      final e2eResult = await engine.predict(
        extracted.features,
        mode: ModelSelectionMode.ensemble,
      );
      expect(e2eResult.predictedLabel, ref.selectedLabel);
      expect(
        (e2eResult.selectedProbability - ref.selectedProbability).abs(),
        lessThan(1e-2),
      );

      // 3) Individual model selection parity
      final xgbSingle = await engine.predict(
        ref.features,
        mode: ModelSelectionMode.xgboost,
      );
      expect(
        (xgbSingle.selectedProbability - ref.probabilities['XGBoost']!).abs(),
        lessThan(1e-5),
      );
    }
  });
}
