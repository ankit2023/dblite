import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppRoutes {
  home(name: "home", path: "/"),
  docs(name: "docs", path: "/docs");

  final String name;
  final String path;
  const AppRoutes({required this.name, required this.path});
}

extension AppRoutesExtension on BuildContext {
  void back() => pop();

  void goToHome() => goNamed(AppRoutes.home.name);
  void goToDocs() => goNamed(AppRoutes.docs.name);
}
