import 'package:equatable/equatable.dart';

class DbHistory extends Equatable {
  final int id;
  final String dbName;
  final String dbPath;
  final DateTime createdAt;

  const DbHistory({
    required this.id,
    required this.dbName,
    required this.dbPath,
    required this.createdAt,
  });

  @override
  List<Object?> get props {
    return [id, dbName, dbPath, createdAt];
  }

  factory DbHistory.fromMap(Map<String, dynamic> map) {
    return DbHistory(
      id: (map['id'] as num).toInt(),
      dbName: map['db_name'],
      dbPath: map['db_path'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }

  DbHistory copyWith({
    int? id,
    String? dbName,
    String? dbPath,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DbHistory(
      id: id ?? this.id,
      dbName: dbName ?? this.dbName,
      dbPath: dbPath ?? this.dbPath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
