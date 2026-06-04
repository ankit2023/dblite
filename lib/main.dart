import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/database_explorer/explorer_screen.dart';
import 'features/database_explorer/table_detail_screen.dart';
import 'features/documentation/docs_detail_screen.dart';
import 'features/documentation/docs_list_screen.dart';
import 'features/sql_workspace/workspace_screen.dart';
import 'features/visual_crud/visual_crud_screen.dart';
import 'shared/providers/shared_prefs.dart';
import 'shared/utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Pre-initialize SharedPreferences for Riverpod dependency injection
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const DbLiteApp(),
    ),
  );
}

class DbLiteApp extends StatelessWidget {
  const DbLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 760), // standard mobile design target size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp(
          title: 'DB Lite',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system, // adapt dynamically to OS light/dark mode
          initialRoute: '/',
          routes: {
            '/': (context) => const DashboardScreen(),
            '/explorer': (context) => const ExplorerScreen(),
            '/explorer/table': (context) => const TableDetailScreen(),
            '/workspace': (context) => const WorkspaceScreen(),
            '/crud': (context) => const VisualCrudScreen(),
            '/docs': (context) => const DocsListScreen(),
            '/docs/detail': (context) => const DocsDetailScreen(),
          },
        );
      },
    );
  }
}
