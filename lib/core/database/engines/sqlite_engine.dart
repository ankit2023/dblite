import 'dart:io';
import 'package:dblite/core/database/database_engine.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

class SqliteEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  sqflite.Database? _db;

  SqliteEngine(this.config);

  @override
  bool get isConnected => _db != null && _db!.isOpen;

  @override
  Future<void> connect() async {
    final path = config.localFilePath;
    if (path == null) throw Exception('SQLite local file path is required');
    final file = File(path);
    if (!await file.exists()) {
      throw Exception('Database file not found at $path');
    }
    _db = await sqflite.openDatabase(path);
  }

  @override
  Future<void> disconnect() async {
    await _db?.close();
    _db = null;
  }

  @override
  Future<bool> testConnection() async {
    try {
      final path = config.localFilePath;
      if (path == null) return false;
      return await File(path).exists();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<String>> listTablesOrCollections() async {
    if (_db == null) await connect();
    final res = await _db!.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
    );
    return res.map((r) => r['name'] as String).toList();
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    if (_db == null) await connect();
    final stopwatch = Stopwatch()..start();
    final trimmed = query.trim();
    final lower = trimmed.toLowerCase();

    try {
      if (lower.startsWith('select') ||
          lower.startsWith('pragma') ||
          lower.startsWith('explain')) {
        final rows = await _db!.rawQuery(query);
        stopwatch.stop();
        final cols = rows.isNotEmpty ? rows.first.keys.toList() : <String>[];
        return UniversalQueryResult(
          columns: cols,
          rows: rows,
          affectedRows: rows.length,
          executionTimeMs: stopwatch.elapsedMilliseconds,
        );
      } else {
        final affected = await _db!.rawUpdate(query);
        stopwatch.stop();
        return UniversalQueryResult(
          affectedRows: affected,
          executionTimeMs: stopwatch.elapsedMilliseconds,
          message: 'Query executed successfully ($affected row(s) affected).',
        );
      }
    } catch (e) {
      stopwatch.stop();
      return UniversalQueryResult(
        error: e.toString(),
        executionTimeMs: stopwatch.elapsedMilliseconds,
      );
    }
  }

  @override
  Future<UniversalQueryResult> fetchTableRows(
    String tableOrCollection, {
    int limit = 50,
    int offset = 0,
    String? orderBy,
  }) async {
    if (_db == null) await connect();
    final stopwatch = Stopwatch()..start();
    final orderClause = orderBy != null ? 'ORDER BY $orderBy' : '';
    final sql = 'SELECT * FROM "$tableOrCollection" $orderClause LIMIT $limit OFFSET $offset;';
    final rows = await _db!.rawQuery(sql);
    stopwatch.stop();
    final cols = rows.isNotEmpty ? rows.first.keys.toList() : <String>[];
    return UniversalQueryResult(
      columns: cols,
      rows: rows,
      affectedRows: rows.length,
      executionTimeMs: stopwatch.elapsedMilliseconds,
    );
  }

  @override
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    if (_db == null) await connect();
    return await _db!.update(
      tableOrCollection,
      data,
      where: whereClause.isNotEmpty ? whereClause : null,
    );
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    if (_db == null) await connect();
    return await _db!.delete(
      tableOrCollection,
      where: whereClause.isNotEmpty ? whereClause : null,
    );
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    if (_db == null) await connect();
    return await _db!.insert(tableOrCollection, data);
  }
}
