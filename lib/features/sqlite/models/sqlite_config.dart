import 'package:equatable/equatable.dart';
import 'package:sqflite/sqflite.dart';

class SqliteConfig extends Equatable {
  final String name;
  final String path;
  final Database database;

  const SqliteConfig({
    required this.name,
    required this.path,
    required this.database,
  });

  @override
  List<Object> get props => [name, path, database];

  SqliteConfig copyWith({String? name, String? path, Database? database}) {
    return SqliteConfig(
      name: name ?? this.name,
      path: path ?? this.path,
      database: database ?? this.database,
    );
  }
}
