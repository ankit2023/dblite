import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/documentation/sql_docs.dart';

// Search Query Provider
final docsSearchQueryProvider = StateProvider<String>((ref) => '');

// Category Filter Provider (null means 'All')
final docsCategoryFilterProvider = StateProvider<String?>((ref) => null);

// List of filtered documentation items
final filteredDocsProvider = Provider<List<SqlDocModel>>((ref) {
  final query = ref.watch(docsSearchQueryProvider);
  final category = ref.watch(docsCategoryFilterProvider);

  var docs = SqlDocs.allDocs;

  if (category != null) {
    docs = docs.where((doc) => doc.category == category).toList();
  }

  if (query.trim().isNotEmpty) {
    final lowercaseQuery = query.toLowerCase().trim();
    docs = docs.where((doc) =>
      doc.title.toLowerCase().contains(lowercaseQuery) ||
      doc.description.toLowerCase().contains(lowercaseQuery) ||
      doc.explanation.toLowerCase().contains(lowercaseQuery) ||
      doc.syntax.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  return docs;
});
