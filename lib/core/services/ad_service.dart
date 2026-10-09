import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();

  static bool isDebug = kDebugMode;

  // Production Ad Unit IDs (Android)
  static const String _prodBannerAdUnitId =
      'ca-app-pub-6431086869827222/5345191945';
  static const String _prodInterstitialAdUnitId =
      'ca-app-pub-6431086869827222/7754014230';
  static const String _prodAppOpenAdUnitId =
      'ca-app-pub-6431086869827222/1163182001';
  static const String _prodNativeAdUnitId =
      'ca-app-pub-6431086869827222/9738484059';

  // Test Ad Unit IDs (Android)
  static const String _testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testAppOpenAdUnitId =
      'ca-app-pub-3940256099942544/9257395921';
  static const String _testNativeAdUnitId =
      'ca-app-pub-3940256099942544/2247696110';

  static String get bannerAdUnitId {
    return isDebug ? _testBannerAdUnitId : _prodBannerAdUnitId;
  }

  static String get interstitialAdUnitId {
    return isDebug ? _testInterstitialAdUnitId : _prodInterstitialAdUnitId;
  }

  static String get appOpenAdUnitId {
    return isDebug ? _testAppOpenAdUnitId : _prodAppOpenAdUnitId;
  }

  static String get nativeAdUnitId {
    return isDebug ? _testNativeAdUnitId : _prodNativeAdUnitId;
  }

  static Future<InitializationStatus> initialize() async {
    return await MobileAds.instance.initialize();
  }

  // ==========================================
  // --- APP OPEN AD ---
  // ==========================================
  static AppOpenAd? _appOpenAd;
  static bool _isAppOpenAdLoading = false;
  static bool _hasShownAppOpenAd = false;

  static void loadAppOpenAd({VoidCallback? onAdLoaded}) {
    if (_appOpenAd != null) {
      onAdLoaded?.call();
      return;
    }
    if (_isAppOpenAdLoading) return;
    _isAppOpenAdLoading = true;

    AppOpenAd.load(
      adUnitId: appOpenAdUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          _isAppOpenAdLoading = false;
          debugPrint('AppOpenAd loaded successfully.');
          onAdLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          _appOpenAd = null;
          _isAppOpenAdLoading = false;
          debugPrint('AppOpenAd failed to load: $error');
        },
      ),
    );
  }

  static void showAppOpenAdOncePerSession({VoidCallback? onAdDismissed}) {
    if (_hasShownAppOpenAd) {
      onAdDismissed?.call();
      return;
    }
    _hasShownAppOpenAd = true;

    if (_appOpenAd != null) {
      _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _appOpenAd = null;
          onAdDismissed?.call();
          loadAppOpenAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('AppOpenAd failed to show: $error');
          ad.dispose();
          _appOpenAd = null;
          onAdDismissed?.call();
          loadAppOpenAd();
        },
      );
      _appOpenAd!.show();
    } else {
      loadAppOpenAd(
        onAdLoaded: () {
          showAppOpenAdOncePerSession(onAdDismissed: onAdDismissed);
        },
      );
    }
  }

  // Alias for backward compatibility
  static void showAppOpenInterstitialAdOncePerSession({
    VoidCallback? onAdDismissed,
  }) {
    showAppOpenAdOncePerSession(onAdDismissed: onAdDismissed);
  }

  // ==========================================
  // --- INTERSTITIAL AD ---
  // ==========================================
  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialAdLoading = false;
  static final List<VoidCallback> _onAdLoadedCallbacks = [];

  static void loadInterstitialAd({VoidCallback? onAdLoaded}) {
    if (onAdLoaded != null) {
      _onAdLoadedCallbacks.add(onAdLoaded);
    }

    if (_interstitialAd != null) {
      _notifyAdLoaded();
      return;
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
          _notifyAdLoaded();
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialAdLoading = false;
          _onAdLoadedCallbacks.clear();
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  static void _notifyAdLoaded() {
    final callbacks = List<VoidCallback>.from(_onAdLoadedCallbacks);
    _onAdLoadedCallbacks.clear();
    for (final callback in callbacks) {
      callback();
    }
  }

  static void showInterstitialAd({VoidCallback? onAdDismissed}) {
    if (_interstitialAd != null) {
      _showLoadedInterstitialAd(onAdDismissed: onAdDismissed);
    } else {
      loadInterstitialAd(
        onAdLoaded: () {
          _showLoadedInterstitialAd(onAdDismissed: onAdDismissed);
        },
      );
    }
  }

  static void _showLoadedInterstitialAd({VoidCallback? onAdDismissed}) {
    if (_interstitialAd == null) {
      onAdDismissed?.call();
      return;
    }

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        onAdDismissed?.call();
        loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('InterstitialAd failed to show: $error');
        ad.dispose();
        _interstitialAd = null;
        onAdDismissed?.call();
        loadInterstitialAd();
      },
    );

    _interstitialAd!.show();
  }
}
