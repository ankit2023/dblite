import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/database/db_service.dart';
import '../database_explorer/schema_models.dart';

class VisualCrudController extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  VisualCrudController(this._ref) : super(const AsyncValue.data(null));

  DbService get _dbService => _ref.read(dbServiceProvider);

  // Insert record
  Future<void> insertRecord(String tableName, Map<String, Object?> values) async {
    if (!_dbService.isOpen) throw Exception('No open database');

    state = const AsyncValue.loading();
    
    try {
      final columns = values.keys.toList();
      final bindParams = List.filled(columns.length, '?').join(', ');
      final sql = "INSERT INTO '$tableName' (${columns.map((c) => "\"$c\"").join(', ')}) VALUES ($bindParams);";
      
      final bindValues = columns.map((c) => values[c]).toList();
      
      // Execute as raw query
      await _dbService.db!.rawInsert(sql, bindValues);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  // Update record
  Future<void> updateRecord(
    String tableName,
    Map<String, Object?> newValues,
    Map<String, Object?> originalRow,
    List<ColumnSchemaModel> columnsDefinition,
  ) async {
    if (!_dbService.isOpen) throw Exception('No open database');

    state = const AsyncValue.loading();

    try {
      // Find identifying columns (PKs if exist, otherwise all columns)
      final pks = columnsDefinition.where((c) => c.isPrimaryKey).toList();
      final identifyingCols = pks.isNotEmpty ? pks : columnsDefinition;

      // Build SET clause
      final setColumns = newValues.keys.toList();
      final setClause = setColumns.map((c) => "\"$c\" = ?").join(", ");
      
      // Build WHERE clause
      final whereClause = identifyingCols.map((c) => "\"${c.name}\" = ?").join(" AND ");

      final sql = "UPDATE '$tableName' SET $setClause WHERE $whereClause;";

      // Compile values: set values first, then where values
      final setValues = setColumns.map((c) => newValues[c]).toList();
      final whereValues = identifyingCols.map((c) => originalRow[c.name]).toList();
      final allValues = [...setValues, ...whereValues];

      await _dbService.db!.rawUpdate(sql, allValues);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }
}

// Provider
final visualCrudControllerProvider = StateNotifierProvider<VisualCrudController, AsyncValue<void>>((ref) {
  return VisualCrudController(ref);
});
