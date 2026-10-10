import 'dart:async';
import 'package:dblite/core/database/database_engine.dart';
import 'package:mysql_client/mysql_client.dart';

class MySqlEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  MySQLConnection? _connection;
  Timer? _keepAliveTimer;

  MySqlEngine(this.config);

  @override
  bool get isConnected => _connection != null && _connection!.connected;

  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      if (_connection != null && _connection!.connected) {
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

    _connection = await MySQLConnection.createConnection(
      host: config.host ?? 'localhost',
      port: config.port ?? 3306,
      userName: config.username ?? 'root',
      password: config.password ?? '',
      databaseName: config.databaseName.isNotEmpty ? config.databaseName : '',
      secure: config.useSsl,
    );

    await _connection!.connect();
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
    if (forceReconnect || _connection == null || !_connection!.connected) {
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
        final res = await _connection!.execute('SHOW TABLES;');
        final list = <String>[];
        for (final row in res.rows) {
          if (row.colAt(0) != null) {
            list.add(row.colAt(0)!);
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
        final res = await _connection!.execute(query);
        stopwatch.stop();

        final cols = res.cols.map((c) => c.name).toList();
        final rows = <Map<String, dynamic>>[];

        for (final row in res.rows) {
          final map = <String, dynamic>{};
          for (var i = 0; i < cols.length; i++) {
            map[cols[i]] = row.colAt(i);
          }
          rows.add(map);
        }

        return UniversalQueryResult(
          columns: cols,
          rows: rows,
          affectedRows: res.affectedRows.toInt(),
          executionTimeMs: stopwatch.elapsedMilliseconds,
          message: 'Executed successfully (${res.affectedRows} affected row(s)).',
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
        'SELECT * FROM `$tableOrCollection`$orderClause LIMIT $limit OFFSET $offset;';
    return await executeQuery(sql);
  }

  @override
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    if (data.isEmpty) return 0;
    final setList = data.entries
        .map((e) {
          final v = e.value;
          final val = v == null
              ? 'NULL'
              : (v is String ? "'${v.replaceAll("'", "''")}'" : v);
          return '`${e.key}` = $val';
        })
        .join(', ');

    final where = whereClause.trim().isNotEmpty ? ' WHERE $whereClause' : '';
    final sql = 'UPDATE `$tableOrCollection` SET $setList$where;';
    final res = await executeQuery(sql);
    if (res.hasError) {
      throw Exception(res.error);
    }
    return res.affectedRows > 0 ? res.affectedRows : 1;
  }

  @override
  Future<int> deleteRecord(String tableOrCollection, String whereClause) async {
    final where = whereClause.trim().isNotEmpty ? ' WHERE $whereClause' : '';
    final sql = 'DELETE FROM `$tableOrCollection`$where;';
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
      sql = 'INSERT INTO `$tableOrCollection` () VALUES ();';
    } else {
      final cols = data.keys.map((k) => '`$k`').join(', ');
      final vals = data.values
          .map((v) {
            if (v == null) return 'NULL';
            return v is String ? "'${v.replaceAll("'", "''")}'" : v;
          })
          .join(', ');
      sql = 'INSERT INTO `$tableOrCollection` ($cols) VALUES ($vals);';
    }
    final res = await executeQuery(sql);
    if (res.hasError) {
      throw Exception(res.error);
    }
    return res.affectedRows > 0 ? res.affectedRows : 1;
  }
}
