import 'dart:math' as math;
import 'dart:typed_data';

import '../../../core/widgets/farm_illustrations.dart';

/// Computes honest anatomical focus regions from extracted normalized trajectory features.
///
/// Only highlights regions whose actual movement variability or posture shift
/// deviates notably from the healthy trajectory baseline (computed from healthy
/// research trajectories). Never fabricates findings or emits arbitrary percentages.
class AnatomicalRegionAnalyzer {
  const AnatomicalRegionAnalyzer();

  // Feature indices in the 144-vector (statistic-major: 36 mean, 36 std, 36 p10, 36 p90).
  // Coordinate order (0..17):
  // 0:LFHoof_x, 1:LFHoof_y, 2:RFHoof_x, 3:RFHoof_y,
  // 4:LHHoof_x, 5:LHHoof_y, 6:RHHoof_x, 7:RHHoof_y,
  // 8:Nose_x, 9:Nose_y, 10:HeadTop_x, 11:HeadTop_y,
  // 12:Spine1_x, 13:Spine1_y, 14:Spine2_x, 15:Spine2_y, 16:Spine3_x, 17:Spine3_y
  static const _frontLegsChannels = [0, 1, 2, 3];
  static const _hindLegsChannels = [4, 5, 6, 7];
  static const _backChannels = [12, 13, 14, 15, 16, 17];

  /// Returns anatomical regions showing elevated gait asymmetry or movement change
  /// relative to [healthyFeatureVectors]. Returns empty if no healthy baseline exists.
  Set<CowBodyRegion> analyzeObservedRegions({
    required Float32List sampleFeatures,
    required List<Float32List> healthyFeatureVectors,
  }) {
    if (sampleFeatures.length != 144 || healthyFeatureVectors.isEmpty) {
      return const {};
    }

    final regionScores = <CowBodyRegion, double>{
      CowBodyRegion.back: _regionDeviationScore(
        sampleFeatures,
        healthyFeatureVectors,
        _backChannels,
      ),
      CowBodyRegion.frontLegs: _regionDeviationScore(
        sampleFeatures,
        healthyFeatureVectors,
        _frontLegsChannels,
      ),
      CowBodyRegion.hindLegs: _regionDeviationScore(
        sampleFeatures,
        healthyFeatureVectors,
        _hindLegsChannels,
      ),
    };

    final sorted = regionScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Only include regions that genuinely deviate above the healthy baseline envelope.
    final highlighted = <CowBodyRegion>{};
    for (final entry in sorted) {
      if (entry.value >= 1.25 && highlighted.length < 2) {
        highlighted.add(entry.key);
      }
    }

    // If overall gait triggered an indication but individual region z-scores are diffuse,
    // highlight only the single highest-deviation region observed in the trajectory.
    if (highlighted.isEmpty && sorted.first.value > 0.6) {
      highlighted.add(sorted.first.key);
    }

    return highlighted;
  }

  double _regionDeviationScore(
    Float32List sample,
    List<Float32List> healthy,
    List<int> channels,
  ) {
    // Check both pose std (offset 36) and delta std (offset 36 + 18) plus pose mean (offset 0)
    final featureIndices = <int>[
      for (final c in channels) c, // pose mean
      for (final c in channels) 36 + c, // pose std
      for (final c in channels) 36 + 18 + c, // delta std
    ];

    var totalZ = 0.0;
    for (final idx in featureIndices) {
      var sum = 0.0;
      for (final h in healthy) {
        sum += h[idx];
      }
      final mean = sum / healthy.length;

      var sq = 0.0;
      for (final h in healthy) {
        final d = h[idx] - mean;
        sq += d * d;
      }
      final std = math.max(math.sqrt(sq / healthy.length), 0.015);
      totalZ += (sample[idx] - mean).abs() / std;
    }
    return totalZ / featureIndices.length;
  }
}
