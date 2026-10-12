import 'package:flutter/material.dart';

enum DatabaseEngineType {
  sqlite(
    name: 'SQLite',
    defaultPort: 0,
    accentColor: Color(0xFF0284C7),
    isLocalFile: true,
    fileExtension: 'db',
  ),
  postgresql(
    name: 'PostgreSQL',
    defaultPort: 5432,
    accentColor: Color(0xFF336791),
    isLocalFile: false,
    fileExtension: null,
  ),
  mysql(
    name: 'MySQL',
    defaultPort: 3306,
    accentColor: Color(0xFFF29111),
    isLocalFile: false,
    fileExtension: null,
  ),
  mongodb(
    name: 'MongoDB',
    defaultPort: 27017,
    accentColor: Color(0xFF13AA52),
    isLocalFile: false,
    fileExtension: null,
  );

  final String name;
  final int defaultPort;
  final Color accentColor;
  final bool isLocalFile;
  final String? fileExtension;

  const DatabaseEngineType({
    required this.name,
    required this.defaultPort,
    required this.accentColor,
    required this.isLocalFile,
    required this.fileExtension,
  });
}

class UniversalQueryResult {
  final List<String> columns;
  final List<Map<String, dynamic>> rows;
  final int affectedRows;
  final int executionTimeMs;
  final String? error;
  final String? message;

  const UniversalQueryResult({
    this.columns = const [],
    this.rows = const [],
    this.affectedRows = 0,
    this.executionTimeMs = 0,
    this.error,
    this.message,
  });

  bool get isSuccess => error == null;
  bool get hasError => error != null;
}

class DatabaseConnectionConfig {
  final String id;
  final String name;
  final DatabaseEngineType engineType;
  final String? host;
  final int? port;
  final String databaseName;
  final String? username;
  final String? password;
  final bool useSsl;
  final String? connectionUri;
  final String? localFilePath;
  final DateTime lastAccessed;

  const DatabaseConnectionConfig({
    required this.id,
    required this.name,
    required this.engineType,
    this.host,
    this.port,
    required this.databaseName,
    this.username,
    this.password,
    this.useSsl = true,
    this.connectionUri,
    this.localFilePath,
    required this.lastAccessed,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'engineType': engineType.name,
        'host': host,
        'port': port,
        'databaseName': databaseName,
        'username': username,
        'password': password,
        'useSsl': useSsl,
        'connectionUri': connectionUri,
        'localFilePath': localFilePath,
        'lastAccessed': lastAccessed.toIso8601String(),
      };

  factory DatabaseConnectionConfig.fromJson(Map<String, dynamic> json) {
    return DatabaseConnectionConfig(
      id: json['id'] as String,
      name: json['name'] as String,
      engineType: DatabaseEngineType.values.firstWhere(
        (e) => e.name == json['engineType'],
        orElse: () => DatabaseEngineType.sqlite,
      ),
      host: json['host'] as String?,
      port: json['port'] as int?,
      databaseName: json['databaseName'] as String,
      username: json['username'] as String?,
      password: json['password'] as String?,
      useSsl: json['useSsl'] as bool? ?? true,
      connectionUri: json['connectionUri'] as String?,
      localFilePath: json['localFilePath'] as String?,
      lastAccessed: DateTime.tryParse(json['lastAccessed'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Abstract contract for database engines.
abstract interface class DatabaseEngine {
  DatabaseConnectionConfig get config;
  bool get isConnected;

  Future<void> connect();
  Future<void> disconnect();
  Future<bool> testConnection();
  Future<List<String>> listTablesOrCollections();
  Future<UniversalQueryResult> executeQuery(String query);
  Future<UniversalQueryResult> fetchTableRows(
    String tableOrCollection, {
    int limit = 50,
    int offset = 0,
    String? orderBy,
  });
  Future<int> updateRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
    String whereClause,
  );
  Future<int> deleteRecord(
    String tableOrCollection,
    String whereClause,
  );
  Future<int> insertRecord(
    String tableOrCollection,
    Map<String, dynamic> data,
  );
}
