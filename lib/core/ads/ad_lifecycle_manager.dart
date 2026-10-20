import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_manager.dart';

enum AdPlacement { docDetails, editor }

/// Manages banner ad lifecycles independent of transient screen lifecycles.
/// This prevents rapid dispose-reload cycles, mitigates AdMob Error Code 3
/// (NO_FILL / Rate Limiting), and ensures maximum impression retention.
class AdLifecycleManager {
  AdLifecycleManager._();
  static final AdLifecycleManager instance = AdLifecycleManager._();

  // Cached ready-to-display preloaded banner ads
  final Map<AdPlacement, BannerAd?> _preloadedAds = {};

  // Currently active ads attached to visible screens
  final Map<AdPlacement, BannerAd?> _activeAds = {};

  // Notifiers for screens to react to ad availability
  final Map<AdPlacement, ValueNotifier<BannerAd?>> _adNotifiers = {};

  // Retry tracking and timers for exponential backoff on Error Code 3
  final Map<AdPlacement, int> _retryCounts = {};
  final Map<AdPlacement, Timer?> _retryTimers = {};
  final Map<AdPlacement, bool> _isLoading = {};
  final Map<AdPlacement, DateTime> _lastRequestTimes = {};

  /// Minimum duration between requests to prevent AdMob server rate-limiting
  static const Duration _minRequestInterval = Duration(seconds: 10);

  ValueNotifier<BannerAd?> getNotifier(AdPlacement placement) {
    return _adNotifiers.putIfAbsent(
      placement,
      () => ValueNotifier<BannerAd?>(_activeAds[placement] ?? _preloadedAds[placement]),
    );
  }

  /// Initialize and preload ads for frequent screens
  void preloadAll() {
    preload(AdPlacement.docDetails);
    preload(AdPlacement.editor);
  }

  /// Request preloading an ad for a specific placement
  void preload(AdPlacement placement) {
    if (_preloadedAds[placement] != null || (_isLoading[placement] ?? false)) {
      return;
    }

    final now = DateTime.now();
    final lastTime = _lastRequestTimes[placement];
    if (lastTime != null && now.difference(lastTime) < _minRequestInterval) {
      // Throttle rapid requests
      final waitTime = _minRequestInterval - now.difference(lastTime);
      _retryTimers[placement]?.cancel();
      _retryTimers[placement] = Timer(waitTime, () => preload(placement));
      return;
    }

    _isLoading[placement] = true;
    _lastRequestTimes[placement] = now;
    _retryTimers[placement]?.cancel();

    final adUnitId = placement == AdPlacement.docDetails
        ? AdManager.docDetailsBannerAdUnitId
        : AdManager.editorBannerAdUnitId;

    BannerAd? ad;
    ad = BannerAd(
      adUnitId: adUnitId,
      size: AdManager.defaultAdSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (loadedAd) {
          _isLoading[placement] = false;
          _retryCounts[placement] = 0;
          _preloadedAds[placement] = loadedAd as BannerAd;
          debugPrint('[AdLifecycleManager] Preloaded ad ready for $placement');

          // If a screen is currently waiting for an ad, provide it immediately
          if (_activeAds[placement] == null && _adNotifiers[placement]?.value == null) {
            final readyAd = _claimAd(placement);
            _adNotifiers[placement]?.value = readyAd;
          }
        },
        onAdFailedToLoad: (failedAd, error) {
          _isLoading[placement] = false;
          failedAd.dispose();
          _preloadedAds[placement] = null;
          debugPrint(
            '[AdLifecycleManager] Failed to load $placement: '
            '${error.message} (Code ${error.code})',
          );

          // Handle Error Code 3 (NO_FILL) and other failures with exponential backoff
          _scheduleRetry(placement, error.code);
        },
      ),
    );

    ad.load();
  }

  /// Called when a screen mounts. Returns the current ad or triggers preloading.
  BannerAd? attach(AdPlacement placement) {
    if (_activeAds[placement] != null) {
      return _activeAds[placement];
    }

    final ad = _claimAd(placement);
    if (ad != null) {
      _activeAds[placement] = ad;
      getNotifier(placement).value = ad;
      return ad;
    }

    // No ad ready yet, ensure loading is in progress
    preload(placement);
    return null;
  }

  /// Claims a preloaded ad and immediately triggers preloading for the NEXT one.
  BannerAd? _claimAd(AdPlacement placement) {
    final ad = _preloadedAds.remove(placement);
    if (ad != null) {
      _activeAds[placement] = ad;
      // Pre-warm the next one in the background for subsequent visits
      Future.delayed(const Duration(seconds: 12), () {
        preload(placement);
      });
      return ad;
    }
    return null;
  }

  /// Called when a screen unmounts. Handles cleanup safely without losing impressions.
  void detach(AdPlacement placement) {
    final active = _activeAds.remove(placement);
    if (active != null) {
      active.dispose();
      getNotifier(placement).value = null;
    }
    // Ensure next ad is preloading for next visit
    preload(placement);
  }

  /// Exponential backoff retry engine for Code 3 (NO_FILL)
  void _scheduleRetry(AdPlacement placement, int errorCode) {
    final count = _retryCounts[placement] ?? 0;
    if (count >= 5) {
      debugPrint('[AdLifecycleManager] Max retries reached for $placement.');
      return;
    }

    _retryCounts[placement] = count + 1;
    // Exponential delay: 2s, 4s, 8s, 16s, max 32s with minor random jitter
    final baseDelay = min(pow(2, count) * 2, 32).toInt();
    final jitter = Random().nextInt(1000); // 0-1000ms jitter
    final delay = Duration(milliseconds: (baseDelay * 1000) + jitter);

    debugPrint(
      '[AdLifecycleManager] Scheduling retry #${count + 1} for $placement in '
      '${delay.inSeconds}s (Reason: Error Code $errorCode)',
    );

    _retryTimers[placement]?.cancel();
    _retryTimers[placement] = Timer(delay, () => preload(placement));
  }

  /// Dispose all background timers and ads on app termination
  void dispose() {
    for (final timer in _retryTimers.values) {
      timer?.cancel();
    }
    _retryTimers.clear();
    for (final ad in _preloadedAds.values) {
      ad?.dispose();
    }
    _preloadedAds.clear();
    for (final ad in _activeAds.values) {
      ad?.dispose();
    }
    _activeAds.clear();
  }
}
