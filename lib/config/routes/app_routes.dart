import 'package:dblite/features/docs/models/sql_commands.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppRoutes {
  home(name: "home", path: "/"),
  database(name: 'database', path: '/database'),
  docs(name: "docs", path: "/docs"),
  docDetails(name: "docDetails", path: "/docs/details");

  final String name;
  final String path;
  const AppRoutes({required this.name, required this.path});
}

extension AppRoutesExtension on BuildContext {
  void back() => pop();

  void goToHome() => goNamed(AppRoutes.home.name);
  void goToDocs() => goNamed(AppRoutes.docs.name);
  void goToDocDetails(SqlCommands doc) =>
      pushNamed(AppRoutes.docDetails.name, extra: doc);
}
