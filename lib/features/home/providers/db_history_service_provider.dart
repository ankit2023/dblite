import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dblite/features/home/models/db_history.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

final dbHistoryServiceProvider = Provider((ref) {
  return DbHistoryService();
});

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

  Future<DbHistory?> saveHistory({
    required String dbName,
    required String dbPath,
  }) async {
    final db = await database;

    final existing = await db.query(
      'db_history',
      where: 'db_path = ?',
      whereArgs: [dbPath],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return DbHistory.fromMap(existing.first);
    }

    final now = DateTime.now();

    final id = await db.insert('db_history', {
      'db_name': dbName,
      'db_path': dbPath,
      'created_at': now.toString(),
    });

    return DbHistory(dbName: dbName, dbPath: dbPath, id: id, createdAt: now);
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
}
