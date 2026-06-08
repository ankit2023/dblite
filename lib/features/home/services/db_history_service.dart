import 'package:dblite/features/home/models/db_history.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DbHistoryService {
  static const _dbName = 'dblite.db';
  static const _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();

    return openDatabase(
      join(dbPath, _dbName),
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE db_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        db_name TEXT NOT NULL,
        db_type TEXT NOT NULL,
        db_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle future migrations here
  }

  Future<void> close() async {
    final db = _database;

    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  Future<DbHistory> saveHistory(DbHistory history) async {
    final db = await database;

    final id = await db.insert(
      'db_history',
      history.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return history.copyWith(id: id);
  }

  Future<int> updateUpdatedAt(int id) async {
    final db = await database;

    return db.update(
      'db_history',
      {'updated_at': DateTime.now().toString()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<DbHistory>> getHistories() async {
    final db = await database;

    final result = await db.query('db_history', orderBy: 'updated_at DESC');

    return result.map(DbHistory.fromMap).toList();
  }

  Future<void> deleteHistory(int id) async {
    final db = await database;

    await db.delete('db_history', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('db_history');
  }
}
