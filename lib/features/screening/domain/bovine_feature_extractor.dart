import 'dart:math' as math;
import 'dart:typed_data';

/// Exact Dart reproduction of Python `preprocessing.py` and `feature_schema.json`.
///
/// Pipeline:
/// 1. Replace null / NaN / infinite values and linearly interpolate per column
///    with `limit_direction="both"`.
/// 2. Subtract per-frame centroid across the 9 anatomical keypoints.
/// 3. Divide by median radial Euclidean distance across all (frame, keypoint) points
///    (clamped to min 1e-6).
/// 4. Resample each of the 18 channels linearly onto 90 points in [0, 1] and cast float32.
/// 5. Compute first-frame-zero temporal deltas, stack [pose(18), delta(18)], and
///    aggregate [mean, std(ddof=0), p10(linear), p90(linear)] in statistic-major order.
class BovineFeatureExtractor {
  const BovineFeatureExtractor({
    this.sequenceLength = 90,
    this.coordinateCount = 18,
  });

  final int sequenceLength;
  final int coordinateCount;

  /// Preprocesses raw trajectory `[T, 18]` into flattened float32 `[90 * 18]`.
  Float32List preprocess(List<List<double?>> rawCoordinates) {
    final frameCount = rawCoordinates.length;
    if (frameCount < 2) {
      throw const FormatException(
        'Rekaman gerak minimal harus memiliki 2 frame koordinat.',
      );
    }

    // Build [T, 18] matrix in float64 and mark non-finite values as null.
    final matrix = List<List<double?>>.generate(frameCount, (t) {
      final row = rawCoordinates[t];
      if (row.length != coordinateCount) {
        throw FormatException(
          'Jumlah kolom koordinat pada frame $t harus $coordinateCount.',
        );
      }
      return List<double?>.generate(coordinateCount, (k) {
        final v = row[k];
        if (v == null || !v.isFinite) return null;
        return v;
      });
    });

    // Step 1: Linear interpolation per column with limit_direction="both".
    final clean = List<Float64List>.generate(
      frameCount,
      (_) => Float64List(coordinateCount),
    );
    for (var k = 0; k < coordinateCount; k++) {
      final validIndices = <int>[];
      for (var t = 0; t < frameCount; t++) {
        if (matrix[t][k] != null) validIndices.add(t);
      }
      if (validIndices.isEmpty) {
        throw FormatException(
          'Kolom koordinat ke-$k tidak memiliki nilai valid sama sekali.',
        );
      }

      final firstIdx = validIndices.first;
      final firstVal = matrix[firstIdx][k]!;
      for (var t = 0; t < firstIdx; t++) {
        clean[t][k] = firstVal;
      }

      for (var p = 0; p < validIndices.length - 1; p++) {
        final i0 = validIndices[p];
        final i1 = validIndices[p + 1];
        final v0 = matrix[i0][k]!;
        final v1 = matrix[i1][k]!;
        clean[i0][k] = v0;
        final span = i1 - i0;
        for (var t = i0 + 1; t < i1; t++) {
          clean[t][k] = v0 + (v1 - v0) * ((t - i0) / span);
        }
      }

      final lastIdx = validIndices.last;
      final lastVal = matrix[lastIdx][k]!;
      for (var t = lastIdx; t < frameCount; t++) {
        clean[t][k] = lastVal;
      }
    }

    // Step 2: Subtract frame centroid across the 9 (x, y) keypoints.
    final keypointCount = coordinateCount ~/ 2;
    final radialDistances = Float64List(frameCount * keypointCount);
    var distIdx = 0;
    for (var t = 0; t < frameCount; t++) {
      var sumX = 0.0;
      var sumY = 0.0;
      for (var kp = 0; kp < keypointCount; kp++) {
        sumX += clean[t][kp * 2];
        sumY += clean[t][kp * 2 + 1];
      }
      final meanX = sumX / keypointCount;
      final meanY = sumY / keypointCount;

      for (var kp = 0; kp < keypointCount; kp++) {
        final cx = clean[t][kp * 2] - meanX;
        final cy = clean[t][kp * 2 + 1] - meanY;
        clean[t][kp * 2] = cx;
        clean[t][kp * 2 + 1] = cy;
        radialDistances[distIdx++] = math.sqrt(cx * cx + cy * cy);
      }
    }

    // Step 3: Divide by median radial distance (min 1e-6).
    final sortedDistances = Float64List.fromList(radialDistances)..sort();
    final mid = sortedDistances.length ~/ 2;
    final median = sortedDistances.length.isOdd
        ? sortedDistances[mid]
        : 0.5 * (sortedDistances[mid - 1] + sortedDistances[mid]);
    final scale = math.max(median, 1e-6);

    for (var t = 0; t < frameCount; t++) {
      for (var k = 0; k < coordinateCount; k++) {
        clean[t][k] = clean[t][k] / scale;
      }
    }

    // Step 4: Resample linearly onto 90 points in [0, 1] and cast float32.
    final out = Float32List(sequenceLength * coordinateCount);
    final srcDenom = (frameCount - 1).toDouble();
    final dstDenom = (sequenceLength - 1).toDouble();

    for (var dstIdx = 0; dstIdx < sequenceLength; dstIdx++) {
      final dstPos = dstIdx / dstDenom;
      final scaledSrc = dstPos * srcDenom;
      final i0 = scaledSrc.floor().clamp(0, frameCount - 1);
      final i1 = math.min(i0 + 1, frameCount - 1);
      final frac = scaledSrc - i0;

      final rowOffset = dstIdx * coordinateCount;
      for (var k = 0; k < coordinateCount; k++) {
        final v0 = clean[i0][k];
        final v1 = clean[i1][k];
        out[rowOffset + k] = v0 + (v1 - v0) * frac;
      }
    }

    return out;
  }

  /// Extracts 144 float32 features from flattened `[90 * 18]` normalized pose.
  Float32List featurize(Float32List normalizedPose) {
    final expectedLen = sequenceLength * coordinateCount;
    if (normalizedPose.length != expectedLen) {
      throw FormatException(
        'Panjang pose ternormalisasi harus $expectedLen, bukan ${normalizedPose.length}.',
      );
    }

    final channels = coordinateCount * 2; // 18 pose + 18 delta = 36
    final combined = Float32List(sequenceLength * channels);

    for (var t = 0; t < sequenceLength; t++) {
      final srcRow = t * coordinateCount;
      final dstRow = t * channels;
      for (var k = 0; k < coordinateCount; k++) {
        final curr = normalizedPose[srcRow + k];
        combined[dstRow + k] = curr;
        if (t == 0) {
          combined[dstRow + coordinateCount + k] = 0.0;
        } else {
          final prev = normalizedPose[(t - 1) * coordinateCount + k];
          combined[dstRow + coordinateCount + k] = curr - prev;
        }
      }
    }

    // Statistic-major order: mean(36), std(36), p10(36), p90(36)
    final features = Float32List(channels * 4);
    final colValues = Float64List(sequenceLength);

    for (var c = 0; c < channels; c++) {
      var sum = 0.0;
      for (var t = 0; t < sequenceLength; t++) {
        final v = combined[t * channels + c];
        colValues[t] = v;
        sum += v;
      }
      final mean = sum / sequenceLength;

      var sqDiffSum = 0.0;
      for (var t = 0; t < sequenceLength; t++) {
        final d = colValues[t] - mean;
        sqDiffSum += d * d;
      }
      final std = math.sqrt(sqDiffSum / sequenceLength); // ddof = 0

      final sorted = Float64List.fromList(colValues)..sort();
      final p10 = _linearQuantile(sorted, 0.1);
      final p90 = _linearQuantile(sorted, 0.9);

      features[c] = mean;
      features[channels + c] = std;
      features[channels * 2 + c] = p10;
      features[channels * 3 + c] = p90;
    }

    return features;
  }

  /// Convenience wrapper: raw coordinates `[T, 18]` → 144 float32 features.
  ({Float32List normalizedPose, Float32List features}) extractAll(
    List<List<double?>> rawCoordinates,
  ) {
    final pose = preprocess(rawCoordinates);
    final features = featurize(pose);
    return (normalizedPose: pose, features: features);
  }

  static double _linearQuantile(Float64List sorted, double q) {
    final n = sorted.length;
    if (n == 1) return sorted[0];
    final pos = q * (n - 1);
    final lo = pos.floor();
    final hi = pos.ceil();
    if (lo == hi) return sorted[lo];
    final frac = pos - lo;
    return sorted[lo] + (sorted[hi] - sorted[lo]) * frac;
  }
}
