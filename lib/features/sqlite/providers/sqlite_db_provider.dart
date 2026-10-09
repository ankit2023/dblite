import 'dart:async';
import 'dart:io';

import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:dblite/features/sqlite/models/query_result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

final sqliteDbProvider = NotifierProvider<SqliteDbNotifier, SqliteDbState>(
  SqliteDbNotifier.new,
);

class SqliteDbNotifier extends Notifier<SqliteDbState> {
  @override
  SqliteDbState build() {
    return const SqliteDbState();
  }

  Future<void> _checkAndRequestPermission([String? path]) async {
    if (path != null &&
        (path.contains('/cache') ||
            path.contains('/app_flutter') ||
            path.contains('/imported_databases'))) {
      return;
    }
    final isGranted = await Permission.manageExternalStorage.isGranted;
    if (!isGranted) {
      final status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        final storageGranted = await Permission.storage.isGranted;
        if (!storageGranted) {
          final storageStatus = await Permission.storage.request();
          if (storageStatus != PermissionStatus.granted) {
            throw Exception('Storage permission denied');
          }
        }
      }
    }
  }

  Future<void> createDatabase({
    required String dbName,
    required String path,
  }) async {
    try {
      if (state.isDbLoading) return;
      final dbPath = join(path, '$dbName.db');
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission();
      final exists = await File(dbPath).exists();
      if (exists) {
        throw Exception('Database already exists');
      }
      final db = await openDatabase(dbPath);
      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        success: "Database created successfully",
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
      await executeSql(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
      );
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> openDatabaseWithNameAndPath({
    required String dbName,
    required String dbPath,
  }) async {
    try {
      if (state.isDbLoading) return;
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission(dbPath);

      final exists = await File(dbPath).exists();

      if (!exists) throw Exception('Database not found');

      final db = await openDatabase(dbPath);

      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);

      await fetchDatabaseMetadata();
      await executeSql(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
      );
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> fetchDatabaseMetadata() async {
    final db = state.config?.database;
    if (db == null) return;

    try {
      final tablesResult = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
      );
      final List<String> tables = tablesResult
          .map((r) => r['name'] as String)
          .toList();

      final Map<String, List<String>> fields = {};
      for (final table in tables) {
        final columnsResult = await db.rawQuery('PRAGMA table_info("$table");');
        final List<String> columns = columnsResult
            .map((c) => c['name'] as String)
            .toList();
        fields[table] = columns;
      }

      state = state.copyWith(tableNames: tables, tableFields: fields);
    } catch (e) {
      state = state.copyWith(
        error: "Failed to load metadata: ${e.formattedMessage}",
      );
    }
  }

  Future<void> executeSql(String sql) async {
    final db = state.config?.database;
    if (db == null) {
      state = state.copyWith(error: "Database is not opened");
      return;
    }

    final trimmedSql = sql.trim();
    if (trimmedSql.isEmpty) return;

    state = state.copyWith(
      isQueryExecuting: true,
      clearQueryError: true,
      clearQueryResult: true,
    );
    final stopwatch = Stopwatch()..start();

    try {
      final firstWord = trimmedSql.split(RegExp(r'\s+')).first.toLowerCase();
      QueryResult result;

      if (firstWord == 'select' ||
          firstWord == 'pragma' ||
          firstWord == 'explain' ||
          firstWord == 'show') {
        final rows = await db.rawQuery(sql);
        List<String> columns = rows.isNotEmpty
            ? rows.first.keys.toList()
            : <String>[];

        if (rows.isEmpty) {
          final tableNameMatch = RegExp(
            r'\bfrom\s+([a-zA-Z_][a-zA-Z0-9_]*)',
            caseSensitive: false,
          ).firstMatch(sql);
          if (tableNameMatch != null) {
            final tableName = tableNameMatch.group(1)!;
            final cachedColumns = state.tableFields[tableName];
            if (cachedColumns != null) {
              final selectMatch = RegExp(
                r'\bselect\s+(.+?)\s+from\b',
                caseSensitive: false,
              ).firstMatch(sql);
              if (selectMatch != null) {
                final colsText = selectMatch.group(1)!.trim();
                if (colsText == '*') {
                  columns = cachedColumns;
                } else {
                  columns = colsText.split(',').map((c) {
                    final parts = c.trim().split(
                      RegExp(r'\s+as\s+|\s+', caseSensitive: false),
                    );
                    return parts.last
                        .replaceAll(RegExp(r'[\u0027\u0022`\[\]]'), '')
                        .split('.')
                        .last;
                  }).toList();
                }
              }
            }
          }
        }

        stopwatch.stop();
        result = QueryResult(
          columns: columns,
          rows: rows,
          affectedRows: 0,
          message: "${rows.length} row(s) returned",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: true,
        );
      } else if (firstWord == 'insert') {
        final lastInsertedId = await db.rawInsert(sql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: 1,
          message: "Row inserted successfully. Inserted ID: $lastInsertedId",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else if (firstWord == 'update') {
        final count = await db.rawUpdate(sql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: count,
          message: "$count row(s) updated",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else if (firstWord == 'delete') {
        final count = await db.rawDelete(sql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: count,
          message: "$count row(s) deleted",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      } else {
        await db.execute(sql);
        stopwatch.stop();
        result = QueryResult(
          columns: const [],
          rows: const [],
          affectedRows: 0,
          message: "Query executed successfully",
          executionTimeMs: stopwatch.elapsedMilliseconds,
          isSelectQuery: false,
        );
      }

      state = state.copyWith(
        queryResult: result,
        isQueryExecuting: false,
        clearQueryError: true,
      );

      if (firstWord == 'create' ||
          firstWord == 'drop' ||
          firstWord == 'alter') {
        await fetchDatabaseMetadata();
      }
    } catch (e) {
      stopwatch.stop();
      state = state.copyWith(
        isQueryExecuting: false,
        queryError: e.formattedMessage,
        clearQueryResult: true,
      );
    }
  }
}
