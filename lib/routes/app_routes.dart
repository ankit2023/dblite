import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum AppRoutes {
  dashboard,
  explorer,
  tableDetail,
  workspace,
  crud,
  docs,
  docsDetail,
}

extension AppRoutesExtension on AppRoutes {
  String get path {
    switch (this) {
      case AppRoutes.dashboard:
        return '/';
      case AppRoutes.explorer:
        return '/explorer';
      case AppRoutes.tableDetail:
        return '/table-detail';
      case AppRoutes.workspace:
        return '/workspace';
      case AppRoutes.crud:
        return '/crud';
      case AppRoutes.docs:
        return '/docs';
      case AppRoutes.docsDetail:
        return '/docs-detail';
    }
  }
}

extension NavigationExtension on BuildContext {
  void goToDashboard() => goNamed(AppRoutes.dashboard.name);
  
  Future<T?> goToExplorer<T extends Object?>() => pushNamed<T>(AppRoutes.explorer.name);
  
  Future<T?> goToTableDetail<T extends Object?>(String tableName) => pushNamed<T>(
        AppRoutes.tableDetail.name,
        extra: tableName,
      );
      
  Future<T?> goToWorkspace<T extends Object?>() => pushNamed<T>(AppRoutes.workspace.name);
  
  Future<T?> goToCrud<T extends Object?>({required String tableName, Map<String, Object?>? row}) => pushNamed<T>(
        AppRoutes.crud.name,
        extra: {'table': tableName, 'row': row},
      );
      
  Future<T?> goToDocs<T extends Object?>() => pushNamed<T>(AppRoutes.docs.name);
  
  Future<T?> goToDocsDetail<T extends Object?>(Object doc) => pushNamed<T>(
        AppRoutes.docsDetail.name,
        extra: doc,
      );
}
