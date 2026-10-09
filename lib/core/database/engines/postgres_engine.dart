import 'package:dblite/core/database/database_engine.dart';
import 'package:postgres/postgres.dart';

class PostgresEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  Connection? _connection;

  PostgresEngine(this.config);

  @override
  bool get isConnected => _connection != null && _connection!.isOpen;

  @override
  Future<void> connect() async {
    final endpoint = Endpoint(
      host: config.host ?? 'localhost',
      port: config.port ?? 5432,
      database: config.databaseName,
      username: config.username,
      password: config.password,
    );

    final settings = ConnectionSettings(
      sslMode: config.useSsl ? SslMode.require : SslMode.disable,
      connectTimeout: const Duration(seconds: 10),
    );

    _connection = await Connection.open(endpoint, settings: settings);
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
    if (_connection == null || !_connection!.isOpen) await connect();
    final res = await _connection!.execute(
      "SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name;",
    );
    return res.map((row) => row[0].toString()).toList();
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    if (_connection == null || !_connection!.isOpen) await connect();
    final stopwatch = Stopwatch()..start();

    try {
      final result = await _connection!.execute(query);
      stopwatch.stop();

      final cols = result.schema.columns.map((c) => c.columnName ?? '').toList();
      final rows = <Map<String, dynamic>>[];

      for (final row in result) {
        final map = <String, dynamic>{};
        for (var i = 0; i < cols.length; i++) {
          final colName = cols[i].isNotEmpty ? cols[i] : 'col_$i';
          map[colName] = row[i];
        }
        rows.add(map);
      }

      return UniversalQueryResult(
        columns: cols,
        rows: rows,
        affectedRows: result.affectedRows,
        executionTimeMs: stopwatch.elapsedMilliseconds,
        message: 'Executed successfully (${result.affectedRows} affected row(s)).',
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
    final sql = 'SELECT * FROM "$tableOrCollection" $orderClause LIMIT $limit OFFSET $offset;';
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
      return '"${e.key}" = $val';
    }).join(', ');

    final where = whereClause.isNotEmpty ? 'WHERE $whereClause' : '';
    final sql = 'UPDATE "$tableOrCollection" SET $setList $where;';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    final where = whereClause.isNotEmpty ? 'WHERE $whereClause' : '';
    final sql = 'DELETE FROM "$tableOrCollection" $where;';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    if (data.isEmpty) return 0;
    final cols = data.keys.map((k) => '"$k"').join(', ');
    final vals = data.values.map((v) {
      return v is String ? "'${v.toString().replaceAll("'", "''")}'" : v;
    }).join(', ');

    final sql = 'INSERT INTO "$tableOrCollection" ($cols) VALUES ($vals);';
    final res = await executeQuery(sql);
    return res.affectedRows;
  }
}
