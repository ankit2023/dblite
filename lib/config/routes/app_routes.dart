import 'package:dblite/features/docs/models/sql_commands.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppRoutes {
  home(name: "home", path: "/"),
  sqlite(name: 'sqlite', path: '/sqlite'),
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
  void goToSqlLogs() => pushNamed(AppRoutes.sqlLogs.name);
  void goToDocs() => goNamed(AppRoutes.docs.name);
  void goToDocDetails(SqlCommands doc) =>
      pushNamed(AppRoutes.docDetails.name, extra: doc);
  void goToOnboarding() => goNamed(AppRoutes.onboarding.name);
}
