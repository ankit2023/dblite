import 'package:dblite/features/docs/data/sql_reference_catalog.dart';
import 'package:dblite/features/docs/models/sql_reference_doc.dart';

/// Legacy alias for backward compatibility with existing codebase.
abstract final class SqlDocsData {
  static List<SqlReferenceDoc> get commands => SqlReferenceCatalog.all;
}
