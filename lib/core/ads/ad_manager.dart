import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdManager {
  AdManager._();
  static final AdManager instance = AdManager._();

  /// Toggle for Debug / Test mode. Defaults to [kDebugMode].
  /// Can be overridden dynamically (e.g. for testing in release builds).
  static bool isDebug = kDebugMode;

  // ===========================================================================
  // Official Google AdMob Test Ad Units
  // ===========================================================================
  // Android Test Banner: https://developers.google.com/admob/android/test-ads
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  // Android Test Interstitial: https://developers.google.com/admob/android/test-ads
  static const String _testInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';

  // ===========================================================================
  // Production Ad Units
  // ===========================================================================
  static const String _prodOnboardingBannerId =
      'ca-app-pub-6431086869827222/5345191945';
  static const String _prodHomeBannerId =
      'ca-app-pub-6431086869827222/7720681023';
  static const String _prodInterstitialId =
      'ca-app-pub-6431086869827222/9477094757';

  // ===========================================================================
  // Dynamic Ad Unit Resolvers (Switches between Test & Production)
  // ===========================================================================
  static String get onboardingBannerAdUnitId =>
      isDebug ? _testBannerId : _prodOnboardingBannerId;

  static String get homeBannerAdUnitId =>
      isDebug ? _testBannerId : _prodHomeBannerId;

  static String get interstitialAdUnitId =>
      isDebug ? _testInterstitialId : _prodInterstitialId;

  static String get prodInterstitialAdUnitId => _prodInterstitialId;

  // ===========================================================================
  // Ad Sizes
  // Requirement: Intro/onboarding screen uses large banner (320x100).
  // Others use standard banner (320x50).
  // ===========================================================================
  static AdSize get onboardingAdSize => AdSize.largeBanner; // 320x100
  static AdSize get defaultAdSize => AdSize.banner; // 320x50

  // ===========================================================================
  // Initialization
  // ===========================================================================
  static Future<InitializationStatus> initialize() async {
    final status = await MobileAds.instance.initialize();
    return status;
  }
}
