import 'package:equatable/equatable.dart';

import 'package:dblite/core/utils/database_type.dart';

class DbHistory extends Equatable {
  final int? id;
  final String dbName;
  final DatabaseType dbType;
  final String? dbPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DbHistory({
    this.id,
    required this.dbName,
    required this.dbType,
    this.dbPath,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props {
    return [id, dbName, dbType, dbPath, createdAt, updatedAt];
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'db_name': dbName,
      'db_type': dbType.name,
      'db_path': dbPath,
      'created_at': createdAt.toString(),
      'updated_at': updatedAt.toString(),
    };
  }

  factory DbHistory.fromMap(Map<String, dynamic> map) {
    return DbHistory(
      id: (map['id'] as num).toInt(),
      dbName: map['db_name'],
      dbType: DatabaseType.fromName(map['db_type']),
      dbPath: map['db_path'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }

  DbHistory copyWith({
    int? id,
    String? dbName,
    DatabaseType? dbType,
    String? dbPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DbHistory(
      id: id ?? this.id,
      dbName: dbName ?? this.dbName,
      dbType: dbType ?? this.dbType,
      dbPath: dbPath ?? this.dbPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
