import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/app/app_controller.dart';
import 'package:potion_atelier/core/game_session.dart';
import 'package:potion_atelier/core/solver.dart';
import 'package:potion_atelier/services/ads_service.dart';
import 'package:potion_atelier/services/analytics_service.dart';
import 'package:potion_atelier/services/billing_service.dart';
import 'package:potion_atelier/services/save_repository.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemorySaveRepository repo;
  late FakeAdsService ads;
  late FakeBillingService billing;
  late DebugAnalyticsService analytics;
  late AppController app;
  var now = DateTime.utc(2026, 12, 15, 12);

  Future<AppController> build() async {
    final c = AppController(
      saveRepository: repo,
      ads: ads,
      billing: billing,
      analytics: analytics,
      loadPack: () async => testPack(),
      clock: () => now,
    );
    await c.init();
    return c;
  }

  setUp(() async {
    now = DateTime.utc(2026, 12, 15, 12);
    repo = MemorySaveRepository();
    ads = FakeAdsService();
    billing = FakeBillingService();
    analytics = DebugAnalyticsService();
    app = await build();
  });

  void win(GameSession s) {
    for (final m in const Solver().solve(s.board).moves) {
      s.tap(m.from);
      s.tap(m.to);
      if (!s.isWon) s.inputLocked = false;
    }
  }

  test('tester code unlocks every level, a wrong code does nothing', () async {
    final c = await build();
    expect(c.isUnlocked(5), isFalse);
    expect(c.applyTesterCode('nope'), isFalse);
    expect(c.isUnlocked(5), isFalse);
    expect(c.applyTesterCode(' potion300 '), isTrue);
    expect(c.isUnlocked(c.adventureCount), isTrue);
    expect(c.nextAdventureNumber, 1);
  });

  test('win grants Gold once, saves, and clears the attempt', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    expect(repo.raw!['board'], isNotNull);
    win(s);
    final r = app.completeLevel(s, const Duration(seconds: 30));
    expect(r.gold, 30);
    await Future<void>.delayed(Duration.zero);
    expect(repo.raw!['gold'], 230);
    expect(repo.raw!['board'], isNull);
    expect(app.save.currentLevel, 2);
    expect(analytics.events.map((e) => e.$1), containsAll(['level_start', 'level_end']));
  });

  test('an attempt resumes after an app restart with nothing lost', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    s.tap(0);
    s.tap(2);
    app.saveAttempt(s);
    await Future<void>.delayed(Duration.zero);
    final key = s.board.exactKey();

    final app2 = await build();
    expect(app2.resumable?.level.levelId, 'adv_001');
    final s2 = app2.startLevel(app2.adventureLevel(1), GameMode.adventure);
    expect(s2.board.exactKey(), key);
    expect(s2.attemptId, s.attemptId);
    expect(s2.board.colorCounts, s.level.toBoard().colorCounts);
  });

  test('hint with no solution charges nothing', () async {
    final stuck = testLevel([
      [0, 1, 0, 1],
      [1, 0, 1, 0],
    ]);
    final s = GameSession(level: stuck, mode: GameMode.adventure, attemptId: 'x');
    final r = await app.useHint(s, BoosterSource.gold);
    expect(r.failure, BoosterFailure.noSolution);
    expect(app.save.gold, 200);
  });

  test('hint from Gold costs 80 and returns a legal move', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    final r = await app.useHint(s, BoosterSource.gold);
    expect(r.ok, isTrue);
    expect(s.board.canPour(r.hint!.from, r.hint!.to), isTrue);
    expect(app.save.gold, 120);
  });

  test('rewarded boosters pay only when the ad confirms the reward', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    ads.grantReward = false;
    expect((await app.useExtraBottle(s, BoosterSource.ad)).failure,
        BoosterFailure.adNotCompleted);
    expect(s.board.bottleCount, 4);
    ads.available = false;
    expect((await app.useExtraBottle(s, BoosterSource.ad)).failure,
        BoosterFailure.adUnavailable);
    ads
      ..available = true
      ..grantReward = true;
    expect((await app.useExtraBottle(s, BoosterSource.ad)).ok, isTrue);
    expect(s.board.bottleCount, 5);
    expect((await app.useExtraBottle(s, BoosterSource.gold)).failure,
        BoosterFailure.limitReached);
    expect(app.save.gold, 200);
  });

  test('extra bottle from Gold costs 120; not enough Gold does nothing', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    app.save.gold = 100;
    expect((await app.useExtraBottle(s, BoosterSource.gold)).failure,
        BoosterFailure.notEnoughGold);
    expect(app.save.gold, 100);
    expect(s.board.bottleCount, 4);
  });

  test('double Gold via rewarded ad, once', () async {
    final s = app.startLevel(app.adventureLevel(1), GameMode.adventure);
    win(s);
    final r = app.completeLevel(s, Duration.zero);
    expect(await app.doubleReward(r), 30);
    expect(await app.doubleReward(r), 0);
    expect(app.save.gold, 260);
  });

  test('interstitials start after win 11 and respect Remove Ads', () async {
    for (var n = 1; n <= 12; n++) {
      final s = app.startLevel(app.adventureLevel(n), GameMode.adventure);
      win(s);
      app.completeLevel(s, Duration.zero);
      await app.maybeShowInterstitial();
      if (n < 11) expect(ads.interstitialsShown, 0, reason: 'win $n');
      now = now.add(const Duration(minutes: 1));
    }
    expect(ads.interstitialsShown, 1);

    app.save.entitlements.add('remove_ads');
    app.save.winsSinceInterstitial = 10;
    now = now.add(const Duration(hours: 1));
    await app.maybeShowInterstitial();
    expect(ads.interstitialsShown, 1);
  });

  test('daily: same puzzle all day, rewards once', () async {
    final d = app.todaysDaily;
    now = now.add(const Duration(hours: 6));
    expect(app.todaysDaily.levelId, d.levelId);
    final s = app.startLevel(d, GameMode.daily);
    win(s);
    expect(app.completeLevel(s, Duration.zero).gold, 100);
    expect(app.economy.dailyDoneToday(app.nowUtc), isTrue);
  });

  test('purchases are granted once, saved, then confirmed', () async {
    await app.buySku('gold_1500');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(app.save.gold, 1700);
    expect(billing.confirmed, hasLength(1));
    expect(repo.raw!['gold'], 1700);

    await app.buySku('remove_ads');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await app.restorePurchases();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(app.save.adsRemoved, isTrue);
    expect(app.save.gold, 1700);
  });

  test('daily bonus ad pays once per day', () async {
    expect(await app.claimDailyBonus(), 50);
    expect(await app.claimDailyBonus(), 0);
    now = now.add(const Duration(days: 1));
    expect(app.dailyBonusAvailable, isTrue);
  });
}
