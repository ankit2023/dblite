import 'dart:async';

import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/features/home/models/db_history_state.dart';
import 'package:dblite/features/home/providers/db_history_service_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dbHistoryProvider = NotifierProvider(DbHistoryNotifier.new);

class DbHistoryNotifier extends Notifier<DbHistoryState> {
  @override
  DbHistoryState build() {
    return DbHistoryState();
  }

  Future<void> getDbHistories() async {
    try {
      if (state.isLoading) return;
      state = state.copyWith(isLoading: true);
      final dbHistoryService = ref.read(dbHistoryServiceProvider);
      final data = await dbHistoryService.getHistories();
      state = state.copyWith(isLoading: false, histories: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> saveHistory({
    required String dbName,
    required String dbPath,
  }) async {
    try {
      final dbHistoryService = ref.read(dbHistoryServiceProvider);
      final data = await dbHistoryService.saveHistory(
        dbName: dbName,
        dbPath: dbPath,
      );
      if (data == null) return;
      state = state.copyWith(histories: [data, ...state.histories]);
    } catch (e) {
      state = state.copyWith(error: e.formattedMessage);
    }
  }

  Future<void> removeHistory(int id) async {
    final histories = state.histories;
    if (histories.isEmpty) return;
    state = state.copyWith(
      histories: histories.where((e) => e.id != id).toList(),
    );

    try {
      final dbHistoryService = ref.read(dbHistoryServiceProvider);
      await dbHistoryService.deleteHistory(id);
      state = state.copyWith(success: "Removed from history!");
    } catch (e) {
      state = state.copyWith(error: e.formattedMessage, histories: histories);
    }
  }
}
