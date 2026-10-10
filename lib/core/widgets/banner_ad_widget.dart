import 'package:dblite/core/services/banner_ad_manager.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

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
  BannerSlot? _slot;

  @override
  void initState() {
    super.initState();
    _acquireSlot();
  }

  void _acquireSlot() {
    _slot = BannerAdManager.instance.acquireSlot();
    if (_slot != null) {
      BannerAdManager.instance.addListener(_slot!.id, _onSlotUpdated);
    }
  }

  void _onSlotUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    if (_slot != null) {
      BannerAdManager.instance.removeListener(_slot!.id, _onSlotUpdated);
      BannerAdManager.instance.releaseSlot(_slot!.id);
      _slot = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = widget.hideOnKeyboardOpen &&
        MediaQuery.of(context).viewInsets.bottom > 0;

    if (isKeyboardOpen || _slot == null || !_slot!.isLoaded || _slot!.ad == null) {
      return const SizedBox.shrink();
    }

    final ad = _slot!.ad!;
    return SafeArea(
      top: false,
      child: Container(
        alignment: Alignment.center,
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
              width: 0.5,
            ),
          ),
        ),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
