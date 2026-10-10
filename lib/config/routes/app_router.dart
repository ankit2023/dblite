import 'package:dblite/config/routes/app_routes.dart';
import 'package:dblite/core/layout/base_layout.dart';
import 'package:dblite/core/extensions/app_storage_preference.dart';
import 'package:dblite/core/utils/shared_preference_provider.dart';
import 'package:dblite/features/docs/docs_screen.dart';
import 'package:dblite/features/docs/doc_details_screen.dart';
import 'package:dblite/features/docs/models/sql_commands.dart';
import 'package:dblite/features/home/home_screen.dart';
import 'package:dblite/features/onboarding/onboarding_screen.dart';
import 'package:dblite/features/remote_db/screens/mongo_document_editor_screen.dart';
import 'package:dblite/features/remote_db/screens/mongo_screen.dart';
import 'package:dblite/features/remote_db/screens/remote_sql_screen.dart';
import 'package:dblite/features/sqlite/screens/sql_logs_screen.dart';
import 'package:dblite/features/sqlite/sqlite_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final class AppRouter {
  final Ref ref;

  AppRouter(this.ref) {
    _router = GoRouter(
      routes: _routes,
      debugLogDiagnostics: true,
      redirect: (context, state) {
        final pref = ref.read(sharedPreferenceProvider);
        final completed = pref.isOnboardingCompleted();
        final isGoingToOnboarding = state.matchedLocation == '/onboarding';

        if (!completed) {
          return '/onboarding';
        }

        if (completed && isGoingToOnboarding) {
          return '/';
        }

        return null;
      },
    );
  }

  late final GoRouter _router;
  GoRouter get router => _router;

  List<RouteBase> get _routes {
    return [
      ShellRoute(
        builder: (context, state, child) => BaseLayout(child: child),
        routes: [
          GoRoute(
            name: AppRoutes.home.name,
            path: AppRoutes.home.path,
            builder: (context, state) => HomeScreen(),
          ),
          GoRoute(
            name: AppRoutes.docs.name,
            path: AppRoutes.docs.path,
            builder: (context, state) => DocsScreen(),
          ),
        ],
      ),
      GoRoute(
        name: AppRoutes.sqlite.name,
        path: AppRoutes.sqlite.path,
        builder: (context, state) => SqliteScreen(),
      ),
      GoRoute(
        name: AppRoutes.remoteSql.name,
        path: AppRoutes.remoteSql.path,
        builder: (context, state) => const RemoteSqlScreen(),
      ),
      GoRoute(
        name: AppRoutes.mongo.name,
        path: AppRoutes.mongo.path,
        builder: (context, state) => const MongoScreen(),
      ),
      GoRoute(
        name: AppRoutes.mongoDocEditor.name,
        path: AppRoutes.mongoDocEditor.path,
        builder: (context, state) {
          if (state.extra is MongoDocumentEditorArgs) {
            final args = state.extra as MongoDocumentEditorArgs;
            return MongoDocumentEditorScreen(
              collectionName: args.collectionName,
              initialDocument: args.initialDocument,
              isEdit: args.isEdit,
              onSave: args.onSave,
            );
          } else if (state.extra is Map<String, dynamic>) {
            final map = state.extra as Map<String, dynamic>;
            return MongoDocumentEditorScreen(
              collectionName: (map['collectionName'] as String?) ?? 'documents',
              initialDocument: map['initialDocument'] as Map<String, dynamic>?,
              isEdit: (map['isEdit'] as bool?) ?? false,
              onSave: map['onSave'] as Future<bool> Function(Map<String, dynamic>)?,
            );
          }
          return const MongoDocumentEditorScreen(
            collectionName: 'documents',
          );
        },
      ),
      GoRoute(
        name: AppRoutes.sqlLogs.name,
        path: AppRoutes.sqlLogs.path,
        builder: (context, state) => const SqlLogsScreen(),
      ),
      GoRoute(
        name: AppRoutes.docDetails.name,
        path: AppRoutes.docDetails.path,
        builder: (context, state) {
          final doc = state.extra as SqlCommands;
          return DocDetailsScreen(doc: doc);
        },
      ),
      GoRoute(
        name: AppRoutes.onboarding.name,
        path: AppRoutes.onboarding.path,
        builder: (context, state) => const OnboardingScreen(),
      ),
    ];
  }
}
