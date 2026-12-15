import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/ad_pacing.dart';
import 'package:potion_atelier/core/economy.dart';
import 'package:potion_atelier/core/purchase_grants.dart';
import 'package:potion_atelier/core/save_data.dart';

void main() {
  group('interstitial pacing', () {
    final t0 = DateTime(2026, 12, 15, 12);

    test('never before 11 wins', () {
      final p = AdPacing();
      for (var w = 1; w <= 10; w++) {
        expect(p.shouldShowInterstitial(
            totalWins: w, winsSinceInterstitial: w, adsRemoved: false, now: t0), isFalse);
      }
      expect(p.shouldShowInterstitial(
          totalWins: 11, winsSinceInterstitial: 11, adsRemoved: false, now: t0), isTrue);
    });

    test('then every 3-5 wins and at least 120 s apart', () {
      final p = AdPacing()..recordInterstitial(t0);
      final later = t0.add(const Duration(minutes: 10));
      expect(p.shouldShowInterstitial(
          totalWins: 13, winsSinceInterstitial: 2, adsRemoved: false, now: later), isFalse);
      final need = p.winsBetweenFor(1);
      expect(need, inInclusiveRange(3, 5));
      expect(p.shouldShowInterstitial(
          totalWins: 20, winsSinceInterstitial: need, adsRemoved: false, now: later), isTrue);
      expect(p.shouldShowInterstitial(
          totalWins: 20, winsSinceInterstitial: 9,
          adsRemoved: false, now: t0.add(const Duration(seconds: 100))), isFalse);
    });

    test('not right after a rewarded ad', () {
      final p = AdPacing()..recordRewarded(t0);
      expect(p.shouldShowInterstitial(
          totalWins: 30, winsSinceInterstitial: 30, adsRemoved: false,
          now: t0.add(const Duration(seconds: 30))), isFalse);
    });

    test('never with Remove Ads', () {
      expect(AdPacing().shouldShowInterstitial(
          totalWins: 50, winsSinceInterstitial: 50, adsRemoved: true, now: t0), isFalse);
    });
  });

  group('purchase grants', () {
    late SaveData save;
    late PurchaseGrants grants;
    setUp(() {
      save = SaveData();
      grants = PurchaseGrants(save, Economy(save));
    });

    test('same purchase id grants once', () {
      expect(grants.grant(sku: 'gold_1500', purchaseId: 'GPA.1', isRestore: false),
          GrantOutcome.granted);
      expect(grants.grant(sku: 'gold_1500', purchaseId: 'GPA.1', isRestore: false),
          GrantOutcome.duplicate);
      expect(save.gold, 1700);
      expect(grants.grant(sku: 'gold_1500', purchaseId: 'GPA.2', isRestore: false),
          GrantOutcome.granted);
      expect(save.gold, 3200);
    });

    test('starter pack grants items once; restore brings no Gold', () {
      grants.grant(sku: 'starter_pack', purchaseId: 'GPA.9', isRestore: false);
      expect(save.gold, 700);
      expect(save.inventory['hint'], 3);
      expect(save.inventory['extraBottle'], 3);
      grants.grant(sku: 'starter_pack', purchaseId: 'GPA.10', isRestore: false);
      expect(save.gold, 700, reason: 'non-consumable already owned');
      expect(grants.grant(sku: 'starter_pack', purchaseId: 'GPA.9', isRestore: true),
          GrantOutcome.duplicate);
      expect(save.gold, 700);
    });

    test('restore on a fresh install returns entitlements only', () {
      expect(grants.grant(sku: 'remove_ads', purchaseId: 'GPA.3', isRestore: true),
          GrantOutcome.restoredEntitlement);
      expect(save.adsRemoved, isTrue);
      grants.grant(sku: 'no_ads_bundle', purchaseId: 'GPA.4', isRestore: true);
      expect(save.gold, 200, reason: 'bundle Gold is not paid again on restore');
      grants.grant(sku: 'celestial_set', purchaseId: 'GPA.5', isRestore: true);
      expect(save.ownedSkins, contains('celestial_nebula'));
    });

    test('consumables are never restored', () {
      expect(grants.grant(sku: 'gold_1500', purchaseId: 'GPA.6', isRestore: true),
          GrantOutcome.duplicate);
      expect(save.gold, 200);
    });

    test('unknown sku is ignored', () {
      expect(grants.grant(sku: 'nope', purchaseId: 'x', isRestore: false),
          GrantOutcome.unknownSku);
    });
  });
}
