import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../ad_lifecycle_manager.dart';
import '../ad_manager.dart';

class CachedBannerAd extends StatefulWidget {
  final AdPlacement placement;
  final EdgeInsetsGeometry? padding;
  final bool showBorder;

  const CachedBannerAd({
    super.key,
    required this.placement,
    this.padding,
    this.showBorder = false,
  });

  @override
  State<CachedBannerAd> createState() => _CachedBannerAdState();
}

class _CachedBannerAdState extends State<CachedBannerAd> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AdLifecycleManager.instance.attach(widget.placement);
      }
    });
  }

  @override
  void dispose() {
    AdLifecycleManager.instance.detach(widget.placement);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = AdManager.defaultAdSize;

    return ValueListenableBuilder<BannerAd?>(
      valueListenable: AdLifecycleManager.instance.getNotifier(
        widget.placement,
      ),
      builder: (context, bannerAd, _) {
        if (bannerAd == null) {
          return const SizedBox.shrink();
        }

        return SizedBox(
          width: size.width.toDouble(),
          height: size.height.toDouble(),
          child: AdWidget(key: ObjectKey(bannerAd), ad: bannerAd),
        );
      },
    );
  }
}
