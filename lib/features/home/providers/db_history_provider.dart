import 'dart:async';

import 'package:dblite/core/utils/database_type.dart';
import 'package:dblite/features/home/models/db_history.dart';
import 'package:dblite/features/home/providers/db_history_service_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DbHistoryNotifier extends AsyncNotifier<List<DbHistory>> {
  @override
  FutureOr<List<DbHistory>> build() {
    final dbHistoryService = ref.read(dbHistoryServiceProvider);
    return dbHistoryService.getHistories();
  }

  Future<void> getDbHistories() async {
    state = AsyncLoading();
    try {
      final dbHistoryService = ref.read(dbHistoryServiceProvider);
      final data = await dbHistoryService.getHistories();
      state = AsyncData(data);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> saveHistory({
    required String dbName,
    required String dbPath,
  }) async {
    final histories = state.value ?? [];
    state = AsyncLoading();
    try {
      final history = DbHistory(
        dbName: dbName,
        dbPath: dbPath,
        dbType: DatabaseType.sqlite,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final dbHistoryService = ref.read(dbHistoryServiceProvider);
      final data = await dbHistoryService.saveHistory(history);
      state = AsyncData([data, ...histories]);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final dbHistoryProvider = AsyncNotifierProvider(DbHistoryNotifier.new);
