import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();

  /// Toggle or set custom debug mode. Defaults to [kDebugMode].
  static bool isDebug = kDebugMode;

  // Production Ad Unit IDs
  static const String _prodBannerAdUnitId = 'ca-app-pub-6431086869827222/5345191945';
  static const String _prodInterstitialAdUnitId = 'ca-app-pub-6431086869827222/7754014230';

  // Test Ad Unit IDs (Google Standard Test Unit IDs)
  static const String _testAndroidBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBannerId = 'ca-app-pub-3940256099942544/2934735716';

  static const String _testAndroidInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitialId = 'ca-app-pub-3940256099942544/4411468910';

  /// Returns the appropriate Banner Ad Unit ID based on platform and debug status.
  static String get bannerAdUnitId {
    if (isDebug) {
      if (kIsWeb) return _testAndroidBannerId;
      return Platform.isAndroid ? _testAndroidBannerId : _testIosBannerId;
    }
    return _prodBannerAdUnitId;
  }

  /// Returns the appropriate Interstitial Ad Unit ID based on platform and debug status.
  static String get interstitialAdUnitId {
    if (isDebug) {
      if (kIsWeb) return _testAndroidInterstitialId;
      return Platform.isAndroid ? _testAndroidInterstitialId : _testIosInterstitialId;
    }
    return _prodInterstitialAdUnitId;
  }

  /// Initializes the Google Mobile Ads SDK.
  static Future<InitializationStatus> initialize() async {
    return await MobileAds.instance.initialize();
  }

  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialAdLoading = false;
  static final List<VoidCallback> _onAdLoadedCallbacks = [];
  static bool _hasShownSessionInterstitialAd = false;

  /// Preloads an Interstitial Ad into memory.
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

  /// Shows the Interstitial Ad EXACTLY ONCE per app session when the app opens.
  static void showAppOpenInterstitialAdOncePerSession({VoidCallback? onAdDismissed}) {
    if (_hasShownSessionInterstitialAd) {
      onAdDismissed?.call();
      return;
    }
    _hasShownSessionInterstitialAd = true;
    showInterstitialAd(onAdDismissed: onAdDismissed);
  }

  /// Shows the Interstitial Ad.
  static void showInterstitialAd({VoidCallback? onAdDismissed}) {
    if (_interstitialAd != null) {
      _showLoadedInterstitialAd(onAdDismissed: onAdDismissed);
    } else {
      loadInterstitialAd(onAdLoaded: () {
        _showLoadedInterstitialAd(onAdDismissed: onAdDismissed);
      });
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
        // Preload next interstitial ad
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
