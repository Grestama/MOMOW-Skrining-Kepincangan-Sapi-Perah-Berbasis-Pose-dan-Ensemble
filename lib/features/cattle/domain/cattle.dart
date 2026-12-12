import '../../history/domain/examination_record.dart';

/// Dairy cow profile stored locally on the farmer's device.
class Cattle {
  const Cattle({
    required this.id,
    required this.name,
    required this.tagNumber,
    this.photoPath,
    required this.breed,
    this.ageMonths,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String tagNumber;
  final String? photoPath;
  final String breed;
  final int? ageMonths;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get formattedAge {
    if (ageMonths == null || ageMonths! <= 0) return 'Usia belum dicatat';
    final years = ageMonths! ~/ 12;
    final months = ageMonths! % 12;
    if (years == 0) return '$months bulan';
    if (months == 0) return '$years tahun';
    return '$years th $months bln';
  }

  Cattle copyWith({
    String? name,
    String? tagNumber,
    String? photoPath,
    bool clearPhoto = false,
    String? breed,
    int? ageMonths,
    bool clearAge = false,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Cattle(
      id: id,
      name: name ?? this.name,
      tagNumber: tagNumber ?? this.tagNumber,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      breed: breed ?? this.breed,
      ageMonths: clearAge ? null : (ageMonths ?? this.ageMonths),
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'tag_number': tagNumber,
        'photo_path': photoPath,
        'breed': breed,
        'age_months': ageMonths,
        'notes': notes,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Cattle.fromMap(Map<String, dynamic> map) {
    return Cattle(
      id: map['id'] as String,
      name: map['name'] as String,
      tagNumber: map['tag_number'] as String,
      photoPath: map['photo_path'] as String?,
      breed: map['breed'] as String,
      ageMonths: map['age_months'] as int?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}

/// Cattle paired with its most recent examination status for list/home views.
class CattleWithLatestStatus {
  const CattleWithLatestStatus({
    required this.cattle,
    this.latestStatus,
    this.lastExaminedAt,
  });

  final Cattle cattle;
  final ExaminationStatus? latestStatus;
  final DateTime? lastExaminedAt;
}
