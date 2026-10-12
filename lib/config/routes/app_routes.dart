import 'package:dblite/features/docs/models/sql_commands.dart';
import 'package:dblite/features/remote_db/screens/mongo_screen.dart';
import 'package:dblite/features/remote_db/screens/remote_sql_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppRoutes {
  home(name: "home", path: "/"),
  sqlite(name: 'sqlite', path: '/sqlite'),
  remoteSql(name: 'remoteSql', path: '/remote-sql'),
  mongo(name: 'mongo', path: '/mongo'),
  mongoDocEditor(name: 'mongoDocEditor', path: '/mongo/doc-editor'),
  sqlLogs(name: 'sqlLogs', path: '/sqlite/logs'),
  docs(name: "docs", path: "/docs"),
  docDetails(name: "docDetails", path: "/docs/details"),
  onboarding(name: "onboarding", path: "/onboarding");

  final String name;
  final String path;
  const AppRoutes({required this.name, required this.path});
}

extension AppRoutesExtension on BuildContext {
  void back() => pop();

  void goToHome() => goNamed(AppRoutes.home.name);
  void goToSqlite() => pushNamed(AppRoutes.sqlite.name);
  void goToRemoteSql() {
    try {
      push(AppRoutes.remoteSql.path);
    } catch (_) {
      Navigator.of(this).push(
        MaterialPageRoute(builder: (_) => const RemoteSqlScreen()),
      );
    }
  }

  void goToMongo() {
    try {
      push(AppRoutes.mongo.path);
    } catch (_) {
      Navigator.of(this).push(
        MaterialPageRoute(builder: (_) => const MongoScreen()),
      );
    }
  }

  Future<bool?> goToMongoDocEditor({
    required String collectionName,
    Map<String, dynamic>? initialDocument,
    bool isEdit = false,
    Future<bool> Function(Map<String, dynamic> document)? onSave,
  }) {
    return pushNamed<bool>(
      AppRoutes.mongoDocEditor.name,
      extra: {
        'collectionName': collectionName,
        'initialDocument': initialDocument,
        'isEdit': isEdit,
        'onSave': onSave,
      },
    );
  }

  void goToSqlLogs() => pushNamed(AppRoutes.sqlLogs.name);
  void goToDocs() => goNamed(AppRoutes.docs.name);
  void goToDocDetails(SqlCommands doc) =>
      pushNamed(AppRoutes.docDetails.name, extra: doc);
  void goToOnboarding() => goNamed(AppRoutes.onboarding.name);
}
