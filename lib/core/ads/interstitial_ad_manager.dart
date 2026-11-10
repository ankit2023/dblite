import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ad_manager.dart';

/// Manages full-screen Interstitial Ads with configurable intervals and preloading.
///
/// Implements 3 specific display rules:
/// 1. Database Open: Shows on first open, skips 5 times, shows again, and resets counter.
/// 2. SQLite Database Created: Shows ad every time a database is created.
/// 3. SQL Docs Details: Shows on first view, skips 10 times, shows again, and resets counter.
class InterstitialAdManager {
  InterstitialAdManager._();
  static final InterstitialAdManager instance = InterstitialAdManager._();

  // Storage keys for counter persistence
  static const String _keyDbOpenSkips = 'interstitial_db_open_skips';
  static const String _keyDbHasShownInitial = 'interstitial_db_has_shown_initial';
  static const String _keyDocDetailsSkips = 'interstitial_doc_details_skips';
  static const String _keyDocDetailsHasShownInitial =
      'interstitial_doc_details_has_shown_initial';

  // Configured skip intervals
  static const int dbOpenSkipInterval = 5;
  static const int docDetailsSkipInterval = 10;

  SharedPreferences? _prefs;

  // Rule 1: Database open tracking
  int _dbOpenSkips = 0;
  bool _hasShownInitialDbOpenAd = false;

  // Rule 3: Doc details tracking
  int _docDetailsSkips = 0;
  bool _hasShownInitialDocDetailsAd = false;

  // AdMob Interstitial State
  InterstitialAd? _interstitialAd;
  bool _isLoading = false;
  bool _isShowing = false;
  Completer<bool>? _loadCompleter;
  int _retryAttempts = 0;
  Timer? _retryTimer;
  DateTime? _lastAdShownTime;

  /// Safety cooldown to avoid back-to-back ads within seconds
  static const Duration _minAdInterval = Duration(seconds: 8);

  // Getters for inspection/debugging
  int get dbOpenSkips => _dbOpenSkips;
  bool get hasShownInitialDbOpenAd => _hasShownInitialDbOpenAd;
  int get docDetailsSkips => _docDetailsSkips;
  bool get hasShownInitialDocDetailsAd => _hasShownInitialDocDetailsAd;
  bool get isAdReady => _interstitialAd != null;

  /// Initialize state from SharedPreferences and preload initial ad
  Future<void> init([SharedPreferences? prefs]) async {
    try {
      _prefs = prefs ?? await SharedPreferences.getInstance();
      _dbOpenSkips = _prefs?.getInt(_keyDbOpenSkips) ?? 0;
      _hasShownInitialDbOpenAd =
          _prefs?.getBool(_keyDbHasShownInitial) ?? false;
      _docDetailsSkips = _prefs?.getInt(_keyDocDetailsSkips) ?? 0;
      _hasShownInitialDocDetailsAd =
          _prefs?.getBool(_keyDocDetailsHasShownInitial) ?? false;

      debugPrint(
        '[InterstitialAdManager] Initialized. '
        'DB open skips: $_dbOpenSkips (hasShownInitial: $_hasShownInitialDbOpenAd), '
        'Doc details skips: $_docDetailsSkips (hasShownInitial: $_hasShownInitialDocDetailsAd)',
      );
    } catch (e) {
      debugPrint('[InterstitialAdManager] Error reading SharedPreferences: $e');
    }

    preload();
  }

  /// Preload an interstitial ad in background so it's ready instantly when needed
  void preload() {
    if (_interstitialAd != null || _isLoading) return;

    _isLoading = true;
    _loadCompleter = Completer<bool>();
    _retryTimer?.cancel();

    final adUnitId = AdManager.interstitialAdUnitId;
    debugPrint('[InterstitialAdManager] Preloading interstitial ad ($adUnitId)...');

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoading = false;
          _retryAttempts = 0;
          if (_loadCompleter?.isCompleted == false) {
            _loadCompleter?.complete(true);
          }
          debugPrint('[InterstitialAdManager] Interstitial ad preloaded successfully');
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isLoading = false;
          if (_loadCompleter?.isCompleted == false) {
            _loadCompleter?.complete(false);
          }
          debugPrint(
            '[InterstitialAdManager] Interstitial ad failed to load: '
            '${error.message} (code ${error.code})',
          );
          _scheduleRetry();
        },
      ),
    );
  }

  /// Retry preloading with exponential backoff on failure
  void _scheduleRetry() {
    if (_retryAttempts >= 4) {
      debugPrint('[InterstitialAdManager] Max retry attempts reached for interstitial ad');
      return;
    }
    _retryAttempts++;
    final delaySeconds = min(pow(2, _retryAttempts).toInt() * 2, 32);
    _retryTimer = Timer(Duration(seconds: delaySeconds), () {
      preload();
    });
    debugPrint('[InterstitialAdManager] Scheduling ad preload retry #$_retryAttempts in ${delaySeconds}s');
  }

  // ===========================================================================
  // Rule 1: Any database open (in 5 time interval)
  // Shows full screen ad on first open, skips 5 times, shows again and resets counter.
  // ===========================================================================
  Future<void> onDatabaseOpened() async {
    bool shouldShow = false;

    if (!_hasShownInitialDbOpenAd) {
      // Show on first database open
      _hasShownInitialDbOpenAd = true;
      _dbOpenSkips = 0;
      shouldShow = true;
    } else {
      _dbOpenSkips++;
      if (_dbOpenSkips > dbOpenSkipInterval) {
        // Skipped 5 times, show ad again and reset counter
        _dbOpenSkips = 0;
        shouldShow = true;
      }
    }

    _saveDbOpenState();

    if (shouldShow) {
      debugPrint('[InterstitialAdManager] Rule 1 triggered: Database opened -> showing ad (counter reset)');
      await showAd(delay: const Duration(milliseconds: 350));
    } else {
      debugPrint('[InterstitialAdManager] Rule 1: Database opened -> skipping ad ($_dbOpenSkips/$dbOpenSkipInterval skips)');
    }
  }

  // ===========================================================================
  // Rule 2: SQLite database created
  // Shows full screen ad every time a SQLite database is created.
  // ===========================================================================
  Future<void> onSqliteDatabaseCreated() async {
    debugPrint('[InterstitialAdManager] Rule 2 triggered: SQLite database created -> showing ad every time');
    await showAd(delay: const Duration(milliseconds: 400));
  }

  // ===========================================================================
  // Rule 3: SQL docs details screen open (in 10 time interval)
  // Shows full screen ad on first view, skips 10 times, shows again and resets counter.
  // ===========================================================================
  Future<void> onDocDetailsOpened() async {
    bool shouldShow = false;

    if (!_hasShownInitialDocDetailsAd) {
      // Show on first doc details open
      _hasShownInitialDocDetailsAd = true;
      _docDetailsSkips = 0;
      shouldShow = true;
    } else {
      _docDetailsSkips++;
      if (_docDetailsSkips > docDetailsSkipInterval) {
        // Skipped 10 times, show ad again and reset counter
        _docDetailsSkips = 0;
        shouldShow = true;
      }
    }

    _saveDocDetailsState();

    if (shouldShow) {
      debugPrint('[InterstitialAdManager] Rule 3 triggered: Doc details opened -> showing ad (counter reset)');
      await showAd(delay: const Duration(milliseconds: 300));
    } else {
      debugPrint('[InterstitialAdManager] Rule 3: Doc details opened -> skipping ad ($_docDetailsSkips/$docDetailsSkipInterval skips)');
    }
  }

  /// Displays the preloaded interstitial ad.
  /// If the ad is currently loading, waits up to 2 seconds.
  /// If an ad is not ready, does not block the user and re-requests preload.
  Future<bool> showAd({Duration? delay}) async {
    if (delay != null) {
      await Future.delayed(delay);
    }

    if (_isShowing) {
      debugPrint('[InterstitialAdManager] An ad is currently displaying, skipping');
      return false;
    }

    // Enforce cooldown
    final now = DateTime.now();
    if (_lastAdShownTime != null &&
        now.difference(_lastAdShownTime!) < _minAdInterval) {
      debugPrint('[InterstitialAdManager] Minimum interval cooldown active, skipping ad presentation');
      return false;
    }

    // If ad is currently in flight, wait briefly
    if (_interstitialAd == null && _isLoading) {
      debugPrint('[InterstitialAdManager] Ad is loading, waiting briefly...');
      try {
        await _loadCompleter?.future.timeout(const Duration(seconds: 2));
      } catch (_) {}
    }

    final ad = _interstitialAd;
    if (ad == null) {
      debugPrint('[InterstitialAdManager] Ad not ready to display at this moment');
      preload();
      return false;
    }

    final completer = Completer<bool>();
    _isShowing = true;
    _lastAdShownTime = DateTime.now();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        debugPrint('[InterstitialAdManager] Interstitial ad presented full screen');
      },
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('[InterstitialAdManager] Interstitial ad dismissed by user');
        ad.dispose();
        _interstitialAd = null;
        _isShowing = false;
        if (!completer.isCompleted) completer.complete(true);
        // Pre-warm the next interstitial ad immediately
        preload();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[InterstitialAdManager] Failed to show interstitial: ${error.message}');
        ad.dispose();
        _interstitialAd = null;
        _isShowing = false;
        if (!completer.isCompleted) completer.complete(false);
        // Preload next ad
        preload();
      },
    );

    _interstitialAd = null;
    await ad.show();
    return completer.future;
  }

  void _saveDbOpenState() {
    try {
      _prefs?.setInt(_keyDbOpenSkips, _dbOpenSkips);
      _prefs?.setBool(_keyDbHasShownInitial, _hasShownInitialDbOpenAd);
    } catch (_) {}
  }

  void _saveDocDetailsState() {
    try {
      _prefs?.setInt(_keyDocDetailsSkips, _docDetailsSkips);
      _prefs?.setBool(_keyDocDetailsHasShownInitial, _hasShownInitialDocDetailsAd);
    } catch (_) {}
  }

  /// Resets all counters (useful for unit testing or QA)
  void resetCounters() {
    _dbOpenSkips = 0;
    _hasShownInitialDbOpenAd = false;
    _docDetailsSkips = 0;
    _hasShownInitialDocDetailsAd = false;
    _saveDbOpenState();
    _saveDocDetailsState();
    debugPrint('[InterstitialAdManager] Counters reset');
  }

  /// Clean up resources
  void dispose() {
    _retryTimer?.cancel();
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}

