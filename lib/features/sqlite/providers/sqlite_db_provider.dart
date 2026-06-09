import 'dart:async';
import 'dart:io';

import 'package:dblite/core/extensions/error_formatter_ext.dart';
import 'package:dblite/features/home/providers/db_history_provider.dart';
import 'package:dblite/features/sqlite/models/sqlite_config.dart';
import 'package:dblite/features/sqlite/models/sqlite_db_state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';

final sqliteDbProvider = NotifierProvider(SqliteDbNotifier.new);

class SqliteDbNotifier extends Notifier<SqliteDbState> {
  @override
  SqliteDbState build() {
    return SqliteDbState();
  }

  Future<void> _checkAndRequestPermission() async {
    final isGranted = await Permission.manageExternalStorage.isGranted;
    if (!isGranted) {
      final status = await Permission.manageExternalStorage.request();
      if (status != PermissionStatus.granted) {
        throw Exception('Storage permission denied');
      }
    }
  }

  Future<void> createDatabase({
    required String dbName,
    required String path,
  }) async {
    try {
      if (state.isDbLoading) return;
      final dbPath = join(path, '$dbName.db');
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission();
      final exists = await File(dbPath).exists();
      if (exists) {
        throw Exception('Database already exists');
      }
      final db = await openDatabase(dbPath);
      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        success: "Database created successfully",
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> openDatabaseWithNameAndPath({
    required String dbName,
    required String dbPath,
  }) async {
    try {
      if (state.isDbLoading) return;
      state = state.copyWith(isDbLoading: true);

      await _checkAndRequestPermission();

      final exists = await File(dbPath).exists();

      if (!exists) throw Exception('Database not found');

      final db = await openDatabase(dbPath);

      state = state.copyWith(
        config: SqliteConfig(name: dbName, path: dbPath, database: db),
        isDbLoading: false,
        openSqlEditor: true,
      );
      ref
          .read(dbHistoryProvider.notifier)
          .saveHistory(dbName: dbName, dbPath: dbPath);
    } catch (e) {
      state = state.copyWith(isDbLoading: false, error: e.formattedMessage);
    }
  }

  Future<void> openDatabaseFromStorage() async {
    final file = await FilePicker.pickFile(
      dialogTitle: "Select Database",
      allowedExtensions: ["db", "sqlite"],
      type: FileType.custom,
    );

    if (file?.path == null) return;
    final dbPath = file!.path!;
    final dbName = file.name;

    openDatabaseWithNameAndPath(dbName: dbName, dbPath: dbPath);
  }
}
