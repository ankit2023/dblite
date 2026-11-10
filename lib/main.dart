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
import 'package:dblite/core/ads/ad_manager.dart';
import 'package:dblite/core/ads/interstitial_ad_manager.dart';

import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError caught: ${details.exception}\n${details.stack}');
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    final errStr = error.toString().toLowerCase();
    final isSocketNoise =
        errStr.contains('socketexception') ||
        errStr.contains('connection reset') ||
        errStr.contains('broken pipe') ||
        errStr.contains('errno = 104');
    if (isSocketNoise) {
      return true;
    }
    debugPrint('Uncaught PlatformDispatcher async error: $error\n$stack');
    return true;
  };

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final pref = await SharedPreferences.getInstance();

  // Initialize Google Mobile Ads SDK & preload interstitial ads
  try {
    await AdManager.initialize();
    await InterstitialAdManager.instance.init(pref);
  } catch (e) {
    debugPrint('AdManager initialization error: $e');
  }

  runApp(
    ProviderScope(
      overrides: [sharedPreferenceProvider.overrideWithValue(pref)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final appThemeState = ref.watch(appThemeProvider);

    return ToastificationWrapper(
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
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
            builder: (context, routerChild) {
              return DefaultTextStyle(
                style: GoogleFonts.outfit(),
                child: routerChild ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}
