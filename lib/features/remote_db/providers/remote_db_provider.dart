import 'dart:async';
import 'package:dblite/core/ads/interstitial_ad_manager.dart';
import 'package:dblite/core/database/database_engine.dart';
import 'package:dblite/core/database/database_engine_factory.dart';
import 'package:dblite/core/database/engines/mongo_engine.dart';
import 'package:dblite/features/remote_db/models/remote_db_state.dart';
import 'package:dblite/features/sqlite/models/column_info.dart';
import 'package:dblite/core/utils/my_toast.dart';
import 'package:dblite/features/sqlite/models/sql_query_log.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final remoteDbProvider = NotifierProvider<RemoteDbNotifier, RemoteDbState>(
  RemoteDbNotifier.new,
);

class RemoteDbNotifier extends Notifier<RemoteDbState> {
  DatabaseEngine? _engine;
  AppLifecycleListener? _lifecycleListener;
  bool _wasConnectedBeforePause = false;

  @override
  RemoteDbState build() {
    _lifecycleListener = AppLifecycleListener(
      onPause: _handleAppPause,
      onHide: _handleAppPause,
      onResume: _handleAppResume,
    );
    ref.onDispose(() {
      _lifecycleListener?.dispose();
      _engine?.disconnect();
    });
    return const RemoteDbState();
  }

  void _handleAppPause() {
    if (state.isConnected && _engine != null) {
      _wasConnectedBeforePause = true;
      _engine?.disconnect().catchError((_) {});
    }
  }

  void _handleAppResume() {
    if (_wasConnectedBeforePause && state.config != null) {
      _wasConnectedBeforePause = false;
      _performResume();
    }
  }

  Future<void> _performResume() async {
    try {
      if (_engine == null && state.config != null) {
        _engine = DatabaseEngineFactory.create(state.config!);
      }
      await _engine?.connect();
      if (state.activeTableOrCollection != null) {
        await loadData();
      }
    } catch (_) {}
  }

  DatabaseEngine? get currentEngine => _engine;

  Future<bool> connectAndOpen(
    DatabaseConnectionConfig config, {
    bool isReconnect = false,
  }) async {
    if (state.isConnecting) return false;

    try {
      if (state.isConnected && _engine != null) {
        await disconnect();
      }

      state = state.copyWith(
        config: config,
        isConnecting: true,
        clearError: true,
      );

      _engine = DatabaseEngineFactory.create(config);
      await _engine!.connect();

      final tables = await _engine!.listTablesOrCollections();

      state = state.copyWith(
        isConnecting: false,
        isConnected: true,
        tablesOrCollections: tables,
        clearError: true,
      );

      if (tables.isNotEmpty) {
        await selectTableOrCollection(tables.first);
      }

      // Fetch metadata for other tables in background without blocking screen opening
      unawaited(fetchMetadataForAllTables(tables));

      if (!isReconnect) {
        unawaited(InterstitialAdManager.instance.onDatabaseOpened());
      }

      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      state = state.copyWith(
        isConnecting: false,
        isConnected: false,
        error: msg,
      );
      return false;
    }
  }

  Future<void> fetchMetadataForAllTables(List<String> tables) async {
    if (_engine == null ||
        state.config?.engineType == DatabaseEngineType.mongodb) {
      return;
    }

    final fieldsMap = Map<String, List<String>>.from(state.tableFields);
    final colsMap =
        Map<String, List<ColumnInfo>>.from(state.tableColumnDetails);

    // Limit initial batch to first 25 tables to prevent timeouts on large databases
    final tablesToFetch = tables.take(25).toList();
    for (final tbl in tablesToFetch) {
      try {
        final cols = await fetchColumnsForTable(tbl);
        colsMap[tbl] = cols;
        fieldsMap[tbl] = cols.map((c) => c.name).toList();
      } catch (_) {}
    }

    state = state.copyWith(tableFields: fieldsMap, tableColumnDetails: colsMap);
  }

  String? _findVal(Map<String, dynamic> row, String key) {
    if (row.containsKey(key) && row[key] != null) return row[key].toString();
    for (final e in row.entries) {
      if (e.key.toLowerCase() == key.toLowerCase() && e.value != null) {
        return e.value.toString();
      }
    }
    return null;
  }

  Future<List<ColumnInfo>> fetchColumnsForTable(String table) async {
    if (_engine == null) return [];
    final engineType = state.config?.engineType;

    List<ColumnInfo> columns = [];

    if (engineType == DatabaseEngineType.mysql) {
      final res = await _engine!.executeQuery('DESCRIBE `$table`;');
      if (!res.hasError) {
        columns = res.rows
            .map((row) {
              final field = _findVal(row, 'Field') ?? '';
              final type = (_findVal(row, 'Type') ?? 'TEXT').toUpperCase();
              final isNull =
                  (_findVal(row, 'Null') ?? '').toUpperCase() != 'NO';
              final key = (_findVal(row, 'Key') ?? '').toUpperCase();
              final dflt = _findVal(row, 'Default');
              final extra = (_findVal(row, 'Extra') ?? '').toUpperCase();

              return ColumnInfo(
                name: field,
                type: type,
                notNull: !isNull,
                defaultValue: dflt,
                isPrimaryKey: key == 'PRI',
                isAutoIncrement: extra.contains('AUTO_INCREMENT'),
              );
            })
            .where((c) => c.name.isNotEmpty)
            .toList();
      }
    } else if (engineType == DatabaseEngineType.postgresql) {
      var res = await _engine!.executeQuery(
        "SELECT c.column_name, c.data_type, c.is_nullable, c.column_default, "
        "c.is_identity, "
        "CASE WHEN tc.constraint_type = 'PRIMARY KEY' THEN 'YES' ELSE 'NO' END AS is_pk "
        "FROM information_schema.columns c "
        "LEFT JOIN information_schema.key_column_usage kcu "
        "  ON c.table_name = kcu.table_name AND c.table_schema = kcu.table_schema AND c.column_name = kcu.column_name "
        "LEFT JOIN information_schema.table_constraints tc "
        "  ON kcu.table_name = tc.table_name AND kcu.table_schema = tc.table_schema AND kcu.constraint_name = tc.constraint_name AND tc.constraint_type = 'PRIMARY KEY' "
        "WHERE lower(c.table_name) = '${table.toLowerCase()}' "
        "ORDER BY c.ordinal_position;",
      );

      // Fallback query if older Postgres version lacks c.is_identity column
      if (res.hasError && res.error!.toLowerCase().contains('is_identity')) {
        res = await _engine!.executeQuery(
          "SELECT c.column_name, c.data_type, c.is_nullable, c.column_default, "
          "'NO' AS is_identity, "
          "CASE WHEN tc.constraint_type = 'PRIMARY KEY' THEN 'YES' ELSE 'NO' END AS is_pk "
          "FROM information_schema.columns c "
          "LEFT JOIN information_schema.key_column_usage kcu "
          "  ON c.table_name = kcu.table_name AND c.table_schema = kcu.table_schema AND c.column_name = kcu.column_name "
          "LEFT JOIN information_schema.table_constraints tc "
          "  ON kcu.table_name = tc.table_name AND kcu.table_schema = tc.table_schema AND kcu.constraint_name = tc.constraint_name AND tc.constraint_type = 'PRIMARY KEY' "
          "WHERE lower(c.table_name) = '${table.toLowerCase()}' "
          "ORDER BY c.ordinal_position;",
        );
      }

      if (!res.hasError) {
        final Map<String, ColumnInfo> seen = {};
        for (final row in res.rows) {
          final field = _findVal(row, 'column_name') ?? '';
          if (field.isEmpty) continue;
          final type = (_findVal(row, 'data_type') ?? 'TEXT').toUpperCase();
          final isNullable =
              (_findVal(row, 'is_nullable') ?? '').toUpperCase() == 'YES';
          final dflt = _findVal(row, 'column_default');
          final dfltStr = dflt?.toString().toLowerCase() ?? '';
          final isIdentity =
              (_findVal(row, 'is_identity') ?? '').toString().toUpperCase() == 'YES';
          final hasSequence = dfltStr.contains('nextval(');
          final isAutoInc = isIdentity || hasSequence;
          final isPk =
              (_findVal(row, 'is_pk') ?? '').toUpperCase() == 'YES' ||
              field.toLowerCase() == 'id';

          if (!seen.containsKey(field) ||
              (!seen[field]!.isPrimaryKey && isPk)) {
            seen[field] = ColumnInfo(
              name: field,
              type: type,
              notNull: !isNullable,
              defaultValue: dflt,
              isPrimaryKey: isPk,
              isAutoIncrement: isAutoInc,
            );
          }
        }
        columns = seen.values.toList();
      }
    }

    if (columns.isNotEmpty) {
      state = state.copyWith(
        tableFields: {
          ...state.tableFields,
          table: columns.map((c) => c.name).toList(),
        },
        tableColumnDetails: {...state.tableColumnDetails, table: columns},
      );
    }

    return columns;
  }

  Future<String?> getTableSchemaSql(String tableName) async {
    if (_engine == null) return null;
    final engineType = state.config?.engineType;

    try {
      if (engineType == DatabaseEngineType.mysql) {
        final res = await _engine!.executeQuery(
          'SHOW CREATE TABLE `$tableName`;',
        );
        if (res.rows.isNotEmpty) {
          final row = res.rows.first;
          return row['Create Table']?.toString() ??
              row['Create View']?.toString() ??
              row.values.last.toString();
        }
      } else if (engineType == DatabaseEngineType.postgresql) {
        final cols = state.tableColumnDetails[tableName] ?? [];
        if (cols.isNotEmpty) {
          final defs = cols
              .map((c) {
                final nullStr = c.notNull ? ' NOT NULL' : '';
                final defStr = c.defaultValue != null
                    ? ' DEFAULT ${c.defaultValue}'
                    : '';
                return '  "${c.name}" ${c.type}$nullStr$defStr';
              })
              .join(',\n');
          return 'CREATE TABLE "$tableName" (\n$defs\n);';
        }
      }
    } catch (_) {}

    return null;
  }

  Future<void> selectTableOrCollection(String name) async {
    state = state.copyWith(
      activeTableOrCollection: name,
      offset: 0,
      clearSearch: true,
      clearRowCount: true,
      clearWhereClause: true,
      clearOrderBy: true,
    );

    if (state.config?.engineType != DatabaseEngineType.mongodb &&
        !state.tableColumnDetails.containsKey(name)) {
      try {
        final cols = await fetchColumnsForTable(name);
        final colNames = cols.map((c) => c.name).toList();
        state = state.copyWith(
          tableFields: {...state.tableFields, name: colNames},
          tableColumnDetails: {...state.tableColumnDetails, name: cols},
        );
      } catch (_) {}
    }

    await _fetchRowCount(name);
    await loadData(offset: 0);
  }

  Future<void> _fetchRowCount(String tableOrCollection) async {
    if (_engine == null) return;
    try {
      if (state.config?.engineType == DatabaseEngineType.mongodb) {
        int count = 0;
        if (_engine is MongoEngine) {
          count = await (_engine as MongoEngine).countDocuments(tableOrCollection);
        } else {
          final res = await _engine!.executeQuery(
            '{"count": "$tableOrCollection"}',
          );
          if (res.rows.isNotEmpty && res.rows.first.containsKey('n')) {
            count = (res.rows.first['n'] as num).toInt();
          }
        }
        state = state.copyWith(activeTableRowCount: count);
        return;
      } else {
        final quote = state.config?.engineType == DatabaseEngineType.postgresql
            ? '"'
            : '`';
        final res = await _engine!.executeQuery(
          'SELECT COUNT(*) AS total_count FROM $quote$tableOrCollection$quote;',
        );
        if (res.rows.isNotEmpty) {
          final val = res.rows.first.values.first;
          final count = int.tryParse(val.toString()) ?? 0;
          state = state.copyWith(activeTableRowCount: count);
          return;
        }
      }
    } catch (_) {}
  }

  Future<void> loadData({
    int? offset,
    int? limit,
    String? searchQuery,
    bool clearSearch = false,
    String? customWhereClause,
    bool clearWhereClause = false,
    String? orderBy,
    bool clearOrderBy = false,
  }) async {
    final active = state.activeTableOrCollection;
    if (_engine == null || active == null) return;

    final targetOffset = offset ?? state.offset;
    final targetLimit = limit ?? state.limit;
    final targetSearch = clearSearch
        ? null
        : (searchQuery ?? state.searchQuery);
    final targetWhere = clearWhereClause
        ? null
        : (customWhereClause ?? state.customWhereClause);
    final targetOrder = clearOrderBy ? null : (orderBy ?? state.orderBy);

    state = state.copyWith(
      isLoadingData: true,
      offset: targetOffset,
      limit: targetLimit,
      searchQuery: targetSearch,
      clearSearch: clearSearch,
      customWhereClause: targetWhere,
      clearWhereClause: clearWhereClause,
      orderBy: targetOrder,
      clearOrderBy: clearOrderBy,
      clearError: true,
    );

    try {
      UniversalQueryResult res;
      final engineType = state.config?.engineType;

      if (engineType != DatabaseEngineType.mongodb &&
          (targetWhere != null && targetWhere.isNotEmpty)) {
        // Run SQL query with custom WHERE clause
        final quote = engineType == DatabaseEngineType.postgresql ? '"' : '`';
        final orderPart = targetOrder != null && targetOrder.isNotEmpty
            ? ' ORDER BY $targetOrder'
            : '';
        final sql =
            'SELECT * FROM $quote$active$quote WHERE $targetWhere$orderPart LIMIT $targetLimit OFFSET $targetOffset;';
        res = await _engine!.executeQuery(sql);
      } else {
        res = await _engine!.fetchTableRows(
          active,
          offset: targetOffset,
          limit: targetLimit,
          orderBy: targetOrder,
        );
      }

      var displayRows = res.rows;
      if (targetSearch != null && targetSearch.trim().isNotEmpty) {
        final query = targetSearch.trim().toLowerCase();
        displayRows = displayRows.where((row) {
          return row.values.any(
            (v) => v?.toString().toLowerCase().contains(query) ?? false,
          );
        }).toList();
      }

      // Update table fields if not already populated
      final cols = res.columns.isNotEmpty
          ? res.columns
          : (state.tableFields[active] ?? []);

      state = state.copyWith(
        isLoadingData: false,
        rows: displayRows,
        columns: cols,
        error: res.error,
      );
    } catch (e) {
      state = state.copyWith(isLoadingData: false, error: e.toString());
    }
  }

  Future<UniversalQueryResult> executeQuery(String query) async {
    if (_engine == null) {
      return const UniversalQueryResult(error: 'Not connected to database');
    }

    state = state.copyWith(isExecutingQuery: true);
    final stopwatch = Stopwatch()..start();

    try {
      final result = await _engine!.executeQuery(query);
      stopwatch.stop();

      final log = SqlQueryLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        query: query,
        timestamp: DateTime.now(),
        isSuccess: result.isSuccess,
        executionTimeMs: result.executionTimeMs > 0
            ? result.executionTimeMs
            : stopwatch.elapsedMilliseconds,
        affectedRows: result.affectedRows,
        rowsReturned: result.rows.length,
        output: result.message ?? '${result.rows.length} rows returned',
        error: result.error,
      );

      final updatedLogs = [log, ...state.queryLogs];
      state = state.copyWith(
        isExecutingQuery: false,
        lastQueryResult: result,
        queryLogs: updatedLogs,
      );

      final upper = query.trim().toUpperCase();
      final isDdl = RegExp(
            r'\b(CREATE|DROP|ALTER|RENAME|TRUNCATE)\s+(TABLE|VIEW|COLLECTION)\b',
            caseSensitive: false,
          ).hasMatch(query) ||
          upper.contains('CREATE TABLE') ||
          upper.contains('DROP TABLE') ||
          upper.contains('ALTER TABLE') ||
          upper.contains('RENAME TABLE') ||
          upper.contains('TRUNCATE TABLE');

      if (isDdl) {
        final createMatch = RegExp(
          r'\bCREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?["`]?([a-zA-Z0-9_]+)["`]?',
          caseSensitive: false,
        ).firstMatch(query);
        final createdTableName = createMatch?.group(1);
        await refreshTables(preferredActiveTable: createdTableName);
      } else if (upper.startsWith('INSERT') ||
          upper.startsWith('UPDATE') ||
          upper.startsWith('DELETE') ||
          upper.contains('INSERT INTO') ||
          upper.contains('UPDATE ') ||
          upper.contains('DELETE FROM')) {
        await loadData();
        if (state.activeTableOrCollection != null) {
          await _fetchRowCount(state.activeTableOrCollection!);
        }
      }

      return result;
    } catch (e) {
      stopwatch.stop();
      final log = SqlQueryLog(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        query: query,
        timestamp: DateTime.now(),
        isSuccess: false,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        output: 'Failed',
        error: e.toString(),
      );

      final updatedLogs = [log, ...state.queryLogs];
      final res = UniversalQueryResult(
        error: e.toString(),
        executionTimeMs: stopwatch.elapsedMilliseconds,
      );

      state = state.copyWith(
        isExecutingQuery: false,
        lastQueryResult: res,
        queryLogs: updatedLogs,
      );

      return res;
    }
  }

  Future<bool> insertRecord(Map<String, dynamic> data) async {
    final active = state.activeTableOrCollection;
    if (_engine == null || active == null) {
      MyToast.error("No active table selected");
      return false;
    }

    try {
      final mutableData = Map<String, dynamic>.from(data);
      var colDetails = state.tableColumnDetails[active] ?? [];
      if (colDetails.isEmpty) {
        colDetails = await fetchColumnsForTable(active);
      }

      // Auto-handle missing integer primary keys (e.g. Postgres tables without SERIAL/IDENTITY sequences)
      // to avoid Error 23502: null value in column "id" violates not-null constraint
      for (final col in colDetails) {
        if (col.isPrimaryKey && col.isInteger && !mutableData.containsKey(col.name)) {
          final isDbAuto = col.isAutoIncrement ||
              (col.defaultValue != null &&
                  col.defaultValue.toString().toLowerCase().contains('nextval'));
          if (!isDbAuto && col.defaultValue == null) {
            try {
              final maxRes = await _engine!.executeQuery(
                'SELECT COALESCE(MAX("${col.name}"), 0) + 1 AS next_id FROM "$active";',
              );
              if (!maxRes.hasError && maxRes.rows.isNotEmpty) {
                final row = maxRes.rows.first;
                final nextId = row['next_id'] ?? row.values.first;
                if (nextId != null) {
                  mutableData[col.name] = (nextId is num)
                      ? nextId.toInt()
                      : int.tryParse(nextId.toString()) ?? 1;
                }
              }
            } catch (_) {}
          }
        }
      }

      var affected = 0;
      try {
        affected = await _engine!.insertRecord(active, mutableData);
      } catch (insertErr) {
        final errStr = insertErr.toString();
        // Fallback recovery: if Postgres still throws 23502 for an omitted column,
        // attempt to auto-calculate the next integer ID and retry
        if (errStr.contains('23502') || errStr.toLowerCase().contains('not-null constraint')) {
          final match = RegExp(r'column "([^"]+)"').firstMatch(errStr);
          final missingCol = match?.group(1);
          if (missingCol != null && !mutableData.containsKey(missingCol)) {
            final colInfo = colDetails.firstWhere(
              (c) => c.name.toLowerCase() == missingCol.toLowerCase(),
              orElse: () => ColumnInfo(name: missingCol, type: 'INTEGER', isPrimaryKey: true),
            );
            if (colInfo.isInteger) {
              final maxRes = await _engine!.executeQuery(
                'SELECT COALESCE(MAX("$missingCol"), 0) + 1 AS next_id FROM "$active";',
              );
              if (!maxRes.hasError && maxRes.rows.isNotEmpty) {
                final row = maxRes.rows.first;
                final nextId = row['next_id'] ?? row.values.first;
                if (nextId != null) {
                  mutableData[missingCol] = (nextId is num)
                      ? nextId.toInt()
                      : int.tryParse(nextId.toString()) ?? 1;
                  affected = await _engine!.insertRecord(active, mutableData);
                }
              }
            }
          }
        }
        if (affected == 0) {
          rethrow;
        }
      }

      if (affected > 0) {
        await loadData();
        await _fetchRowCount(active);
        return true;
      }
      return false;
    } catch (e) {
      final msg = e.toString().replaceAll("Exception: ", "");
      state = state.copyWith(error: msg);
      MyToast.error("Insert failed: $msg");
      return false;
    }
  }

  Future<bool> updateRecord(
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    final active = state.activeTableOrCollection;
    if (_engine == null || active == null) {
      MyToast.error("No active table selected");
      return false;
    }

    try {
      final affected = await _engine!.updateRecord(active, data, whereClause);
      if (affected > 0) {
        await loadData();
        return true;
      }
      return false;
    } catch (e) {
      final msg = e.toString().replaceAll("Exception: ", "");
      state = state.copyWith(error: msg);
      MyToast.error("Update failed: $msg");
      return false;
    }
  }

  Future<bool> deleteRecord(String whereClause) async {
    final active = state.activeTableOrCollection;
    if (_engine == null || active == null) return false;

    try {
      final affected = await _engine!.deleteRecord(active, whereClause);
      if (affected > 0) {
        await loadData();
        await _fetchRowCount(active);
        return true;
      }
      return false;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> deleteMultipleRecords(
    String tableName,
    List<Map<String, dynamic>> records,
  ) async {
    if (_engine == null) return false;
    final engineType = state.config?.engineType;
    final quote = engineType == DatabaseEngineType.postgresql ? '"' : '`';
    final colDetails = state.tableColumnDetails[tableName] ?? [];
    final pkCols = colDetails.where((c) => c.isPrimaryKey).toList();

    int deleted = 0;
    for (final row in records) {
      String where;
      if (pkCols.isNotEmpty) {
        where = pkCols
            .map((pk) {
              final val = row[pk.name];
              if (val == null) return '$quote${pk.name}$quote IS NULL';
              return val is String
                  ? '$quote${pk.name}$quote = '
                        "'$val'"
                  : '$quote${pk.name}$quote = $val';
            })
            .join(' AND ');
      } else if (row.containsKey('id')) {
        final idVal = row['id'];
        where = idVal is String
            ? '$quote id$quote = '
                  "'$idVal'"
            : '$quote id$quote = $idVal';
      } else {
        where = row.entries
            .take(2)
            .map(
              (e) => e.value is String
                  ? '$quote${e.key}$quote = '
                        "'${e.value}'"
                  : '$quote${e.key}$quote = ${e.value}',
            )
            .join(' AND ');
      }
      final ok = await deleteRecord(where);
      if (ok) deleted++;
    }

    return deleted > 0;
  }

  Future<bool> createCollection(String name) async {
    if (_engine == null) return false;
    try {
      if (_engine is MongoEngine) {
        await (_engine as MongoEngine).createCollection(name);
      } else {
        final res = await _engine!.executeQuery('{"create": "$name"}');
        if (res.hasError) {
          MyToast.error(res.error ?? 'Failed to create collection');
          return false;
        }
      }
      final tables = await _engine!.listTablesOrCollections();
      state = state.copyWith(tablesOrCollections: tables);
      await selectTableOrCollection(name);
      MyToast.success('Collection "$name" created');
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      MyToast.error('Failed to create collection: $msg');
      return false;
    }
  }

  Future<bool> dropCollection(String name) async {
    if (_engine == null) return false;
    try {
      if (_engine is MongoEngine) {
        await (_engine as MongoEngine).dropCollection(name);
      } else {
        final res = await _engine!.executeQuery('{"drop": "$name"}');
        if (res.hasError) {
          MyToast.error(res.error ?? 'Failed to drop collection');
          return false;
        }
      }
      final tables = await _engine!.listTablesOrCollections();
      state = state.copyWith(
        tablesOrCollections: tables,
        activeTableOrCollection: tables.isNotEmpty ? tables.first : null,
        clearActiveTable: tables.isEmpty,
      );
      if (tables.isNotEmpty) {
        await selectTableOrCollection(tables.first);
      } else {
        state = state.copyWith(
          rows: [],
          columns: [],
          clearRowCount: true,
          clearActiveTable: true,
        );
      }
      MyToast.success('Collection "$name" dropped');
      return true;
    } catch (e) {
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      MyToast.error('Failed to drop collection: $msg');
      return false;
    }
  }

  Future<void> refreshTables({String? preferredActiveTable}) async {
    if (_engine == null) return;
    try {
      final tables = await _engine!.listTablesOrCollections();
      final currentActive = state.activeTableOrCollection;
      String? newActive;
      if (preferredActiveTable != null && tables.contains(preferredActiveTable)) {
        newActive = preferredActiveTable;
      } else if (currentActive != null && tables.contains(currentActive)) {
        newActive = currentActive;
      } else {
        newActive = tables.isNotEmpty ? tables.first : null;
      }

      state = state.copyWith(
        tablesOrCollections: tables,
        activeTableOrCollection: newActive,
        clearActiveTable: newActive == null,
      );

      if (newActive != null) {
        await selectTableOrCollection(newActive);
      } else {
        state = state.copyWith(
          rows: [],
          columns: [],
          clearRowCount: true,
          clearActiveTable: true,
        );
      }

      // Re-fetch column metadata for all tables in background
      unawaited(fetchMetadataForAllTables(tables));
    } catch (e) {
      debugPrint("Error refreshing tables: $e");
    }
  }

  Future<bool> createTableSql(String sql, {String? newTableName}) async {
    final res = await executeQuery(sql);
    if (res.isSuccess) {
      await refreshTables(preferredActiveTable: newTableName);
      MyToast.success(
        newTableName != null
            ? 'Table "$newTableName" created successfully'
            : 'Table created successfully',
      );
      return true;
    } else {
      MyToast.error(res.error ?? 'Failed to create table');
      return false;
    }
  }

  Future<bool> dropTable(String tableName) async {
    if (_engine == null) return false;
    final engineType = state.config?.engineType;
    final quote = engineType == DatabaseEngineType.postgresql ? '"' : '`';
    final cascade =
        engineType == DatabaseEngineType.postgresql ? ' CASCADE' : '';
    final sql = 'DROP TABLE IF EXISTS $quote$tableName$quote$cascade;';
    final res = await executeQuery(sql);
    if (res.isSuccess) {
      await refreshTables();
      MyToast.success('Table "$tableName" dropped successfully');
      return true;
    } else {
      MyToast.error(res.error ?? 'Failed to drop table');
      return false;
    }
  }

  Future<bool> truncateTable(String tableName) async {
    if (_engine == null) return false;
    final engineType = state.config?.engineType;
    final quote = engineType == DatabaseEngineType.postgresql ? '"' : '`';
    final cascade =
        engineType == DatabaseEngineType.postgresql ? ' CASCADE' : '';
    final sql = 'TRUNCATE TABLE $quote$tableName$quote$cascade;';
    final res = await executeQuery(sql);
    if (res.isSuccess) {
      await loadData();
      await _fetchRowCount(tableName);
      MyToast.success('Table "$tableName" truncated');
      return true;
    } else {
      MyToast.error(res.error ?? 'Failed to truncate table');
      return false;
    }
  }

  Future<bool> alterTableSql(String sql, String tableName) async {
    final res = await executeQuery(sql);
    if (res.isSuccess) {
      // Invalidate column cache for this table and reload
      final updatedColMap =
          Map<String, List<ColumnInfo>>.from(state.tableColumnDetails);
      updatedColMap.remove(tableName);
      state = state.copyWith(tableColumnDetails: updatedColMap);
      await fetchColumnsForTable(tableName);
      await refreshTables(preferredActiveTable: tableName);
      MyToast.success('Table "$tableName" altered successfully');
      return true;
    } else {
      MyToast.error(res.error ?? 'Failed to alter table');
      return false;
    }
  }

  void clearLogs() {
    state = state.copyWith(clearLogs: true);
  }

  Future<void> disconnect() async {
    _wasConnectedBeforePause = false;
    try {
      await _engine?.disconnect();
    } catch (_) {}
    _engine = null;
    state = const RemoteDbState();
  }
}
