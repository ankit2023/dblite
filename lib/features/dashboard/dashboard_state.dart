import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/database/db_service.dart';
import '../../shared/providers/shared_prefs.dart';
import 'recent_db_model.dart';

enum DbSortType {
  lastOpened,
  created,
  name,
  size,
}

// Search query provider
final dashboardSearchQueryProvider = StateProvider<String>((ref) => '');

// Sort type provider
final dashboardSortTypeProvider = StateProvider<DbSortType>((ref) => DbSortType.lastOpened);

// StateNotifier for Recent Databases
class DashboardController extends StateNotifier<List<RecentDbModel>> {
  final Ref _ref;
  static const String _storageKey = 'dblite_recent_databases';

  DashboardController(this._ref) : super([]) {
    _loadRecents();
  }

  SharedPreferences get _prefs => _ref.read(sharedPreferencesProvider);
  DbService get _dbService => _ref.read(dbServiceProvider);

  // Load from local storage
  void _loadRecents() {
    try {
      final jsonString = _prefs.getString(_storageKey);
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        final list = jsonList
            .map((item) => RecentDbModel.fromJson(item as Map<String, dynamic>))
            .toList();
        
        // Filter out files that no longer exist on disk
        final existingList = list.where((db) {
          final file = File(db.path);
          return file.existsSync();
        }).toList();
        
        state = existingList;
        if (existingList.length != list.length) {
          _saveRecents(); // Update storage if some files were deleted externally
        }
      }
    } catch (_) {
      state = [];
    }
  }

  // Save to local storage
  Future<void> _saveRecents() async {
    try {
      final jsonString = jsonEncode(state.map((db) => db.toJson()).toList());
      await _prefs.setString(_storageKey, jsonString);
    } catch (_) {}
  }

  // Open database and update recent list
  Future<void> openDatabaseFile(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw Exception('Database file does not exist.');
    }

    final stat = await file.stat();
    
    // Add or update in list
    final existingIndex = state.indexWhere((db) => db.path == path);
    final now = DateTime.now();
    
    RecentDbModel updatedItem;
    if (existingIndex != -1) {
      final existingItem = state[existingIndex];
      updatedItem = existingItem.copyWith(
        size: stat.size,
        lastOpenedAt: now,
      );
      state = [
        updatedItem,
        ...state.where((db) => db.path != path),
      ];
    } else {
      updatedItem = RecentDbModel(
        path: path,
        name: p.basename(path),
        size: stat.size,
        createdAt: stat.changed,
        lastOpenedAt: now,
      );
      state = [updatedItem, ...state];
    }

    // Connect database in DbService
    await _dbService.openDb(path);
    _ref.read(activeDbPathProvider.notifier).state = path;

    await _saveRecents();
  }

  // Create new database
  Future<void> createNewDatabase(String name, String? customFolder) async {
    if (name.trim().isEmpty) {
      throw Exception('Database name cannot be empty.');
    }

    final cleanName = name.replaceAll(RegExp(r'[<>:"/\\|?*]'), ''); // sanitize name
    final dbName = cleanName.endsWith('.db') || cleanName.endsWith('.sqlite') || cleanName.endsWith('.sqlite3')
        ? cleanName
        : '$cleanName.db';

    String folderPath;
    if (customFolder != null && customFolder.isNotEmpty) {
      folderPath = customFolder;
    } else {
      final appDocsDir = await getApplicationDocumentsDirectory();
      folderPath = p.join(appDocsDir.path, 'databases');
    }

    final fullPath = p.join(folderPath, dbName);
    final file = File(fullPath);
    if (file.existsSync()) {
      throw Exception('A database with this name already exists at this location.');
    }

    // Ensure parent directory exists
    await file.parent.create(recursive: true);

    // Opening it using sqflite automatically creates the SQLite file
    await _dbService.openDb(fullPath);
    _ref.read(activeDbPathProvider.notifier).state = fullPath;

    // Add to recent list
    final now = DateTime.now();
    final newDb = RecentDbModel(
      path: fullPath,
      name: dbName,
      size: 0,
      createdAt: now,
      lastOpenedAt: now,
    );

    state = [newDb, ...state];
    await _saveRecents();
  }

  // Import database by copying to sandbox
  Future<void> importDatabaseFile(String pickedPath) async {
    final file = File(pickedPath);
    if (!file.existsSync()) {
      throw Exception('Selected database file does not exist.');
    }

    final appDocsDir = await getApplicationDocumentsDirectory();
    final folderPath = p.join(appDocsDir.path, 'databases');
    await Directory(folderPath).create(recursive: true);

    final dbName = p.basename(pickedPath);
    final targetPath = p.join(folderPath, dbName);
    
    // Copy to sandbox
    await file.copy(targetPath);
    
    // Open the imported file
    await openDatabaseFile(targetPath);
  }

  // Remove from recent list (do not delete file)
  Future<void> removeRecent(String path) async {
    state = state.where((db) => db.path != path).toList();
    await _saveRecents();
    if (_ref.read(activeDbPathProvider) == path) {
      await _dbService.closeDb();
      _ref.read(activeDbPathProvider.notifier).state = null;
    }
  }

  // Toggle pinning status
  Future<void> togglePin(String path) async {
    state = state.map((db) {
      if (db.path == path) {
        return db.copyWith(isPinned: !db.isPinned);
      }
      return db;
    }).toList();
    await _saveRecents();
  }

  // Rename database file
  Future<void> renameDatabase(String path, String newName) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw Exception('Database file does not exist.');
    }

    final cleanName = newName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '');
    final finalName = cleanName.endsWith('.db') || cleanName.endsWith('.sqlite') || cleanName.endsWith('.sqlite3')
        ? cleanName
        : '$cleanName.db';

    final newPath = p.join(file.parent.path, finalName);
    final targetFile = File(newPath);
    if (targetFile.existsSync()) {
      throw Exception('A database with this name already exists.');
    }

    // Close db connection if active
    final isActive = _ref.read(activeDbPathProvider) == path;
    if (isActive) {
      await _dbService.closeDb();
    }

    // Move file
    await file.rename(newPath);

    // Update list
    state = state.map((db) {
      if (db.path == path) {
        return db.copyWith(
          path: newPath,
          name: finalName,
        );
      }
      return db;
    }).toList();

    await _saveRecents();

    // Reopen connection if was active
    if (isActive) {
      await _dbService.openDb(newPath);
      _ref.read(activeDbPathProvider.notifier).state = newPath;
    }
  }

  // Duplicate database file
  Future<void> duplicateDatabase(String path, String duplicateName) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw Exception('Original database file does not exist.');
    }

    final cleanName = duplicateName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '');
    final finalName = cleanName.endsWith('.db') || cleanName.endsWith('.sqlite') || cleanName.endsWith('.sqlite3')
        ? cleanName
        : '$cleanName.db';

    final newPath = p.join(file.parent.path, finalName);
    final targetFile = File(newPath);
    if (targetFile.existsSync()) {
      throw Exception('A database with this name already exists.');
    }

    // Copy file
    await file.copy(newPath);
    final copyStat = await targetFile.stat();

    // Insert in recents list
    final now = DateTime.now();
    final duplicateDb = RecentDbModel(
      path: newPath,
      name: finalName,
      size: copyStat.size,
      createdAt: now,
      lastOpenedAt: now,
    );

    state = [duplicateDb, ...state];
    await _saveRecents();
  }

  // Delete database file permanently
  Future<void> deleteDatabasePermanently(String path) async {
    final file = File(path);
    
    // Close db connection if active
    final isActive = _ref.read(activeDbPathProvider) == path;
    if (isActive) {
      await _dbService.closeDb();
      _ref.read(activeDbPathProvider.notifier).state = null;
    }

    // Delete file
    if (file.existsSync()) {
      await file.delete();
    }

    // Remove from recent list
    state = state.where((db) => db.path != path).toList();
    await _saveRecents();
  }

  // Refresh recent list data (size / existence check)
  Future<void> refreshList() async {
    final refreshedList = <RecentDbModel>[];
    for (final db in state) {
      final file = File(db.path);
      if (file.existsSync()) {
        final stat = await file.stat();
        refreshedList.add(db.copyWith(size: stat.size));
      }
    }
    state = refreshedList;
    await _saveRecents();
  }
}

// Controller Provider
final dashboardControllerProvider = StateNotifierProvider<DashboardController, List<RecentDbModel>>((ref) {
  return DashboardController(ref);
});

// Filtered and Sorted Databases list provider
final filteredDatabasesProvider = Provider<List<RecentDbModel>>((ref) {
  final allDbs = ref.watch(dashboardControllerProvider);
  final query = ref.watch(dashboardSearchQueryProvider).toLowerCase();
  final sortType = ref.watch(dashboardSortTypeProvider);

  // Apply search query filter
  var list = allDbs;
  if (query.isNotEmpty) {
    list = list.where((db) => db.name.toLowerCase().contains(query) || db.path.toLowerCase().contains(query)).toList();
  }

  // Pin items are always placed on top, but sorted within themselves. Non-pinned are placed below, sorted within themselves.
  final pinned = list.where((db) => db.isPinned).toList();
  final unpinned = list.where((db) => !db.isPinned).toList();

  void sort(List<RecentDbModel> subList) {
    switch (sortType) {
      case DbSortType.lastOpened:
        subList.sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
        break;
      case DbSortType.created:
        subList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case DbSortType.name:
        subList.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case DbSortType.size:
        subList.sort((a, b) => b.size.compareTo(a.size));
        break;
    }
  }

  sort(pinned);
  sort(unpinned);

  return [...pinned, ...unpinned];
});
