import 'package:go_router/go_router.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/database_explorer/explorer_screen.dart';
import '../features/database_explorer/table_detail_screen.dart';
import '../features/documentation/docs_detail_screen.dart';
import '../features/documentation/docs_list_screen.dart';
import '../features/sql_workspace/workspace_screen.dart';
import '../features/visual_crud/visual_crud_screen.dart';
import 'app_routes.dart';

final appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard.path,
  routes: [
    GoRoute(
      path: AppRoutes.dashboard.path,
      name: AppRoutes.dashboard.name,
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.explorer.path,
      name: AppRoutes.explorer.name,
      builder: (context, state) => const ExplorerScreen(),
    ),
    GoRoute(
      path: AppRoutes.tableDetail.path,
      name: AppRoutes.tableDetail.name,
      builder: (context, state) => const TableDetailScreen(),
    ),
    GoRoute(
      path: AppRoutes.workspace.path,
      name: AppRoutes.workspace.name,
      builder: (context, state) => const WorkspaceScreen(),
    ),
    GoRoute(
      path: AppRoutes.crud.path,
      name: AppRoutes.crud.name,
      builder: (context, state) => const VisualCrudScreen(),
    ),
    GoRoute(
      path: AppRoutes.docs.path,
      name: AppRoutes.docs.name,
      builder: (context, state) => const DocsListScreen(),
    ),
    GoRoute(
      path: AppRoutes.docsDetail.path,
      name: AppRoutes.docsDetail.name,
      builder: (context, state) => const DocsDetailScreen(),
    ),
  ],
);
