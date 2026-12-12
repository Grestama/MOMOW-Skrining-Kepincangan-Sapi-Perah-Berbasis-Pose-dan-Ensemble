import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../domain/bovine_feature_extractor.dart';

/// A real bovine gait trajectory from `assets/demo/sample_trajectories.json`.
class DemoTrajectorySample {
  const DemoTrajectorySample({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.frameCount,
    required this.rawCoordinates,
    required this.datasetLabel,
  });

  final String id;
  final String title;
  final String subtitle;
  final int frameCount;
  final List<List<double?>> rawCoordinates;
  final int datasetLabel;

  factory DemoTrajectorySample.fromJson(
    Map<String, dynamic> json,
    int index,
  ) {
    final raw = (json['raw_coordinates'] as List)
        .map<List<double?>>(
          (row) => (row as List)
              .map<double?>((v) => v == null ? null : (v as num).toDouble())
              .toList(),
        )
        .toList();
    final id = json['video'] as String;
    return DemoTrajectorySample(
      id: id,
      title: 'Sampel Langkah ${index + 1}',
      subtitle: 'Data riset rekaman samping (${raw.length} frame gerakan)',
      frameCount: raw.length,
      rawCoordinates: raw,
      datasetLabel: json['dataset_label'] as int,
    );
  }
}

/// Reference Python prediction entry used strictly for parity verification tests.
class ReferencePrediction {
  const ReferencePrediction({
    required this.video,
    required this.features,
    required this.probabilities,
    required this.selectedProbability,
    required this.selectedLabel,
  });

  final String video;
  final Float32List features;
  final Map<String, double> probabilities;
  final double selectedProbability;
  final int selectedLabel;

  factory ReferencePrediction.fromJson(Map<String, dynamic> json) {
    return ReferencePrediction(
      video: json['video'] as String,
      features: Float32List.fromList(
        (json['features'] as List).map((e) => (e as num).toDouble()).toList(),
      ),
      probabilities: (json['probabilities'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      ),
      selectedProbability: (json['selected_probability'] as num).toDouble(),
      selectedLabel: json['selected_label'] as int,
    );
  }
}

/// Loads real research trajectories & healthy baseline features from bundled demo assets.
class DemoTrajectoryRepository {
  DemoTrajectoryRepository({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<List<DemoTrajectorySample>> loadSamples() async {
    final text = await _bundle.loadString('assets/demo/sample_trajectories.json');
    final list = jsonDecode(text) as List<dynamic>;
    return [
      for (var i = 0; i < list.length; i++)
        DemoTrajectorySample.fromJson(list[i] as Map<String, dynamic>, i),
    ];
  }

  Future<List<ReferencePrediction>> loadReferencePredictions() async {
    final text = await _bundle.loadString('assets/demo/reference_predictions.json');
    final list = jsonDecode(text) as List<dynamic>;
    return list
        .map((e) => ReferencePrediction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Extracts real 144-feature baselines from healthy (`dataset_label == 0`) samples.
  Future<List<Float32List>> loadHealthyFeatureBaselines(
    BovineFeatureExtractor extractor,
  ) async {
    final samples = await loadSamples();
    return [
      for (final s in samples)
        if (s.datasetLabel == 0) extractor.extractAll(s.rawCoordinates).features,
    ];
  }
}
