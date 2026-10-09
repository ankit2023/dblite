import 'package:dblite/core/database/database_engine.dart';
import 'package:mysql_client/mysql_client.dart';

class MySqlEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  MySQLConnection? _connection;

  MySqlEngine(this.config);

  @override
  bool get isConnected => _connection != null && _connection!.connected;

  @override
  Future<void> connect() async {
    _connection = await MySQLConnection.createConnection(
      host: config.host ?? 'localhost',
      port: config.port ?? 3306,
      userName: config.username ?? 'root',
      password: config.password ?? '',
      databaseName: config.databaseName,
      secure: config.useSsl,
    );

    await _connection!.connect();
  }

  @override
  Future<void> disconnect() async {
    await _connection?.close();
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
      return false;
    }
  }

  @override
  Future<List<String>> listTablesOrCollections() async {
    if (_connection == null || !_connection!.connected) await connect();
    final res = await _connection!.execute('SHOW TABLES;');
    final list = <String>[];
    for (final row in res.rows) {
      if (row.colAt(0) != null) {
        list.add(row.colAt(0)!);
      }
    }
    return list;
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    if (_connection == null || !_connection!.connected) await connect();
    final stopwatch = Stopwatch()..start();

    try {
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
    final orderClause = orderBy != null ? 'ORDER BY $orderBy' : '';
    final sql = 'SELECT * FROM `$tableOrCollection` $orderClause LIMIT $limit OFFSET $offset;';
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
      final val = e.value is String ? "'${e.value.toString().replaceAll("'", "''")}'" : e.value;
      return '`${e.key}` = $val';
    }).join(', ');

    final where = whereClause.isNotEmpty ? 'WHERE $whereClause' : '';
    final sql = 'UPDATE `$tableOrCollection` SET $setList $where;';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    final where = whereClause.isNotEmpty ? 'WHERE $whereClause' : '';
    final sql = 'DELETE FROM `$tableOrCollection` $where;';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    if (data.isEmpty) return 0;
    final cols = data.keys.map((k) => '`$k`').join(', ');
    final vals = data.values.map((v) {
      return v is String ? "'${v.toString().replaceAll("'", "''")}'" : v;
    }).join(', ');

    final sql = 'INSERT INTO `$tableOrCollection` ($cols) VALUES ($vals);';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }
}
