import 'package:dblite/core/services/ad_service.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class BannerSlot {
  final int id;
  BannerAd? ad;
  bool isLoaded = false;
  bool isLoading = false;
  bool isAssigned = false;
  DateTime? loadedAt;
  DateTime? lastRequestAt;
  DateTime? lastFailedAt;

  BannerSlot({required this.id});
}

class BannerAdManager {
  BannerAdManager._();
  static final BannerAdManager instance = BannerAdManager._();

  static String get bannerAdUnitId => AdService.bannerAdUnitId;

  static const Duration _minimumRequestInterval = Duration(seconds: 30);
  static const Duration _errorBackoffDuration = Duration(seconds: 30);
  static const Duration _maxAdLifetime = Duration(minutes: 45);

  final List<BannerSlot> _slots = [
    BannerSlot(id: 0),
    BannerSlot(id: 1),
    BannerSlot(id: 2),
  ];

  final Map<int, List<VoidCallback>> _listeners = {
    0: [],
    1: [],
    2: [],
  };

  void addListener(int slotId, VoidCallback listener) {
    _listeners[slotId]?.add(listener);
  }

  void removeListener(int slotId, VoidCallback listener) {
    _listeners[slotId]?.remove(listener);
  }

  void _notifySlot(int slotId) {
    final listeners = List<VoidCallback>.from(_listeners[slotId] ?? []);
    for (final listener in listeners) {
      listener();
    }
  }

  BannerSlot? acquireSlot() {
    for (final slot in _slots) {
      if (!slot.isAssigned && slot.isLoaded && slot.ad != null) {
        slot.isAssigned = true;
        return slot;
      }
    }

    for (final slot in _slots) {
      if (!slot.isAssigned && slot.isLoading) {
        slot.isAssigned = true;
        return slot;
      }
    }

    for (final slot in _slots) {
      if (!slot.isAssigned) {
        slot.isAssigned = true;
        final now = DateTime.now();
        final isErrorCoolingDown = slot.lastFailedAt != null &&
            now.difference(slot.lastFailedAt!) < _errorBackoffDuration;
        final isRequestCoolingDown = slot.lastRequestAt != null &&
            now.difference(slot.lastRequestAt!) < _minimumRequestInterval;

        if (!isErrorCoolingDown && !isRequestCoolingDown) {
          _loadSlot(slot);
        }
        return slot;
      }
    }

    return null;
  }

  void _loadSlot(BannerSlot slot) {
    if (slot.isLoading) return;
    slot.isLoading = true;
    slot.lastRequestAt = DateTime.now();

    slot.ad?.dispose();
    slot.ad = null;
    slot.isLoaded = false;

    slot.ad = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          slot.isLoaded = true;
          slot.isLoading = false;
          slot.loadedAt = DateTime.now();
          slot.lastFailedAt = null;
          _notifySlot(slot.id);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('BannerAd slot ${slot.id} failed to load: $error');
          ad.dispose();
          slot.ad = null;
          slot.isLoaded = false;
          slot.isLoading = false;
          slot.lastFailedAt = DateTime.now();
          _notifySlot(slot.id);
        },
      ),
    );

    slot.ad!.load();
  }

  void releaseSlot(int slotId) {
    if (slotId < 0 || slotId >= _slots.length) return;
    final slot = _slots[slotId];
    slot.isAssigned = false;

    if (slot.loadedAt != null &&
        DateTime.now().difference(slot.loadedAt!) > _maxAdLifetime) {
      slot.ad?.dispose();
      slot.ad = null;
      slot.isLoaded = false;
      slot.loadedAt = null;
    }
  }

  void preload() {
    for (final slot in _slots) {
      if (!slot.isLoaded && !slot.isLoading && !slot.isAssigned) {
        _loadSlot(slot);
        break;
      }
    }
  }

  void disposeAll() {
    for (final slot in _slots) {
      slot.ad?.dispose();
      slot.ad = null;
      slot.isLoaded = false;
      slot.isLoading = false;
      slot.isAssigned = false;
    }
  }
}
