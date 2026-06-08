import 'dart:async';
import 'dart:io';

import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/home/providers/db_name_provider.dart';
import 'package:dblite/features/home/providers/db_path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

class SqliteDbNotifier extends AsyncNotifier<Database?> {
  @override
  FutureOr<Database?> build() {
    return null;
  }

  Future<void> createDatabase() async {
    final dbName = ref.read(dbNameProvider).text.trim();
    final path = ref.read(dbPathProvider).value;

    if (dbName.isEmpty || path == null || path.isEmpty) return;
    final dbPath = join(path, '$dbName.db');

    state = const AsyncLoading();
    try {
      final isGranted = await Permission.manageExternalStorage.isGranted;
      if (!isGranted) {
        final status = await Permission.manageExternalStorage.request();
        if (status != PermissionStatus.granted) {
          state = AsyncError(
            Exception('Storage permission denied'),
            StackTrace.current,
          );
          return;
        }
      }

      final exists = await File(dbPath).exists();

      if (exists) {
        state = AsyncError(
          Exception('Database already exists'),
          StackTrace.current,
        );
        return;
      }

      final db = await openDatabase(dbPath);

      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);
      state = AsyncData(db);
    } catch (e, stackTrace) {
      state = AsyncError(e, stackTrace);
    }
  }
}

final sqliteDbProvider = AsyncNotifierProvider<SqliteDbNotifier, Database?>(
  SqliteDbNotifier.new,
);
