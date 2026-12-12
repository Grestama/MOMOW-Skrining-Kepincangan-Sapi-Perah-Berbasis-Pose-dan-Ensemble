import 'package:uuid/uuid.dart';

import '../../../core/database/momow_database.dart';
import '../../../core/storage/media_storage_service.dart';
import '../../../core/widgets/farm_illustrations.dart';
import '../domain/examination_record.dart';

class ExaminationRepository {
  ExaminationRepository({
    required MomowDatabase db,
    required MediaStorageService mediaStorage,
    Uuid? uuid,
  })  : _db = db,
        _mediaStorage = mediaStorage,
        _uuid = uuid ?? const Uuid();

  final MomowDatabase _db;
  final MediaStorageService _mediaStorage;
  final Uuid _uuid;

  Future<ExaminationRecord> save({
    required String cattleId,
    required ExaminationStatus status,
    required bool isDemo,
    String? demoSampleId,
    String? modelUsed,
    String? sourceVideoPath,
    Set<CowBodyRegion> highlightedRegions = const {},
    String? notes,
  }) async {
    final now = DateTime.now();
    final savedVideo = sourceVideoPath != null && sourceVideoPath.isNotEmpty
        ? await _mediaStorage.saveVideo(sourceVideoPath)
        : null;

    final record = ExaminationRecord(
      id: _uuid.v4(),
      cattleId: cattleId,
      examinedAt: now,
      status: status,
      isDemo: isDemo,
      demoSampleId: demoSampleId,
      modelUsed: modelUsed,
      videoPath: savedVideo,
      highlightedRegions: highlightedRegions,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      createdAt: now,
    );

    final database = await _db.database;
    await database.insert('examinations', record.toMap());
    return record;
  }

  Future<List<ExaminationWithCattle>> listExaminations({
    String? cattleId,
    ExaminationStatus? statusFilter,
  }) async {
    final database = await _db.database;
    final whereClauses = <String>[];
    final args = <Object?>[];

    if (cattleId != null && cattleId.isNotEmpty) {
      whereClauses.add('e.cattle_id = ?');
      args.add(cattleId);
    }
    if (statusFilter != null) {
      whereClauses.add('e.status = ?');
      args.add(statusFilter.storageValue);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await database.rawQuery('''
      SELECT e.*,
             c.name AS cattle_name,
             c.tag_number AS cattle_tag_number,
             c.photo_path AS cattle_photo_path
      FROM examinations e
      INNER JOIN cattle c ON c.id = e.cattle_id
      $whereSql
      ORDER BY e.examined_at DESC
    ''', args);

    return rows
        .map(
          (row) => ExaminationWithCattle(
            record: ExaminationRecord.fromMap(row),
            cattleName: row['cattle_name'] as String,
            cattleTagNumber: row['cattle_tag_number'] as String,
            cattlePhotoPath: row['cattle_photo_path'] as String?,
          ),
        )
        .toList();
  }

  Future<ExaminationWithCattle?> getById(String id) async {
    final database = await _db.database;
    final rows = await database.rawQuery('''
      SELECT e.*,
             c.name AS cattle_name,
             c.tag_number AS cattle_tag_number,
             c.photo_path AS cattle_photo_path
      FROM examinations e
      INNER JOIN cattle c ON c.id = e.cattle_id
      WHERE e.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    return ExaminationWithCattle(
      record: ExaminationRecord.fromMap(row),
      cattleName: row['cattle_name'] as String,
      cattleTagNumber: row['cattle_tag_number'] as String,
      cattlePhotoPath: row['cattle_photo_path'] as String?,
    );
  }

  Future<HerdHealthSummary> getHerdSummary() async {
    final database = await _db.database;
    final rows = await database.rawQuery('''
      SELECT c.id,
             (SELECT e.status FROM examinations e
              WHERE e.cattle_id = c.id
              ORDER BY e.examined_at DESC LIMIT 1) AS latest_status
      FROM cattle c
    ''');

    var normal = 0;
    var needsCheck = 0;
    for (final row in rows) {
      final rawStatus = row['latest_status'] as String?;
      if (rawStatus == ExaminationStatus.normal.storageValue) {
        normal++;
      } else if (rawStatus == ExaminationStatus.indication.storageValue ||
          rawStatus == ExaminationStatus.retakeNeeded.storageValue) {
        needsCheck++;
      }
    }

    return HerdHealthSummary(
      totalCattle: rows.length,
      normalCount: normal,
      needsCheckCount: needsCheck,
    );
  }

  Future<void> delete(String examinationId) async {
    final database = await _db.database;
    final existing = await getById(examinationId);
    await database.delete(
      'examinations',
      where: 'id = ?',
      whereArgs: [examinationId],
    );
    await _mediaStorage.deleteFileIfOwned(existing?.record.videoPath);
  }
}
