import 'dart:async';
import 'package:dblite/core/services/banner_ad_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdService {
  AdService._();

  static bool isDebug = kDebugMode;

  // Production Ad Unit IDs
  static const String _prodAppOpenAdUnitId =
      'ca-app-pub-6431086869827222/1163182001';
  static const String _prodBannerAdUnitId =
      'ca-app-pub-6431086869827222/5345191945';
  static const String _prodInterstitialAdUnitId =
      'ca-app-pub-6431086869827222/7754014230';

  // Google Official Test Ad Unit IDs (Android)
  static const String _testAppOpenAdUnitId =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';

  static String get appOpenAdUnitId =>
      isDebug ? _testAppOpenAdUnitId : _prodAppOpenAdUnitId;

  static String get bannerAdUnitId =>
      isDebug ? _testBannerAdUnitId : _prodBannerAdUnitId;

  static String get interstitialAdUnitId =>
      isDebug ? _testInterstitialAdUnitId : _prodInterstitialAdUnitId;

  static const String _editorCountPrefKey = 'ad_editor_open_count';
  static const String _docDetailsCountPrefKey = 'ad_doc_details_open_count';

  static const int editorAdThreshold = 10;
  static const int docDetailsAdThreshold = 20;

  static int _editorOpenCount = 0;
  static int _docDetailsOpenCount = 0;

  static bool _isFullScreenAdShowing = false;
  static bool get isFullScreenAdShowing => _isFullScreenAdShowing;

  static DateTime? _pausedTime;
  static AppLifecycleListener? _lifecycleListener;

  // --- INITIALIZATION ---
  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
    _setupLifecycleListener();
    await _initCounters();
    BannerAdManager.instance.preload();
    loadAppOpenAd();
    loadInterstitialAd();
  }

  static Future<void> _initCounters() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _editorOpenCount = prefs.getInt(_editorCountPrefKey) ?? 0;
      _docDetailsOpenCount = prefs.getInt(_docDetailsCountPrefKey) ?? 0;
    } catch (_) {}
  }

  static void _setupLifecycleListener() {
    _lifecycleListener?.dispose();
    _lifecycleListener = AppLifecycleListener(
      onPause: () {
        _pausedTime = DateTime.now();
      },
      onResume: () {
        if (_pausedTime != null) {
          final elapsed = DateTime.now().difference(_pausedTime!);
          _pausedTime = null;
          if (elapsed >= const Duration(minutes: 30)) {
            showAppOpenAd();
          }
        }
      },
    );
  }

  // ==========================================
  // --- APP OPEN AD ---
  // ==========================================
  static AppOpenAd? _appOpenAd;
  static bool _isAppOpenAdLoading = false;
  static DateTime? _appOpenLoadTime;
  static bool _hasShownColdStartAd = false;

  static void loadAppOpenAd({VoidCallback? onLoaded}) {
    if (_isAppOpenAdLoading) return;
    if (_appOpenAd != null && _isAppOpenAdValid()) {
      onLoaded?.call();
      return;
    }

    _isAppOpenAdLoading = true;
    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _appOpenLoadTime = DateTime.now();
          _isAppOpenAdLoading = false;
          onLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          _appOpenAd = null;
          _isAppOpenAdLoading = false;
          debugPrint('AppOpenAd failed to load: $error');
        },
      ),
    );
  }

  static bool _isAppOpenAdValid() {
    if (_appOpenAd == null || _appOpenLoadTime == null) return false;
    return DateTime.now().difference(_appOpenLoadTime!) <
        const Duration(hours: 4);
  }

  static void showAppOpenAd({VoidCallback? onAdDismissed}) {
    if (_isFullScreenAdShowing) {
      onAdDismissed?.call();
      return;
    }

    if (_appOpenAd != null && _isAppOpenAdValid()) {
      _isFullScreenAdShowing = true;
      _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _appOpenAd = null;
          _isFullScreenAdShowing = false;
          onAdDismissed?.call();
          loadAppOpenAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('AppOpenAd failed to show: $error');
          ad.dispose();
          _appOpenAd = null;
          _isFullScreenAdShowing = false;
          onAdDismissed?.call();
          loadAppOpenAd();
        },
      );
      _appOpenAd!.show();
    } else {
      loadAppOpenAd(
        onLoaded: () {
          if (!_isFullScreenAdShowing) {
            showAppOpenAd(onAdDismissed: onAdDismissed);
          }
        },
      );
    }
  }

  static void showAppOpenAdOnColdStart() {
    if (_hasShownColdStartAd) return;
    _hasShownColdStartAd = true;
    showAppOpenAd();
  }

  // Alias for backward compatibility
  static void showAppOpenInterstitialAdOncePerSession({
    VoidCallback? onAdDismissed,
  }) {
    showAppOpenAdOnColdStart();
  }

  // ==========================================
  // --- INTERSTITIAL AD ---
  // ==========================================
  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialAdLoading = false;

  static void loadInterstitialAd({VoidCallback? onLoaded}) {
    if (_isInterstitialAdLoading || _interstitialAd != null) return;
    _isInterstitialAdLoading = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdLoading = false;
          onLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialAdLoading = false;
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  static void showInterstitialAd({VoidCallback? onAdDismissed}) {
    if (_isFullScreenAdShowing) {
      onAdDismissed?.call();
      return;
    }

    if (_interstitialAd != null) {
      _isFullScreenAdShowing = true;
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          _isFullScreenAdShowing = false;
          onAdDismissed?.call();
          loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('InterstitialAd failed to show: $error');
          ad.dispose();
          _interstitialAd = null;
          _isFullScreenAdShowing = false;
          onAdDismissed?.call();
          loadInterstitialAd();
        },
      );
      _interstitialAd!.show();
    } else {
      loadInterstitialAd(
        onLoaded: () {
          if (!_isFullScreenAdShowing) {
            showInterstitialAd(onAdDismissed: onAdDismissed);
          }
        },
      );
    }
  }

  // ==========================================
  // --- FREQUENCY COUNTERS & TRIGGERS ---
  // ==========================================
  static Future<void> trackEditorOpen() async {
    _editorOpenCount++;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_editorOpenCount > editorAdThreshold) {
        _editorOpenCount = 0;
        await prefs.setInt(_editorCountPrefKey, 0);
        showInterstitialAd();
      } else {
        await prefs.setInt(_editorCountPrefKey, _editorOpenCount);
      }
    } catch (_) {
      if (_editorOpenCount > editorAdThreshold) {
        _editorOpenCount = 0;
        showInterstitialAd();
      }
    }
  }

  static Future<void> trackDocDetailsOpen() async {
    _docDetailsOpenCount++;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_docDetailsOpenCount > docDetailsAdThreshold) {
        _docDetailsOpenCount = 0;
        await prefs.setInt(_docDetailsCountPrefKey, 0);
        showInterstitialAd();
      } else {
        await prefs.setInt(_docDetailsCountPrefKey, _docDetailsOpenCount);
      }
    } catch (_) {
      if (_docDetailsOpenCount > docDetailsAdThreshold) {
        _docDetailsOpenCount = 0;
        showInterstitialAd();
      }
    }
  }

  static void dispose() {
    _lifecycleListener?.dispose();
    _appOpenAd?.dispose();
    _appOpenAd = null;
    _interstitialAd?.dispose();
    _interstitialAd = null;
    BannerAdManager.instance.disposeAll();
  }
}
