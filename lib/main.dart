import 'package:dblite/config/routes/router_provider.dart';
import 'package:dblite/config/theme/app_theme.dart';
import 'package:dblite/config/theme/app_theme_provider.dart';
import 'package:dblite/core/utils/shared_preference_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toastification/toastification.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  final pref = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferenceProvider.overrideWithValue(pref)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appThemeState = ref.watch(appThemeProvider);

    return ToastificationWrapper(
      child: ScreenUtilInit(
        designSize: Size(375, 812),
        minTextAdapt: true,
        builder: (context, child) {
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            title: "DB Lite",
            theme: AppTheme.getTheme(
              primaryColor: appThemeState.primaryColor,
              brightness: Brightness.light,
            ),
            darkTheme: AppTheme.getTheme(
              primaryColor: appThemeState.primaryColor,
              brightness: Brightness.dark,
            ),
            themeMode: appThemeState.themeMode,
            routerConfig: router.router,
          );
        },
      ),
    );
  }
}
