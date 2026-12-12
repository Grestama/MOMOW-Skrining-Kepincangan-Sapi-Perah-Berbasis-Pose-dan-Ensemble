import 'package:uuid/uuid.dart';

import '../../../core/database/momow_database.dart';
import '../../../core/storage/media_storage_service.dart';
import '../../history/domain/examination_record.dart';
import '../domain/cattle.dart';

class CattleRepository {
  CattleRepository({
    required MomowDatabase db,
    required MediaStorageService mediaStorage,
    Uuid? uuid,
  })  : _db = db,
        _mediaStorage = mediaStorage,
        _uuid = uuid ?? const Uuid();

  final MomowDatabase _db;
  final MediaStorageService _mediaStorage;
  final Uuid _uuid;

  Future<List<CattleWithLatestStatus>> listCattle({
    String query = '',
    ExaminationStatus? statusFilter,
  }) async {
    final database = await _db.database;
    final rows = await database.rawQuery('''
      SELECT c.*,
             (SELECT e.status FROM examinations e
              WHERE e.cattle_id = c.id
              ORDER BY e.examined_at DESC LIMIT 1) AS latest_status,
             (SELECT e.examined_at FROM examinations e
              WHERE e.cattle_id = c.id
              ORDER BY e.examined_at DESC LIMIT 1) AS last_examined_at
      FROM cattle c
      ORDER BY c.updated_at DESC
    ''');

    final normalizedQuery = query.trim().toLowerCase();
    final items = <CattleWithLatestStatus>[];
    for (final row in rows) {
      final cattle = Cattle.fromMap(row);
      final rawLatest = row['latest_status'] as String?;
      final latestStatus =
          rawLatest != null ? ExaminationStatus.fromStorage(rawLatest) : null;
      final rawDate = row['last_examined_at'] as String?;
      final lastDate = rawDate != null ? DateTime.tryParse(rawDate) : null;

      if (normalizedQuery.isNotEmpty) {
        final matchesName = cattle.name.toLowerCase().contains(normalizedQuery);
        final matchesTag =
            cattle.tagNumber.toLowerCase().contains(normalizedQuery);
        final matchesBreed = cattle.breed.toLowerCase().contains(normalizedQuery);
        if (!matchesName && !matchesTag && !matchesBreed) continue;
      }

      if (statusFilter != null && latestStatus != statusFilter) {
        continue;
      }

      items.add(
        CattleWithLatestStatus(
          cattle: cattle,
          latestStatus: latestStatus,
          lastExaminedAt: lastDate,
        ),
      );
    }
    return items;
  }

  Future<Cattle?> getById(String id) async {
    final database = await _db.database;
    final rows = await database.query(
      'cattle',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Cattle.fromMap(rows.first);
  }

  Future<Cattle> create({
    required String name,
    required String tagNumber,
    String? sourcePhotoPath,
    required String breed,
    int? ageMonths,
    String? notes,
  }) async {
    final now = DateTime.now();
    final savedPhoto = sourcePhotoPath != null && sourcePhotoPath.isNotEmpty
        ? await _mediaStorage.savePhoto(sourcePhotoPath)
        : null;

    final cattle = Cattle(
      id: _uuid.v4(),
      name: name.trim(),
      tagNumber: tagNumber.trim(),
      photoPath: savedPhoto,
      breed: breed.trim(),
      ageMonths: ageMonths,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      createdAt: now,
      updatedAt: now,
    );

    final database = await _db.database;
    await database.insert('cattle', cattle.toMap());
    return cattle;
  }

  Future<Cattle> update(
    Cattle existing, {
    required String name,
    required String tagNumber,
    String? newSourcePhotoPath,
    bool removePhoto = false,
    required String breed,
    int? ageMonths,
    String? notes,
  }) async {
    String? finalPhoto = existing.photoPath;
    if (removePhoto) {
      await _mediaStorage.deleteFileIfOwned(existing.photoPath);
      finalPhoto = null;
    } else if (newSourcePhotoPath != null &&
        newSourcePhotoPath != existing.photoPath) {
      await _mediaStorage.deleteFileIfOwned(existing.photoPath);
      finalPhoto = await _mediaStorage.savePhoto(newSourcePhotoPath);
    }

    final updated = existing.copyWith(
      name: name.trim(),
      tagNumber: tagNumber.trim(),
      photoPath: finalPhoto,
      clearPhoto: removePhoto,
      breed: breed.trim(),
      ageMonths: ageMonths,
      clearAge: ageMonths == null,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      updatedAt: DateTime.now(),
    );

    final database = await _db.database;
    await database.update(
      'cattle',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [existing.id],
    );
    return updated;
  }

  Future<void> updateNotes(String cattleId, String? notes) async {
    final database = await _db.database;
    await database.update(
      'cattle',
      {
        'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [cattleId],
    );
  }

  Future<void> delete(String cattleId) async {
    final database = await _db.database;
    final cow = await getById(cattleId);
    final examVideos = await database.query(
      'examinations',
      columns: ['video_path'],
      where: 'cattle_id = ?',
      whereArgs: [cattleId],
    );

    await database.delete('cattle', where: 'id = ?', whereArgs: [cattleId]);

    await _mediaStorage.deleteFileIfOwned(cow?.photoPath);
    for (final row in examVideos) {
      await _mediaStorage.deleteFileIfOwned(row['video_path'] as String?);
    }
  }
}
