import 'package:dblite/core/services/ad_service.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Production-ready Banner Ad Widget with smart lifecycle retention,
/// cooldown throttling, and keyboard awareness without destroying ad state.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    this.adSize = AdSize.banner,
    this.hideOnKeyboardOpen = true,
  });

  final AdSize adSize;
  final bool hideOnKeyboardOpen;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;
  static DateTime? _lastAdCreationTime;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    // Throttle ad re-creation if user is rapidly jumping between screens
    final now = DateTime.now();
    if (_lastAdCreationTime != null &&
        now.difference(_lastAdCreationTime!) < const Duration(seconds: 4)) {
      // Delay slightly to prevent AdMob flood
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted && !_isAdLoaded && _bannerAd == null) {
          _initializeBanner();
        }
      });
      return;
    }

    _initializeBanner();
  }

  void _initializeBanner() {
    _lastAdCreationTime = DateTime.now();

    _bannerAd = BannerAd(
      adUnitId: AdService.bannerAdUnitId,
      request: const AdRequest(),
      size: widget.adSize,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdLoaded = false;
              _bannerAd = null;
            });
          }
        },
        onAdImpression: (ad) {
          debugPrint('BannerAd recorded valid impression');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    // Only dispose if we actually hold the ad reference
    _bannerAd?.dispose();
    _bannerAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen =
        widget.hideOnKeyboardOpen &&
        MediaQuery.of(context).viewInsets.bottom > 0;

    // Use AnimatedCrossFade or AnimatedSize to gracefully hide banner when keyboard opens
    // without triggering layout jank or rebuilding native hierarchy
    if (!_isAdLoaded || _bannerAd == null || isKeyboardOpen) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
              width: 0.5,
            ),
          ),
        ),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
