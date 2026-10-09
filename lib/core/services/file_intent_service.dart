import 'dart:async';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class FileIntentService {
  FileIntentService._();
  static final FileIntentService instance = FileIntentService._();

  static const MethodChannel _channel = MethodChannel('me.ankit.dblite/file_intent');

  void Function(String dbName, String dbPath)? _onFileReceived;

  void initialize({required void Function(String dbName, String dbPath) onFileReceived}) {
    _onFileReceived = onFileReceived;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onFileOpened') {
        final filePath = call.arguments as String?;
        if (filePath != null && filePath.isNotEmpty) {
          _handlePath(filePath);
        }
      }
    });

    _checkInitialFile();
  }

  Future<void> _checkInitialFile() async {
    try {
      final initialPath = await _channel.invokeMethod<String>('getInitialFile');
      if (initialPath != null && initialPath.isNotEmpty) {
        _handlePath(initialPath);
      }
    } catch (e) {
      // Ignore if channel is not implemented on other platforms
    }
  }

  void _handlePath(String filePath) {
    final dbName = p.basenameWithoutExtension(filePath);
    _onFileReceived?.call(dbName.isEmpty ? 'Database' : dbName, filePath);
  }
}
