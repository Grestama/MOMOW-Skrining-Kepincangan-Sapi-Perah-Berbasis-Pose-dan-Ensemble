import 'dart:convert';

import '../../../core/widgets/farm_illustrations.dart';
import '../../../core/widgets/momow_components.dart';

/// User-facing screening status in natural Bahasa Indonesia.
enum ExaminationStatus {
  normal(
    storageValue: 'normal',
    title: 'Tidak Terlihat Indikasi Kepincangan',
    shortLabel: 'Langkah Normal',
    tone: StatusTone.normal,
  ),
  indication(
    storageValue: 'indication',
    title: 'Ada Indikasi Kepincangan',
    shortLabel: 'Perlu Diperiksa',
    tone: StatusTone.concern,
  ),
  retakeNeeded(
    storageValue: 'retake_needed',
    title: 'Rekaman Perlu Diulang',
    shortLabel: 'Perlu Diulang',
    tone: StatusTone.attention,
  );

  const ExaminationStatus({
    required this.storageValue,
    required this.title,
    required this.shortLabel,
    required this.tone,
  });

  final String storageValue;
  final String title;
  final String shortLabel;
  final StatusTone tone;

  static ExaminationStatus fromStorage(String value) {
    return ExaminationStatus.values.firstWhere(
      (s) => s.storageValue == value,
      orElse: () => ExaminationStatus.retakeNeeded,
    );
  }
}

/// Saved examination entry in SQLite.
class ExaminationRecord {
  const ExaminationRecord({
    required this.id,
    required this.cattleId,
    required this.examinedAt,
    required this.status,
    required this.isDemo,
    this.demoSampleId,
    this.modelUsed,
    this.videoPath,
    this.highlightedRegions = const {},
    this.notes,
    required this.createdAt,
  });

  final String id;
  final String cattleId;
  final DateTime examinedAt;
  final ExaminationStatus status;
  final bool isDemo;
  final String? demoSampleId;
  final String? modelUsed;
  final String? videoPath;
  final Set<CowBodyRegion> highlightedRegions;
  final String? notes;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'cattle_id': cattleId,
        'examined_at': examinedAt.toIso8601String(),
        'status': status.storageValue,
        'is_demo': isDemo ? 1 : 0,
        'demo_sample_id': demoSampleId,
        'model_used': modelUsed,
        'video_path': videoPath,
        'highlighted_regions_json': jsonEncode(
          highlightedRegions.map((r) => r.name).toList(),
        ),
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
      };

  factory ExaminationRecord.fromMap(Map<String, dynamic> map) {
    final rawRegions = map['highlighted_regions_json'] as String?;
    final regions = <CowBodyRegion>{};
    if (rawRegions != null && rawRegions.isNotEmpty) {
      final decoded = jsonDecode(rawRegions) as List<dynamic>;
      for (final name in decoded) {
        final match = CowBodyRegion.values.where((r) => r.name == name);
        regions.addAll(match);
      }
    }
    return ExaminationRecord(
      id: map['id'] as String,
      cattleId: map['cattle_id'] as String,
      examinedAt: DateTime.parse(map['examined_at'] as String),
      status: ExaminationStatus.fromStorage(map['status'] as String),
      isDemo: (map['is_demo'] as int? ?? 0) == 1,
      demoSampleId: map['demo_sample_id'] as String?,
      modelUsed: map['model_used'] as String?,
      videoPath: map['video_path'] as String?,
      highlightedRegions: regions,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

/// Examination joined with its cow's name, tag, and photo for timeline cards.
class ExaminationWithCattle {
  const ExaminationWithCattle({
    required this.record,
    required this.cattleName,
    required this.cattleTagNumber,
    this.cattlePhotoPath,
  });

  final ExaminationRecord record;
  final String cattleName;
  final String cattleTagNumber;
  final String? cattlePhotoPath;
}

/// Compact herd health summary displayed on Screen 03 (Home).
class HerdHealthSummary {
  const HerdHealthSummary({
    required this.totalCattle,
    required this.normalCount,
    required this.needsCheckCount,
  });

  final int totalCattle;
  final int normalCount;
  final int needsCheckCount;
}
