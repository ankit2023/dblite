import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'shared/providers/shared_prefs.dart';

import 'theme/theme.dart';
import 'routes/app_router.dart';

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

class DbLiteApp extends ConsumerWidget {
  const DbLiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeProvider);

    return ScreenUtilInit(
      designSize: const Size(360, 760), // standard mobile design target size
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'DB Lite',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.getLightTheme(themeState.primaryColor),
          darkTheme: AppTheme.getDarkTheme(themeState.primaryColor),
          themeMode: themeState.themeMode,
          routerConfig: appRouter,
        );
      },
    );
  }
}
