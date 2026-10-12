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

  static const Duration appResumeCooldown = Duration(seconds: 15);
  static const Duration coldStartTimeLimit = Duration(seconds: 8);

  static int _editorOpenCount = 0;
  static int _docDetailsOpenCount = 0;

  static bool _isFullScreenAdShowing = false;
  static bool get isFullScreenAdShowing => _isFullScreenAdShowing;

  static DateTime? _pausedTime;
  static DateTime? _lastFullScreenAdDismissedTime;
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
        if (!_isFullScreenAdShowing) {
          _pausedTime = DateTime.now();
        }
      },
      onResume: () {
        if (_isFullScreenAdShowing) {
          _pausedTime = null;
          return;
        }
        if (_pausedTime != null) {
          final elapsed = DateTime.now().difference(_pausedTime!);
          _pausedTime = null;

          final now = DateTime.now();
          final dismissedRecently =
              _lastFullScreenAdDismissedTime != null &&
              now.difference(_lastFullScreenAdDismissedTime!) <
                  appResumeCooldown;

          if (elapsed >= appResumeCooldown && !dismissedRecently) {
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
  static DateTime? _coldStartRequestTime;
  static final List<VoidCallback> _appOpenLoadedCallbacks = [];
  static final List<VoidCallback> _appOpenFailedCallbacks = [];

  static void loadAppOpenAd({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    if (_appOpenAd != null) {
      if (_isAppOpenAdValid()) {
        onLoaded?.call();
        return;
      } else {
        _appOpenAd?.dispose();
        _appOpenAd = null;
        _appOpenLoadTime = null;
      }
    }

    if (onLoaded != null) {
      _appOpenLoadedCallbacks.add(onLoaded);
    }
    if (onFailed != null) {
      _appOpenFailedCallbacks.add(onFailed);
    }

    if (_isAppOpenAdLoading) return;

    _isAppOpenAdLoading = true;
    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _appOpenLoadTime = DateTime.now();
          _isAppOpenAdLoading = false;
          debugPrint('AppOpenAd loaded successfully.');

          final callbacks = List<VoidCallback>.from(_appOpenLoadedCallbacks);
          _appOpenLoadedCallbacks.clear();
          _appOpenFailedCallbacks.clear();
          for (final callback in callbacks) {
            callback();
          }
        },
        onAdFailedToLoad: (error) {
          _appOpenAd = null;
          _appOpenLoadTime = null;
          _isAppOpenAdLoading = false;
          debugPrint('AppOpenAd failed to load: $error');

          final callbacks = List<VoidCallback>.from(_appOpenFailedCallbacks);
          _appOpenLoadedCallbacks.clear();
          _appOpenFailedCallbacks.clear();
          for (final callback in callbacks) {
            callback();
          }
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
        onAdShowedFullScreenContent: (ad) {
          debugPrint('AppOpenAd presented full screen content.');
        },
        onAdDismissedFullScreenContent: (ad) {
          debugPrint('AppOpenAd dismissed.');
          ad.dispose();
          _appOpenAd = null;
          _appOpenLoadTime = null;
          _isFullScreenAdShowing = false;
          _lastFullScreenAdDismissedTime = DateTime.now();
          onAdDismissed?.call();
          loadAppOpenAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('AppOpenAd failed to show: $error');
          ad.dispose();
          _appOpenAd = null;
          _appOpenLoadTime = null;
          _isFullScreenAdShowing = false;
          _lastFullScreenAdDismissedTime = DateTime.now();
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
          } else {
            onAdDismissed?.call();
          }
        },
        onFailed: () {
          onAdDismissed?.call();
        },
      );
    }
  }

  static void showAppOpenAdOnColdStart({
    Duration timeout = coldStartTimeLimit,
  }) {
    if (_hasShownColdStartAd) return;
    _hasShownColdStartAd = true;
    _coldStartRequestTime = DateTime.now();

    if (_appOpenAd != null && _isAppOpenAdValid()) {
      showAppOpenAd();
    } else {
      loadAppOpenAd(
        onLoaded: () {
          if (_coldStartRequestTime != null &&
              DateTime.now().difference(_coldStartRequestTime!) <= timeout) {
            showAppOpenAd();
          } else {
            debugPrint(
              'AppOpenAd loaded after cold start window; held for resume.',
            );
          }
        },
      );
    }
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
  static final List<VoidCallback> _interstitialLoadedCallbacks = [];
  static final List<VoidCallback> _interstitialFailedCallbacks = [];

  static void loadInterstitialAd({
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
  }) {
    if (_interstitialAd != null) {
      onLoaded?.call();
      return;
    }

    if (onLoaded != null) {
      _interstitialLoadedCallbacks.add(onLoaded);
    }
    if (onFailed != null) {
      _interstitialFailedCallbacks.add(onFailed);
    }

    if (_isInterstitialAdLoading) return;
    _isInterstitialAdLoading = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdLoading = false;
          debugPrint('InterstitialAd loaded successfully.');

          final callbacks = List<VoidCallback>.from(
            _interstitialLoadedCallbacks,
          );
          _interstitialLoadedCallbacks.clear();
          _interstitialFailedCallbacks.clear();
          for (final callback in callbacks) {
            callback();
          }
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialAdLoading = false;
          debugPrint('InterstitialAd failed to load: $error');

          final callbacks = List<VoidCallback>.from(
            _interstitialFailedCallbacks,
          );
          _interstitialLoadedCallbacks.clear();
          _interstitialFailedCallbacks.clear();
          for (final callback in callbacks) {
            callback();
          }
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
        onAdShowedFullScreenContent: (ad) {
          debugPrint('InterstitialAd presented full screen content.');
        },
        onAdDismissedFullScreenContent: (ad) {
          debugPrint('InterstitialAd dismissed.');
          ad.dispose();
          _interstitialAd = null;
          _isFullScreenAdShowing = false;
          _lastFullScreenAdDismissedTime = DateTime.now();
          onAdDismissed?.call();
          loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('InterstitialAd failed to show: $error');
          ad.dispose();
          _interstitialAd = null;
          _isFullScreenAdShowing = false;
          _lastFullScreenAdDismissedTime = DateTime.now();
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
          } else {
            onAdDismissed?.call();
          }
        },
        onFailed: () {
          onAdDismissed?.call();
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
    _lifecycleListener = null;
    _appOpenAd?.dispose();
    _appOpenAd = null;
    _appOpenLoadTime = null;
    _appOpenLoadedCallbacks.clear();
    _appOpenFailedCallbacks.clear();
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _interstitialLoadedCallbacks.clear();
    _interstitialFailedCallbacks.clear();
    BannerAdManager.instance.disposeAll();
  }

  @visibleForTesting
  static void resetForTesting() {
    _hasShownColdStartAd = false;
    _coldStartRequestTime = null;
    _appOpenAd = null;
    _appOpenLoadTime = null;
    _isAppOpenAdLoading = false;
    _appOpenLoadedCallbacks.clear();
    _appOpenFailedCallbacks.clear();
    _interstitialAd = null;
    _isInterstitialAdLoading = false;
    _interstitialLoadedCallbacks.clear();
    _interstitialFailedCallbacks.clear();
    _isFullScreenAdShowing = false;
    _pausedTime = null;
    _lastFullScreenAdDismissedTime = null;
  }
}
