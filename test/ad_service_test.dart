import 'package:dblite/core/services/ad_service.dart';
import 'package:dblite/core/services/banner_ad_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Ad Configuration Tests', () {
    test('Returns test ad unit IDs when isDebug is true', () {
      AdService.isDebug = true;

      expect(
        AdService.appOpenAdUnitId,
        'ca-app-pub-3940256099942544/9257395921',
      );
      expect(
        AdService.bannerAdUnitId,
        'ca-app-pub-3940256099942544/6300978111',
      );
      expect(
        AdService.interstitialAdUnitId,
        'ca-app-pub-3940256099942544/1033173712',
      );
      expect(
        BannerAdManager.bannerAdUnitId,
        'ca-app-pub-3940256099942544/6300978111',
      );
    });

    test('Returns production ad unit IDs when isDebug is false', () {
      AdService.isDebug = false;

      expect(
        AdService.appOpenAdUnitId,
        'ca-app-pub-6431086869827222/1163182001',
      );
      expect(
        AdService.bannerAdUnitId,
        'ca-app-pub-6431086869827222/5345191945',
      );
      expect(
        AdService.interstitialAdUnitId,
        'ca-app-pub-6431086869827222/7754014230',
      );
      expect(
        BannerAdManager.bannerAdUnitId,
        'ca-app-pub-6431086869827222/5345191945',
      );
    });

    test('Threshold constants match specification', () {
      expect(AdService.editorAdThreshold, 10);
      expect(AdService.docDetailsAdThreshold, 20);
    });
  });

  group('Frequency Counter Logic Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('Editor open counter increments and persists in SharedPreferences', () async {
      final prefs = await SharedPreferences.getInstance();
      for (int i = 0; i < 5; i++) {
        await AdService.trackEditorOpen();
      }
      expect(prefs.getInt('ad_editor_open_count'), 5);
    });

    test('Doc details open counter increments and persists in SharedPreferences', () async {
      final prefs = await SharedPreferences.getInstance();
      for (int i = 0; i < 7; i++) {
        await AdService.trackDocDetailsOpen();
      }
      expect(prefs.getInt('ad_doc_details_open_count'), 7);
    });
  });

  group('BannerAdManager Slot Management Tests', () {
    test('Slot acquisition and release works without leaking', () {
      final manager = BannerAdManager.instance;
      final slot1 = manager.acquireSlot();
      expect(slot1, isNotNull);
      expect(slot1!.isAssigned, isTrue);

      final slot2 = manager.acquireSlot();
      expect(slot2, isNotNull);
      expect(slot2!.isAssigned, isTrue);
      expect(slot2.id, isNot(slot1.id));

      manager.releaseSlot(slot1.id);
      expect(slot1.isAssigned, isFalse);

      final reacquired = manager.acquireSlot();
      expect(reacquired, isNotNull);
      expect(reacquired!.id, slot1.id);
    });
  });
}
