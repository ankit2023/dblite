import 'package:dblite/features/docs/models/sql_category.dart';

class SqlDocExample {
  final String title;
  final String code;
  final String? explanation;

  const SqlDocExample({
    required this.title,
    required this.code,
    this.explanation,
  });
}

/// Domain entity representing a curated SQL Reference Documentation entry.
class SqlReferenceDoc {
  final String id;
  final String name;
  final SqlCategory category;
  final String description;
  final String syntax;
  final List<SqlDocExample> examples;
  final String? tip;
  final List<String> tags;

  const SqlReferenceDoc({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.syntax,
    required this.examples,
    this.tip,
    this.tags = const [],
  });
}

// Backward compatibility aliases
typedef SqlCommands = SqlReferenceDoc;
typedef SqlExample = SqlDocExample;
