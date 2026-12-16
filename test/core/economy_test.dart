import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/catalog.dart';
import 'package:potion_atelier/core/economy.dart';
import 'package:potion_atelier/core/save_data.dart';

import '../helpers.dart';

void main() {
  late SaveData save;
  late Economy eco;
  setUp(() {
    save = SaveData();
    eco = Economy(save);
  });

  test('starts with 200 Gold', () => expect(save.gold, 200));

  test('first clear pays 30, replay pays nothing', () {
    final l = easyLevel();
    final r1 = eco.completeAdventure(l);
    expect(r1.gold, 30);
    expect(r1.firstClear, isTrue);
    final r2 = eco.completeAdventure(l);
    expect(r2.gold, 0);
    expect(r2.claimId, isNull);
    expect(save.gold, 230);
  });

  test('hard level pays 50 and unlocks the next level', () {
    final r = eco.completeAdventure(easyLevel(id: 'adv_025', number: 25, hard: true));
    expect(r.gold, 50);
    expect(save.currentLevel, 26);
  });

  test('double Gold pays once, only for a real claim', () {
    final r = eco.completeAdventure(easyLevel());
    expect(eco.claimDouble(r.claimId!, r.gold), 30);
    expect(eco.claimDouble(r.claimId!, r.gold), 0);
    expect(eco.claimDouble('clear:never', 30), 0);
    expect(save.gold, 260);
  });

  test('gold never goes negative', () {
    expect(eco.spendGold(201), isFalse);
    expect(save.gold, 200);
    expect(eco.spendGold(-5), isFalse);
    expect(eco.spendGold(200), isTrue);
    expect(save.gold, 0);
    expect(eco.buyHint(), BuyResult.notEnoughGold);
    expect(save.gold, 0);
  });

  test('negative gold in a save is clamped on load', () {
    final s = SaveData.fromJson({'version': 2, 'gold': -50});
    expect(s.gold, 0);
  });

  group('daily', () {
    final d1 = DateTime.utc(2026, 12, 15, 10);
    test('pays 100 once per UTC day', () {
      expect(eco.completeDaily(d1).gold, 100);
      expect(eco.completeDaily(d1.add(const Duration(hours: 5))).gold, 0);
      expect(save.gold, 300);
      expect(save.dailiesCompleted, 1);
    });

    test('streak grows on consecutive days only', () {
      eco.completeDaily(d1);
      eco.completeDaily(d1.add(const Duration(days: 1)));
      eco.completeDaily(d1.add(const Duration(days: 2)));
      expect(save.streak, 3);
    });

    test('one missed day uses a freeze', () {
      eco.completeDaily(d1);
      expect(save.streakFreezes, 1);
      eco.completeDaily(d1.add(const Duration(days: 2)));
      expect(save.streak, 2);
      expect(save.streakFreezes, 0);
    });

    test('longer gap breaks the streak but it can be recovered with an ad', () {
      save.streakFreezes = 0;
      eco.completeDaily(d1);
      eco.completeDaily(d1.add(const Duration(days: 1)));
      final later = d1.add(const Duration(days: 5));
      eco.completeDaily(later);
      expect(save.streak, 1);
      expect(eco.canRecoverStreak(later), isTrue);
      expect(eco.recoverStreak(later), isTrue);
      expect(save.streak, 3);
      expect(eco.recoverStreak(later), isFalse);
      // Collection is never taken away.
      expect(save.unlockedPotions, contains('dawn_ritual'));
    });

    test('a 7-day streak banks a freeze', () {
      save.streakFreezes = 0;
      for (var i = 0; i < 7; i++) {
        eco.completeDaily(d1.add(Duration(days: i)));
      }
      expect(save.streak, 7);
      expect(save.streakFreezes, 1);
    });
  });

  test('potions unlock at fixed milestones, permanently', () {
    final r = eco.completeAdventure(easyLevel());
    expect(r.newPotions.map((p) => p.id), contains('rose_whisper'));
    for (var i = 2; i <= 5; i++) {
      eco.completeAdventure(easyLevel(id: 'adv_00$i', number: i));
    }
    expect(save.unlockedPotions, containsAll(['rose_whisper', 'forest_dew']));
    expect(eco.potionProgress(Catalog.potions.firstWhere((p) => p.id == 'ember_tea')), 5);
  });

  test('skins: buy once, limited skins only in their week, IAP skins not for Gold', () {
    save.gold = 10000;
    final now = DateTime.utc(2026, 12, 15);
    expect(eco.buySkin('crystal', now), BuyResult.ok);
    expect(eco.buySkin('crystal', now), BuyResult.alreadyOwned);
    expect(save.gold, 9400);
    final featured = Catalog.featuredLimitedSkin(now);
    final other = Catalog.limitedSkins.firstWhere((s) => s.id != featured.id);
    expect(eco.buySkin(other.id, now), BuyResult.unavailable);
    expect(eco.buySkin(featured.id, now), BuyResult.ok);
    expect(eco.buySkin('celestial_sun', now), BuyResult.unavailable);
    expect(eco.selectSkin('rose'), isFalse);
    expect(eco.selectSkin('crystal'), isTrue);
  });

  test('featured limited skin rotates weekly', () {
    final a = Catalog.featuredLimitedSkin(DateTime.utc(2026, 12, 14));
    final b = Catalog.featuredLimitedSkin(DateTime.utc(2026, 12, 21));
    expect(a.id, isNot(b.id));
    expect(Catalog.featuredLimitedSkin(DateTime.utc(2026, 12, 15)).id, a.id);
  });

  test('themes cost 3000', () {
    expect(eco.buyTheme('forest'), BuyResult.notEnoughGold);
    save.gold = 3000;
    expect(eco.buyTheme('forest'), BuyResult.ok);
    expect(save.gold, 0);
    expect(eco.selectTheme('forest'), isTrue);
  });
}
