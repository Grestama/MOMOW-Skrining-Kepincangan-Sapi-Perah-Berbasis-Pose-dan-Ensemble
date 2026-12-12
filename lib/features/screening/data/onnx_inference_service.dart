import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'model_config_loader.dart';

/// Availability status of the ONNX screening engine.
enum InferenceStatus { uninitialized, ready, unavailable }

class InferenceAvailability {
  const InferenceAvailability._({
    required this.status,
    this.userMessage,
    this.technicalReason,
    this.validatedModels = const [],
  });

  const InferenceAvailability.ready(List<String> models)
      : this._(status: InferenceStatus.ready, validatedModels: models);

  const InferenceAvailability.unavailable({
    required String userMessage,
    String? technicalReason,
  }) : this._(
          status: InferenceStatus.unavailable,
          userMessage: userMessage,
          technicalReason: technicalReason,
        );

  final InferenceStatus status;
  final String? userMessage;
  final String? technicalReason;
  final List<String> validatedModels;

  bool get isReady => status == InferenceStatus.ready;
}

/// Output from real ONNX inference (never fabricated).
class InferenceResult {
  const InferenceResult({
    required this.predictedLabel,
    required this.selectedProbability,
    required this.modelProbabilities,
    required this.modeUsed,
    required this.positiveVotes,
  });

  /// 0 = Tidak Terlihat Indikasi Kepincangan, 1 = Ada Indikasi Kepincangan
  final int predictedLabel;
  final double selectedProbability;
  final Map<String, double> modelProbabilities;
  final ModelSelectionMode modeUsed;
  final int positiveVotes;

  bool get hasIndication => predictedLabel == 1;
}

/// Abstract inference engine enabling unit tests without native plugin binaries.
abstract interface class InferenceEngine {
  InferenceAvailability get availability;
  ModelConfig? get config;
  FeatureSchema? get schema;

  Future<InferenceAvailability> validateAndLoad({ModelAssetSource? assetSource});

  Future<InferenceResult> predict(
    Float32List features144, {
    ModelSelectionMode? mode,
  });

  Future<void> dispose();
}

/// Real ONNX Runtime Mobile/Desktop engine powered by `flutter_onnxruntime`.
///
/// IMPORTANT: Never reads the raw ONNX `label` output tensor because
/// `random_forest.onnx` stores `[-p, +p]` in probabilities which flips its raw
/// argmax label. Always reads `outputs[spec.output]` (`probabilities`) at
/// `spec.positiveClassIndex` (`1`), then applies `threshold` and `label_rule`
/// from `model_config.json`.
class FlutterOnnxInferenceEngine implements InferenceEngine {
  FlutterOnnxInferenceEngine({
    ModelConfigLoader? configLoader,
    OnnxRuntime? runtime,
  })  : _configLoader = configLoader ?? const ModelConfigLoader(),
        _runtime = runtime ?? OnnxRuntime();

  final ModelConfigLoader _configLoader;
  final OnnxRuntime _runtime;

  InferenceAvailability _availability = const InferenceAvailability.unavailable(
    userMessage: 'Sistem analisis belum dimuat.',
  );
  ModelConfig? _config;
  FeatureSchema? _schema;
  final Map<String, OrtSession> _sessions = {};

  @override
  InferenceAvailability get availability => _availability;

  @override
  ModelConfig? get config => _config;

  @override
  FeatureSchema? get schema => _schema;

  @override
  Future<InferenceAvailability> validateAndLoad({
    ModelAssetSource? assetSource,
  }) async {
    if (_availability.isReady && _sessions.isNotEmpty) {
      return _availability;
    }

    final source = assetSource ?? BundleModelAssetSource();
    try {
      final loaded = await _configLoader.loadAndVerify(source);
      _config = loaded.config;
      _schema = loaded.schema;

      await _closeAllSessions();
      final validated = <String>[];

      for (final modelKey in loaded.config.activeModels) {
        final spec = loaded.config.models[modelKey]!;
        final session = await _runtime.createSessionFromAsset(spec.assetPath);

        if (!session.inputNames.contains(spec.inputName)) {
          await session.close();
          throw StateError(
            'Input "${spec.inputName}" tidak ditemukan pada model ${spec.key}.',
          );
        }
        if (!session.outputNames.contains(spec.outputName)) {
          await session.close();
          throw StateError(
            'Output "${spec.outputName}" tidak ditemukan pada model ${spec.key}.',
          );
        }

        // Smoke validation run with zeroed 144-float32 vector
        final smokeProb = await _runSingleSession(
          session,
          spec,
          Float32List(loaded.schema.featureCount),
        );
        if (!smokeProb.isFinite) {
          await session.close();
          throw StateError(
            'Hasil uji kompatibilitas model ${spec.key} tidak valid.',
          );
        }

        _sessions[modelKey] = session;
        validated.add(modelKey);
      }

      _availability = InferenceAvailability.ready(validated);
      return _availability;
    } catch (e) {
      await _closeAllSessions();
      _availability = InferenceAvailability.unavailable(
        userMessage:
            'Model pemeriksaan belum tersedia atau tidak kompatibel di perangkat ini.',
        technicalReason: e.toString(),
      );
      return _availability;
    }
  }

  @override
  Future<InferenceResult> predict(
    Float32List features144, {
    ModelSelectionMode? mode,
  }) async {
    final cfg = _config;
    final sch = _schema;
    if (!_availability.isReady || cfg == null || sch == null) {
      throw StateError(
        _availability.userMessage ?? 'Model pemeriksaan belum siap.',
      );
    }
    if (features144.length != sch.featureCount) {
      throw ArgumentError(
        'Jumlah fitur harus ${sch.featureCount}, diterima ${features144.length}.',
      );
    }

    final effectiveMode =
        mode ?? ModelSelectionMode.fromKey(cfg.selectedModel);
    final keysToRun = switch (effectiveMode) {
      ModelSelectionMode.ensemble => cfg.activeModels,
      ModelSelectionMode.rf => const ['RF'],
      ModelSelectionMode.xgboost => const ['XGBoost'],
      ModelSelectionMode.lightgbm => const ['LightGBM'],
    };

    final probs = <String, double>{};
    for (final key in keysToRun) {
      final session = _sessions[key];
      final spec = cfg.models[key];
      if (session == null || spec == null) {
        throw StateError('Sesi model $key belum tersedia.');
      }
      probs[key] = await _runSingleSession(session, spec, features144);
    }

    final selectedProb =
        probs.values.reduce((a, b) => a + b) / probs.length;

    final votes = probs.values.where((p) => p >= cfg.threshold).length;
    final int predictedLabel;
    if (effectiveMode == ModelSelectionMode.ensemble &&
        cfg.labelRule.contains('hard_vote')) {
      final requiredVotes = _parseVoteThreshold(cfg.labelRule);
      predictedLabel = votes >= requiredVotes ? cfg.positiveClass : 0;
    } else {
      predictedLabel = selectedProb >= cfg.threshold ? cfg.positiveClass : 0;
    }

    return InferenceResult(
      predictedLabel: predictedLabel,
      selectedProbability: selectedProb,
      modelProbabilities: probs,
      modeUsed: effectiveMode,
      positiveVotes: votes,
    );
  }

  Future<double> _runSingleSession(
    OrtSession session,
    SingleModelSpec spec,
    Float32List features144,
  ) async {
    OrtValue? inputTensor;
    Map<String, OrtValue>? outputs;
    try {
      inputTensor = await OrtValue.fromList(features144, [1, features144.length]);
      outputs = await session.run({spec.inputName: inputTensor});
      final probTensor = outputs[spec.outputName];
      if (probTensor == null) {
        throw StateError('Output ${spec.outputName} kosong pada ${spec.key}.');
      }
      final flat = await probTensor.asFlattenedList();
      if (flat.length <= spec.positiveClassIndex) {
        throw StateError(
          'Panjang output probabilitas ${flat.length} kurang untuk indeks ${spec.positiveClassIndex}.',
        );
      }
      return (flat[spec.positiveClassIndex] as num).toDouble();
    } finally {
      await inputTensor?.dispose();
      if (outputs != null) {
        for (final val in outputs.values) {
          await val.dispose();
        }
      }
    }
  }

  int _parseVoteThreshold(String rule) {
    final match = RegExp(r'(\d+)').firstMatch(rule);
    return match != null ? int.parse(match.group(1)!) : 2;
  }

  Future<void> _closeAllSessions() async {
    for (final s in _sessions.values) {
      await s.close();
    }
    _sessions.clear();
  }

  @override
  Future<void> dispose() async {
    await _closeAllSessions();
  }
}
