import 'dart:convert';
import 'package:dblite/core/database/database_engine.dart';
import 'package:mongo_dart/mongo_dart.dart' as mongo;

class MongoEngine implements DatabaseEngine {
  @override
  final DatabaseConnectionConfig config;

  mongo.Db? _db;
  Future<void>? _connectingFuture;

  MongoEngine(this.config);

  @override
  bool get isConnected =>
      _db != null && _db!.isConnected && _db!.state == mongo.State.open;

  String _buildUri() {
    if (config.connectionUri != null && config.connectionUri!.isNotEmpty) {
      return config.connectionUri!;
    }
    final auth = (config.username != null && config.username!.isNotEmpty)
        ? '${Uri.encodeComponent(config.username!)}:${Uri.encodeComponent(config.password ?? "")}@'
        : '';
    final host = config.host ?? 'localhost';
    final port = config.port ?? 27017;
    final dbName = config.databaseName.isNotEmpty ? config.databaseName : 'admin';
    final sslParam = config.useSsl ? '?tls=true' : '';
    return 'mongodb://$auth$host:$port/$dbName$sslParam';
  }

  @override
  Future<void> connect() {
    if (_connectingFuture != null) {
      return _connectingFuture!;
    }
    final future = _performConnect();
    _connectingFuture = future;
    return future.whenComplete(() {
      _connectingFuture = null;
    });
  }

  Future<void> _performConnect() async {
    await disconnect();

    final uri = _buildUri();
    _db = await mongo.Db.create(uri);

    // Ensure database name is set on _db (mongo_dart leaves it null for SRV URIs without path)
    final parsedUri = Uri.tryParse(uri);
    String targetDb = 'admin';
    if (parsedUri != null &&
        parsedUri.pathSegments.isNotEmpty &&
        parsedUri.pathSegments.first.isNotEmpty) {
      targetDb = parsedUri.pathSegments.first;
    } else if (config.databaseName.isNotEmpty) {
      targetDb = config.databaseName;
    }
    if (_db!.databaseName == null || _db!.databaseName!.isEmpty) {
      _db!.databaseName = targetDb;
    }

    try {
      await _db!.open();
    } catch (e) {
      await disconnect();
      final errStr = e.toString();
      if (errStr.contains('TLSV1_ALERT_INTERNAL_ERROR') ||
          errStr.contains('HandshakeException')) {
        throw Exception(
          'MongoDB Atlas TLS Handshake Rejected (TLSV1_ALERT_INTERNAL_ERROR).\n\n'
          'MongoDB Atlas blocks connections unless your IP is in the Network Access Whitelist.\n\n'
          'To fix this in MongoDB Atlas:\n'
          '1. Go to cloud.mongodb.com\n'
          '2. Navigate to "Network Access" under Security\n'
          '3. Click "Add IP Address"\n'
          '4. Select "Allow Access from Anywhere" (0.0.0.0/0) or add your current IP\n'
          '5. Wait 1 minute for Atlas to apply and test connection again.',
        );
      } else if (errStr.toLowerCase().contains('auth') ||
          errStr.contains('AuthenticationFailed')) {
        throw Exception(
          'MongoDB Authentication Failed.\n\n'
          'Please verify your database username and password in the connection URI.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    final dbToClose = _db;
    _db = null;
    if (dbToClose != null) {
      try {
        await dbToClose.close();
      } catch (_) {}
    }
  }

  @override
  Future<bool> testConnection() async {
    try {
      await connect();
      final ok = _db?.isConnected == true;
      await disconnect();
      return ok;
    } catch (e) {
      try {
        await disconnect();
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> _ensureConnected() async {
    if (_db == null || !_db!.isConnected || _db!.state != mongo.State.open) {
      await connect();
    }
  }

  Future<T> _withAutoReconnect<T>(Future<T> Function() action) async {
    await _ensureConnected();
    try {
      return await action();
    } catch (e) {
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('socket') ||
          errStr.contains('connection') ||
          errStr.contains('closed') ||
          errStr.contains('abort') ||
          errStr.contains('broken pipe')) {
        try {
          await disconnect();
          await connect();
          return await action();
        } catch (_) {
          rethrow;
        }
      }
      rethrow;
    }
  }

  @override
  Future<List<String>> listTablesOrCollections() async {
    return await _withAutoReconnect(() async {
      final names = await _db!.getCollectionNames();
      return names.where((n) => n != null && !n.startsWith('system.')).cast<String>().toList();
    });
  }

  Future<Map<String, dynamic>> createCollection(String name) async {
    return await _withAutoReconnect(() => _db!.createCollection(name));
  }

  Future<bool> dropCollection(String name) async {
    return await _withAutoReconnect(() => _db!.dropCollection(name));
  }

  Future<int> countDocuments(String collectionName) async {
    return await _withAutoReconnect(() async {
      final coll = _db!.collection(collectionName);
      return await coll.count();
    });
  }

  @override
  Future<UniversalQueryResult> executeQuery(String query) async {
    final stopwatch = Stopwatch()..start();

    try {
      return await _withAutoReconnect(() async {
        final trimmed = query.trim();
        if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
          final command = jsonDecode(trimmed) as Map<String, dynamic>;
          Map<String, dynamic> res;
          try {
            res = await _db!.runCommand(Map<String, Object>.from(command));
          } catch (_) {
            final dbCmd = mongo.DbCommand.createQueryDbCommand(_db!, command);
            res = await _db!.executeDbCommand(dbCmd);
          }
          stopwatch.stop();

          List<Map<String, dynamic>> rows = [];
          if (res.containsKey('cursor') &&
              res['cursor'] is Map &&
              res['cursor']['firstBatch'] is List) {
            rows = (res['cursor']['firstBatch'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
          } else {
            rows = [res];
          }

          final cols = <String>{};
          for (final row in rows) {
            cols.addAll(row.keys);
          }

          return UniversalQueryResult(
            rows: rows,
            columns: cols.toList(),
            affectedRows: rows.length,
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
      });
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
    final stopwatch = Stopwatch()..start();

    try {
      return await _withAutoReconnect(() async {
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
      });
    } catch (e) {
      stopwatch.stop();
      return UniversalQueryResult(
        error: e.toString(),
        executionTimeMs: stopwatch.elapsedMilliseconds,
      );
    }
  }

  Map<String, dynamic> _normalizeSelector(Map<String, dynamic> raw) {
    final copy = Map<String, dynamic>.from(raw);
    if (copy.containsKey('_id') && copy['_id'] is String) {
      final idStr = copy['_id'] as String;
      final clean = idStr.replaceAll(RegExp(r'^ObjectId\(["' "'" r']?|["' "'" r']?\)$'), '');
      if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(clean)) {
        try {
          copy['_id'] = mongo.ObjectId.parse(clean);
        } catch (_) {}
      }
    }
    return copy;
  }

  @override
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  ) async {
    return await _withAutoReconnect(() async {
      final coll = _db!.collection(tableOrCollection);
      Map<String, dynamic> selector = {};
      try {
        if (whereClause.isNotEmpty && whereClause.startsWith('{')) {
          selector = jsonDecode(whereClause) as Map<String, dynamic>;
        }
      } catch (_) {}

      final normalized = _normalizeSelector(selector);
      final cleanData = Map<String, dynamic>.from(data)..remove('_id');
      final modifier = mongo.modify;
      for (final e in cleanData.entries) {
        modifier.set(e.key, e.value);
      }
      final res = await coll.updateOne(normalized, modifier);
      return res.nModified;
    });
  }

  @override
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  ) async {
    return await _withAutoReconnect(() async {
      final coll = _db!.collection(tableOrCollection);
      Map<String, dynamic> selector = {};
      try {
        if (whereClause.isNotEmpty && whereClause.startsWith('{')) {
          selector = jsonDecode(whereClause) as Map<String, dynamic>;
        }
      } catch (_) {}

      final normalized = _normalizeSelector(selector);
      final res = await coll.deleteOne(normalized);
      return res.nRemoved;
    });
  }

  @override
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  ) async {
    return await _withAutoReconnect(() async {
      final coll = _db!.collection(tableOrCollection);
      await coll.insertOne(data);
      return 1;
    });
  }
}
