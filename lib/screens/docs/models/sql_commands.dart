import 'package:dblite/screens/docs/models/sql_category.dart';

class SqlExample {
  final String title;
  final String code;

  const SqlExample({
    required this.title,
    required this.code,
  });
}

class SqlCommands {
  final String id;
  final String name;
  final SqlCategory category;
  final String description;
  final String syntax;
  final List<SqlExample> examples;

  const SqlCommands({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.syntax,
    required this.examples,
  });
}
