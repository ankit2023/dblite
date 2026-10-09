import 'dart:convert';
import 'package:dblite/core/database/database_engine.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo;

class MongoEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  mongo.Db? _db;

  MongoEngine(this.config);

  @override
  bool get isConnected => _db != null && _db!.isConnected;

  String _buildUri() {
    if (config.connectionUri != null && config.connectionUri!.isNotEmpty) {
      return config.connectionUri!;
    }
    final auth = (config.username != null && config.username!.isNotEmpty)
        ? '${config.username}:${config.password ?? ""}@'
        : '';
    final host = config.host ?? 'localhost';
    final port = config.port ?? 27017;
    final dbName = config.databaseName;
    final sslParam = config.useSsl ? '?tls=true' : '';
    return 'mongodb://$auth$host:$port/$dbName$sslParam';
  }

  @override
  Future<void> connect() async {
    final uri = _buildUri();
    _db = await mongo.Db.create(uri);
    await _db!.open();
  }

  @override
  Future<void> disconnect() async {
    await _db?.close();
    _db = null;
  }

  @override
  Future<bool> testConnection() async {
    try {
      await connect();
      final ok = _db!.isConnected;
      await disconnect();
      return ok;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<String>> listTablesOrCollections() async {
    if (_db == null || !_db!.isConnected) await connect();
    final names = await _db!.getCollectionNames();
    return names.where((n) => n != null && !n.startsWith('system.')).cast<String>().toList();
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    if (_db == null || !_db!.isConnected) await connect();
    final stopwatch = Stopwatch()..start();

    try {
      // Query format in Mongo: either raw collection name or JSON command
      // e.g., { "find": "users", "filter": {} }
      final trimmed = query.trim();
      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        final command = jsonDecode(trimmed) as Map<String, dynamic>;
        final dbCmd = mongo.DbCommand.createQueryDbCommand(_db!, command);
        final res = await _db!.executeDbCommand(dbCmd);
        stopwatch.stop();
        return UniversalQueryResult(
          rows: [res],
          columns: res.keys.toList(),
          executionTimeMs: stopwatch.elapsedMilliseconds,
          message: 'MongoDB Command executed successfully.',
        );
      } else {
        // Assume user provided collection name to preview
        final coll = _db!.collection(trimmed);
        final docs = await coll.find(mongo.where.limit(50)).toList();
        stopwatch.stop();
        final cols = <String>{};
        for (final doc in docs) {
          cols.addAll(doc.keys);
        }
        return UniversalQueryResult(
          columns: cols.toList(),
          rows: docs,
          affectedRows: docs.length,
          executionTimeMs: stopwatch.elapsedMilliseconds,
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
    if (_db == null || !_db!.isConnected) await connect();
    final stopwatch = Stopwatch()..start();

    try {
      final coll = _db!.collection(tableOrCollection);
      var query = mongo.where.skip(offset).limit(limit);
      if (orderBy != null && orderBy.isNotEmpty) {
        query = query.sortBy(orderBy);
      }
      final docs = await coll.find(query).toList();
      stopwatch.stop();

      final cols = <String>{};
      for (final doc in docs) {
        cols.addAll(doc.keys);
      }

      return UniversalQueryResult(
        columns: cols.toList(),
        rows: docs,
        affectedRows: docs.length,
        executionTimeMs: stopwatch.elapsedMilliseconds,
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
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    if (_db == null || !_db!.isConnected) await connect();
    final coll = _db!.collection(tableOrCollection);
    Map<String, dynamic> selector = {};
    try {
      if (whereClause.isNotEmpty && whereClause.startsWith('{')) {
        selector = jsonDecode(whereClause) as Map<String, dynamic>;
      }
    } catch (_) {}

    final res = await coll.update(selector, data);
    return (res['nModified'] as int?) ?? 1;
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    if (_db == null || !_db!.isConnected) await connect();
    final coll = _db!.collection(tableOrCollection);
    Map<String, dynamic> selector = {};
    try {
      if (whereClause.isNotEmpty && whereClause.startsWith('{')) {
        selector = jsonDecode(whereClause) as Map<String, dynamic>;
      }
    } catch (_) {}

    await coll.deleteMany(selector);
    return 1;
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    if (_db == null || !_db!.isConnected) await connect();
    final coll = _db!.collection(tableOrCollection);
    await coll.insertOne(data);
    return 1;
  }
}
