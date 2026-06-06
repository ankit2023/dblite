import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseNotifier extends AsyncNotifier<Database?> {
  @override
  FutureOr<Database?> build() {
    return null;
  }

  Future<void> createDatabase(String dbName, String path) async {
    state = const AsyncLoading();
    try {
      final db = await openDatabase(path);
      state = AsyncValue.data(db);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
    }
  }
}

final databaseProvider = AsyncNotifierProvider<DatabaseNotifier, Database?>(
  DatabaseNotifier.new,
);
