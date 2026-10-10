import 'dart:async';
import 'package:dblite/core/database/database_engine.dart';
import 'package:postgres/postgres.dart';

class PostgresEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  Connection? _connection;
  Timer? _keepAliveTimer;

  PostgresEngine(this.config);

  @override
  bool get isConnected => _connection != null && _connection!.isOpen;

  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_connection != null && _connection!.isOpen) {
        try {
          await _connection!.execute('SELECT 1;');
        } catch (_) {
          await disconnect();
        }
      }
    });
  }

  void _stopKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
  }

  @override
  Future<void> connect() async {
    try {
      await disconnect();
    } catch (_) {}

    final endpoint = Endpoint(
      host: config.host ?? 'localhost',
      port: config.port ?? 5432,
      database: config.databaseName.isNotEmpty ? config.databaseName : 'postgres',
      username: config.username,
      password: config.password,
    );

    final settings = ConnectionSettings(
      sslMode: config.useSsl ? SslMode.require : SslMode.disable,
      connectTimeout: const Duration(seconds: 10),
    );

    _connection = await Connection.open(endpoint, settings: settings);
    _startKeepAlive();
  }

  @override
  Future<void> disconnect() async {
    _stopKeepAlive();
    try {
      await _connection?.close();
    } catch (_) {}
    _connection = null;
  }

  @override
  Future<bool> testConnection() async {
    try {
      await connect();
      final res = await _connection?.execute('SELECT 1;');
      await disconnect();
      return res != null;
    } catch (_) {
      try {
        await disconnect();
      } catch (_) {}
      return false;
    }
  }

  Future<void> _ensureConnected({bool forceReconnect = false}) async {
    if (forceReconnect || _connection == null || !_connection!.isOpen) {
      await connect();
    }
  }

  bool _isConnectionError(dynamic error) {
    final s = error.toString().toLowerCase();
    return s.contains('socketexception') ||
        s.contains('connection reset') ||
        s.contains('broken pipe') ||
        s.contains('closed') ||
        s.contains('not connected') ||
        s.contains('errno = 104');
  }

  @override
  Future<List<String>> listTablesOrCollections() async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await _ensureConnected(forceReconnect: attempt > 0);
        final result = await _connection!.execute(
          "SELECT table_name FROM information_schema.tables WHERE (table_schema = 'public' OR table_schema = current_schema()) AND table_schema NOT IN ('information_schema', 'pg_catalog', 'auth', 'storage', 'graphql', 'realtime', 'vault', 'pgbouncer') AND table_type = 'BASE TABLE' ORDER BY table_name;",
        );
        final list = <String>[];
        for (final row in result) {
          if (row.isNotEmpty && row[0] != null) {
            list.add(row[0]!.toString());
          }
        }
        return list;
      } catch (e) {
        if (attempt == 0 && _isConnectionError(e)) {
          continue;
        }
        rethrow;
      }
    }
    return [];
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    final stopwatch = Stopwatch()..start();

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await _ensureConnected(forceReconnect: attempt > 0);
        final result = await _connection!.execute(query);
        stopwatch.stop();

        final cols =
            result.schema.columns.map((c) => c.columnName ?? '').toList();
        final rows = <Map<String, dynamic>>[];

        for (final row in result) {
          final map = <String, dynamic>{};
          for (var i = 0; i < cols.length; i++) {
            map[cols[i]] = row[i];
          }
          rows.add(map);
        }

        return UniversalQueryResult(
          columns: cols,
          rows: rows,
          affectedRows: result.affectedRows.toInt(),
          executionTimeMs: stopwatch.elapsedMilliseconds,
          message:
              'Executed successfully (${result.affectedRows} affected row(s)).',
        );
      } catch (e) {
        if (attempt == 0 && _isConnectionError(e)) {
          continue;
        }
        stopwatch.stop();
        return UniversalQueryResult(
          error: e.toString(),
          executionTimeMs: stopwatch.elapsedMilliseconds,
        );
      }
    }

    stopwatch.stop();
    return UniversalQueryResult(
      error: 'Query execution failed after reconnection attempt.',
      executionTimeMs: stopwatch.elapsedMilliseconds,
    );
  }

  @override
  Future<UniversalQueryResult> fetchTableRows(
    String tableOrCollection, {
    int limit = 50,
    int offset = 0,
    String? orderBy,
  }) async {
    final orderClause = (orderBy != null && orderBy.trim().isNotEmpty)
        ? ' ORDER BY $orderBy'
        : '';
    final sql =
        'SELECT * FROM "$tableOrCollection"$orderClause LIMIT $limit OFFSET $offset;';
    return await executeQuery(sql);
  }

  @override
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    if (data.isEmpty) return 0;
    final setList = data.entries.map((e) {
      final v = e.value;
      final val = v == null
          ? 'NULL'
          : (v is String ? "'${v.replaceAll("'", "''")}'" : v);
      return '"${e.key}" = $val';
    }).join(', ');

    final where = whereClause.trim().isNotEmpty ? ' WHERE $whereClause' : '';
    final sql = 'UPDATE "$tableOrCollection" SET $setList$where;';
    final res = await executeQuery(sql);
    if (res.hasError) {
      throw Exception(res.error);
    }
    return res.affectedRows > 0 ? res.affectedRows : 1;
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    final where = whereClause.trim().isNotEmpty ? ' WHERE $whereClause' : '';
    final sql = 'DELETE FROM "$tableOrCollection"$where;';
    final res = await executeQuery(sql);
    if (res.hasError) {
      throw Exception(res.error);
    }
    return res.affectedRows > 0 ? res.affectedRows : 1;
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    final String sql;
    if (data.isEmpty) {
      sql = 'INSERT INTO "$tableOrCollection" DEFAULT VALUES;';
    } else {
      final cols = data.keys.map((k) => '"$k"').join(', ');
      final vals = data.values.map((v) {
        if (v == null) return 'NULL';
        return v is String ? "'${v.replaceAll("'", "''")}'" : v;
      }).join(', ');
      sql = 'INSERT INTO "$tableOrCollection" ($cols) VALUES ($vals);';
    }

    final res = await executeQuery(sql);
    if (res.hasError) {
      throw Exception(res.error);
    }
    return res.affectedRows > 0 ? res.affectedRows : 1;
  }
}
