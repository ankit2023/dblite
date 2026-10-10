import 'package:equatable/equatable.dart';

class ColumnInfo extends Equatable {
  final String name;
  final String type;
  final bool notNull;
  final dynamic defaultValue;
  final bool isPrimaryKey;
  final bool isAutoIncrement;

  const ColumnInfo({
    required this.name,
    required this.type,
    this.notNull = false,
    this.defaultValue,
    this.isPrimaryKey = false,
    this.isAutoIncrement = false,
  });

  bool get hasDatabaseDefault => defaultValue != null || isAutoIncrement;

  bool get isBoolean =>
      type.contains('BOOL') ||
      type == 'TINYINT(1)' ||
      type.startsWith('TINYINT(1)');

  bool get isInteger =>
      !isBoolean &&
      (type.contains('INT') ||
          type.contains('INTEGER') ||
          type.contains('SERIAL'));

  bool get isReal =>
      type.contains('REAL') ||
      type.contains('FLOAT') ||
      type.contains('DOUBLE') ||
      type.contains('DECIMAL') ||
      type.contains('NUMERIC');

  bool get isDateTime =>
      type.contains('DATE') ||
      type.contains('TIME') ||
      type.contains('TIMESTAMP');

  bool get isDateOnly =>
      type.contains('DATE') && !type.contains('TIME');

  bool get isTimeOnly =>
      type.contains('TIME') && !type.contains('DATE');

  @override
  List<Object?> get props =>
      [name, type, notNull, defaultValue, isPrimaryKey, isAutoIncrement];
}
