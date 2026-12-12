import 'dart:convert';
import 'dart:io';

import 'package:momow/features/screening/domain/bovine_feature_extractor.dart';

void main() {
  const extractor = BovineFeatureExtractor();
  final rawList = jsonDecode(
    File('assets/demo/sample_trajectories.json').readAsStringSync(),
  ) as List<dynamic>;

  final out = <Map<String, dynamic>>[];
  for (final item in rawList) {
    final map = item as Map<String, dynamic>;
    final rawCoords = (map['raw_coordinates'] as List)
        .map<List<double?>>(
          (row) => (row as List)
              .map<double?>((v) => v == null ? null : (v as num).toDouble())
              .toList(),
        )
        .toList();
    final extracted = extractor.extractAll(rawCoords);
    out.add({
      'video': map['video'],
      'features': extracted.features.toList(),
    });
  }
  stdout.write(jsonEncode(out));
}
