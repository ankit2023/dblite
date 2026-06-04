import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class QueryResult {
  final List<String> columns;
  final List<Map<String, Object?>> rows;
  final int affectedRows;
  final int executionTimeMs;
  final String? errorMessage;
  final bool isSuccess;

  QueryResult({
    required this.columns,
    required this.rows,
    required this.affectedRows,
    required this.executionTimeMs,
    this.errorMessage,
    required this.isSuccess,
  });

  factory QueryResult.error(String message, int timeMs) {
    return QueryResult(
      columns: [],
      rows: [],
      affectedRows: 0,
      executionTimeMs: timeMs,
      errorMessage: message,
      isSuccess: false,
    );
  }
}

class DbService {
  Database? _db;
  String? _dbPath;

  Database? get db => _db;
  String? get dbPath => _dbPath;

  bool get isOpen => _db != null && _db!.isOpen;

  // Open database at path
  Future<void> openDb(String path) async {
    if (isOpen) {
      await closeDb();
    }
    
    // Ensure the folder exists
    final file = File(path);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }

    _db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        // Enable foreign key constraints support
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    _dbPath = path;
  }

  // Close database
  Future<void> closeDb() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
    _dbPath = null;
  }

  // Execute SQL statement
  Future<QueryResult> executeSql(String sql) async {
    if (!isOpen) {
      return QueryResult.error('No database is currently open.', 0);
    }

    final stopwatch = Stopwatch()..start();
    final cleanSql = sql.trim();
    final upperSql = cleanSql.toUpperCase();

    try {
      List<Map<String, Object?>> rows = [];
      List<String> columns = [];
      int affectedRows = 0;

      // Classify the statement
      if (upperSql.startsWith('SELECT') ||
          upperSql.startsWith('PRAGMA') ||
          upperSql.startsWith('EXPLAIN') ||
          upperSql.startsWith('WITH') ||
          upperSql.startsWith('SHOW') ||
          upperSql.startsWith('DESCRIBE')) {
        rows = await _db!.rawQuery(cleanSql);
        if (rows.isNotEmpty) {
          columns = rows.first.keys.toList();
        }
      } else {
        await _db!.execute(cleanSql);
        final changesResult = await _db!.rawQuery('SELECT changes()');
        if (changesResult.isNotEmpty) {
          affectedRows = changesResult.first.values.first as int? ?? 0;
        }
      }

      stopwatch.stop();
      return QueryResult(
        columns: columns,
        rows: rows,
        affectedRows: affectedRows,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        isSuccess: true,
      );
    } catch (e) {
      stopwatch.stop();
      return QueryResult.error(e.toString(), stopwatch.elapsedMilliseconds);
    }
  }

  // Get all tables
  Future<List<String>> getTables() async {
    if (!isOpen) return [];
    try {
      final List<Map<String, Object?>> maps = await _db!.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name;"
      );
      return List.generate(maps.length, (i) => maps[i]['name'] as String);
    } catch (_) {
      return [];
    }
  }

  // Get all views
  Future<List<String>> getViews() async {
    if (!isOpen) return [];
    try {
      final List<Map<String, Object?>> maps = await _db!.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='view' ORDER BY name;"
      );
      return List.generate(maps.length, (i) => maps[i]['name'] as String);
    } catch (_) {
      return [];
    }
  }

  // Get all indexes
  Future<List<Map<String, String>>> getIndexes() async {
    if (!isOpen) return [];
    try {
      final List<Map<String, Object?>> maps = await _db!.rawQuery(
        "SELECT name, tbl_name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%' ORDER BY name;"
      );
      return List.generate(maps.length, (i) => {
        'name': maps[i]['name'] as String,
        'table': maps[i]['tbl_name'] as String,
      });
    } catch (_) {
      return [];
    }
  }

  // Get schema description SQL for an object
  Future<String> getSchemaSql(String objectName) async {
    if (!isOpen) return '';
    try {
      final List<Map<String, Object?>> maps = await _db!.rawQuery(
        "SELECT sql FROM sqlite_master WHERE name = ?;",
        [objectName],
      );
      if (maps.isNotEmpty) {
        return maps.first['sql'] as String? ?? '';
      }
    } catch (_) {}
    return '';
  }

  // Get columns info for a table
  Future<List<Map<String, Object?>>> getTableColumns(String tableName) async {
    if (!isOpen) return [];
    try {
      // PRAGMA table_info returns columns: cid, name, type, notnull, dflt_value, pk
      return await _db!.rawQuery("PRAGMA table_info('$tableName');");
    } catch (_) {
      return [];
    }
  }

  // Get total record count for a table
  Future<int> getRecordCount(String tableName) async {
    if (!isOpen) return 0;
    try {
      final List<Map<String, Object?>> maps = await _db!.rawQuery(
        "SELECT COUNT(*) as count FROM '$tableName';"
      );
      if (maps.isNotEmpty) {
        return maps.first['count'] as int? ?? 0;
      }
    } catch (_) {}
    return 0;
  }
}

// Providers
final dbServiceProvider = Provider<DbService>((ref) {
  final service = DbService();
  ref.onDispose(() {
    service.closeDb();
  });
  return service;
});

final activeDbPathProvider = StateProvider<String?>((ref) => null);
final dbNameProvider = Provider<String?>((ref) {
  final path = ref.watch(activeDbPathProvider);
  if (path == null) return null;
  return p.basename(path);
});
