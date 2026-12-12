import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database manager for cattle and screening history.
class MomowDatabase {
  MomowDatabase({Database? injectedDatabase})
      : _injectedDatabase = injectedDatabase;

  static const String databaseName = 'momow_local.db';
  static const int databaseVersion = 1;

  final Database? _injectedDatabase;
  Database? _database;

  Future<Database> get database async {
    if (_injectedDatabase != null) return _injectedDatabase;
    if (_database != null && _database!.isOpen) return _database!;

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, databaseName);
    _database = await openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await createSchema(db);
      },
    );
    return _database!;
  }

  /// Creates the MOMOW relational schema (callable from in-memory test DBs).
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cattle (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        tag_number TEXT NOT NULL,
        photo_path TEXT,
        breed TEXT NOT NULL,
        age_months INTEGER,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS examinations (
        id TEXT PRIMARY KEY,
        cattle_id TEXT NOT NULL,
        examined_at TEXT NOT NULL,
        status TEXT NOT NULL,
        is_demo INTEGER NOT NULL DEFAULT 0,
        demo_sample_id TEXT,
        model_used TEXT,
        video_path TEXT,
        highlighted_regions_json TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (cattle_id) REFERENCES cattle(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_examinations_cattle_date '
      'ON examinations(cattle_id, examined_at DESC)',
    );
  }

  /// Clears all rows in local tables (used by "Reset data lokal").
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('examinations');
      await txn.delete('cattle');
    });
  }

  Future<void> close() async {
    if (_injectedDatabase == null && _database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
