import 'dart:async';
import 'package:dblite/core/services/ad_service.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralized manager for Banner Ads.
///
/// Prevents rapid ad creation and disposal cycles when users navigate across screens,
/// which triggers AdMob account restrictions and causes impression loss.
class GlobalBannerAdManager {
  GlobalBannerAdManager._();
  static final GlobalBannerAdManager instance = GlobalBannerAdManager._();

  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  DateTime? _lastLoadTime;

  /// Listeners notified when ad state changes
  final ValueNotifier<bool> isAdReadyNotifier = ValueNotifier<bool>(false);

  BannerAd? get currentAd => _bannerAd;
  bool get isLoaded => _isLoaded && _bannerAd != null;

  /// Cooldown between ad reloads to respect AdMob policies and protect impression metrics.
  static const Duration _minimumAdLifetime = Duration(seconds: 35);

  /// Requests or returns the active cached BannerAd.
  Future<BannerAd?> getOrLoadAd({VoidCallback? onLoaded}) async {
    if (_isLoaded && _bannerAd != null) {
      onLoaded?.call();
      return _bannerAd;
    }

    if (_isLoading) {
      return null;
    }

    // Rate-limiting check: Ensure at least 30-35s between re-requests
    if (_lastLoadTime != null &&
        DateTime.now().difference(_lastLoadTime!) < _minimumAdLifetime) {
      return _bannerAd;
    }

    _loadAd(onLoaded);
    return _bannerAd;
  }

  void _loadAd(VoidCallback? onLoaded) {
    if (_isLoading) return;
    _isLoading = true;

    // Dispose prior instance if any before requesting new
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    isAdReadyNotifier.value = false;

    _bannerAd = BannerAd(
      adUnitId: AdService.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isLoaded = true;
          _isLoading = false;
          _lastLoadTime = DateTime.now();
          isAdReadyNotifier.value = true;
          debugPrint('GlobalBannerAdManager: Banner Ad loaded successfully');
          onLoaded?.call();
        },
        onAdFailedToLoad: (ad, err) {
          _isLoaded = false;
          _isLoading = false;
          debugPrint('GlobalBannerAdManager: Banner Ad failed to load: $err');
          ad.dispose();
          _bannerAd = null;
          isAdReadyNotifier.value = false;
        },
        onAdOpened: (ad) => debugPrint('GlobalBannerAdManager: Banner Ad opened'),
        onAdClosed: (ad) => debugPrint('GlobalBannerAdManager: Banner Ad closed'),
        onAdImpression: (ad) =>
            debugPrint('GlobalBannerAdManager: Banner Ad impression recorded'),
      ),
    );

    _bannerAd!.load();
  }

  /// Refreshes the ad safely if enough impression time has passed.
  void refreshIfExpired() {
    if (_lastLoadTime == null ||
        DateTime.now().difference(_lastLoadTime!) >= _minimumAdLifetime) {
      _loadAd(null);
    }
  }

  /// Cleans up ad resource when app terminates.
  void dispose() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _isLoaded = false;
    isAdReadyNotifier.value = false;
  }
}
