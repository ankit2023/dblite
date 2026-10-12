import 'package:dblite/features/docs/data/catalogs/advanced_commands.dart';
import 'package:dblite/features/docs/data/catalogs/basic_commands.dart';
import 'package:dblite/features/docs/data/catalogs/functions_commands.dart';
import 'package:dblite/features/docs/data/catalogs/intermediate_commands.dart';
import 'package:dblite/features/docs/models/sql_category.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

/// Centralized repository catalog for SQL Reference Documentation.
class SqlReferenceCatalog {
  SqlReferenceCatalog._();

  static const List<SqlReferenceDoc> all = [
    ...basicCommands,
    ...intermediateCommands,
    ...advancedCommands,
    ...functionCommands,
  ];

  static List<SqlReferenceDoc> byCategory(SqlCategory category) {
    return all.where((doc) => doc.category == category).toList();
  }

  static List<SqlReferenceDoc> search(String query) {
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return all;
    return all.where((doc) {
      return doc.name.toLowerCase().contains(clean) ||
          doc.description.toLowerCase().contains(clean) ||
          doc.tags.any((tag) => tag.toLowerCase().contains(clean)) ||
          doc.syntax.toLowerCase().contains(clean);
    }).toList();
  }
}
