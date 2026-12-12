import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

/// Selectable inference mode configurable for research validation.
enum ModelSelectionMode {
  ensemble('MOMOW-Ensemble', 'Gabungan Tiga Model'),
  rf('RF', 'Model A (RF)'),
  xgboost('XGBoost', 'Model B (XGB)'),
  lightgbm('LightGBM', 'Model C (LGBM)');

  const ModelSelectionMode(this.configKey, this.researchLabel);

  final String configKey;
  final String researchLabel;

  static ModelSelectionMode fromKey(String? key) {
    return ModelSelectionMode.values.firstWhere(
      (m) => m.configKey == key || m.name == key,
      orElse: () => ModelSelectionMode.ensemble,
    );
  }
}

/// Specification for one ONNX model entry from `model_config.json`.
class SingleModelSpec {
  const SingleModelSpec({
    required this.key,
    required this.assetPath,
    required this.inputName,
    required this.outputName,
    required this.positiveClassIndex,
    required this.expectedSha256,
  });

  final String key;
  final String assetPath;
  final String inputName;
  final String outputName;
  final int positiveClassIndex;
  final String expectedSha256;

  factory SingleModelSpec.fromJson(String key, Map<String, dynamic> json) {
    final rawFile = (json['file'] as String).replaceAll('\\', '/');
    final assetPath = rawFile.startsWith('assets/') ? rawFile : 'assets/$rawFile';
    return SingleModelSpec(
      key: key,
      assetPath: assetPath,
      inputName: json['input'] as String,
      outputName: json['output'] as String,
      positiveClassIndex: json['positive_class_index'] as int,
      expectedSha256: json['sha256'] as String,
    );
  }
}

/// Dynamic model configuration loaded from `assets/models/model_config.json`.
class ModelConfig {
  const ModelConfig({
    required this.selectedModel,
    required this.models,
    required this.activeModels,
    required this.ensembleRule,
    required this.threshold,
    required this.positiveClass,
    required this.labelRule,
    required this.rawVideoSupported,
    required this.validationNote,
  });

  final String selectedModel;
  final Map<String, SingleModelSpec> models;
  final List<String> activeModels;
  final String ensembleRule;
  final double threshold;
  final int positiveClass;
  final String labelRule;
  final bool rawVideoSupported;
  final String validationNote;

  factory ModelConfig.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'] as Map<String, dynamic>;
    final parsedModels = <String, SingleModelSpec>{};
    for (final entry in rawModels.entries) {
      parsedModels[entry.key] = SingleModelSpec.fromJson(
        entry.key,
        entry.value as Map<String, dynamic>,
      );
    }
    return ModelConfig(
      selectedModel: json['selected_model'] as String,
      models: parsedModels,
      activeModels: List<String>.from(json['active_models'] as List),
      ensembleRule: json['ensemble'] as String,
      threshold: (json['threshold'] as num).toDouble(),
      positiveClass: json['positive_class'] as int,
      labelRule: json['label_rule'] as String,
      rawVideoSupported: json['raw_video_supported'] as bool? ?? false,
      validationNote: json['validation'] as String? ?? '',
    );
  }
}

/// Feature schema metadata loaded from `assets/models/feature_schema.json`.
class FeatureSchema {
  const FeatureSchema({
    required this.featureNames,
    required this.coordinateColumns,
    required this.sequenceLength,
    required this.coordinateCount,
    required this.dtype,
    required this.statistics,
    required this.stdDdof,
    required this.quantileMethod,
  });

  final List<String> featureNames;
  final List<String> coordinateColumns;
  final int sequenceLength;
  final int coordinateCount;
  final String dtype;
  final List<String> statistics;
  final int stdDdof;
  final String quantileMethod;

  int get featureCount => featureNames.length;

  factory FeatureSchema.fromJson(Map<String, dynamic> json) {
    return FeatureSchema(
      featureNames: List<String>.from(json['feature_names'] as List),
      coordinateColumns: List<String>.from(json['coordinate_columns'] as List),
      sequenceLength: json['sequence_length'] as int,
      coordinateCount: json['coordinate_count'] as int,
      dtype: json['dtype'] as String,
      statistics: List<String>.from(json['statistics'] as List),
      stdDdof: json['std_ddof'] as int,
      quantileMethod: json['quantile_method'] as String,
    );
  }

  void validate() {
    if (coordinateCount != 18 || coordinateColumns.length != 18) {
      throw const FormatException('Skema koordinat harus berjumlah 18 kolom.');
    }
    if (sequenceLength != 90) {
      throw const FormatException('Panjang sekuens pose harus 90 frame.');
    }
    if (featureNames.length != 144) {
      throw const FormatException('Jumlah fitur model harus 144.');
    }
    if (dtype != 'float32') {
      throw FormatException('Tipe data fitur tidak didukung: $dtype');
    }
  }
}

/// Abstract asset reader so unit tests can load either AssetBundle or Filesystem.
abstract interface class ModelAssetSource {
  Future<String> loadString(String assetPath);
  Future<Uint8List> loadBytes(String assetPath);
}

class BundleModelAssetSource implements ModelAssetSource {
  BundleModelAssetSource([AssetBundle? bundle]) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  @override
  Future<String> loadString(String assetPath) => _bundle.loadString(assetPath);

  @override
  Future<Uint8List> loadBytes(String assetPath) async {
    final data = await _bundle.load(assetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

/// Loads and validates `model_config.json`, `feature_schema.json`, and ONNX SHA-256 digests.
class ModelConfigLoader {
  const ModelConfigLoader({
    this.configAssetPath = 'assets/models/model_config.json',
    this.schemaAssetPath = 'assets/models/feature_schema.json',
  });

  final String configAssetPath;
  final String schemaAssetPath;

  Future<({ModelConfig config, FeatureSchema schema})> loadAndVerify(
    ModelAssetSource source,
  ) async {
    final configJson = jsonDecode(await source.loadString(configAssetPath))
        as Map<String, dynamic>;
    final schemaJson = jsonDecode(await source.loadString(schemaAssetPath))
        as Map<String, dynamic>;

    final config = ModelConfig.fromJson(configJson);
    final schema = FeatureSchema.fromJson(schemaJson)..validate();

    if (config.activeModels.isEmpty) {
      throw const FormatException('Konfigurasi tidak memiliki model aktif.');
    }

    for (final modelKey in config.activeModels) {
      final spec = config.models[modelKey];
      if (spec == null) {
        throw FormatException('Spesifikasi model "$modelKey" tidak ditemukan.');
      }
      final bytes = await source.loadBytes(spec.assetPath);
      final actualHash = sha256.convert(bytes).toString();
      if (actualHash != spec.expectedSha256) {
        throw FormatException(
          'Integritas model ${spec.key} tidak sesuai SHA-256 yang diharapkan.',
        );
      }
    }

    return (config: config, schema: schema);
  }
}
