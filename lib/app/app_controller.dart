import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/ad_pacing.dart';
import '../core/board.dart';
import '../core/catalog.dart';
import '../core/daily.dart';
import '../core/economy.dart';
import '../core/game_session.dart';
import '../core/level.dart';
import '../core/purchase_grants.dart';
import '../core/save_data.dart';
import '../core/solver.dart';
import '../services/ads_service.dart';
import '../services/analytics_service.dart';
import '../services/billing_service.dart';
import '../services/save_repository.dart';

/// Where a booster came from, for analytics.
enum BoosterSource { inventory, gold, ad }

enum BoosterFailure { notEnoughGold, adUnavailable, adNotCompleted, limitReached, noSolution }

class BoosterResult {
  const BoosterResult.ok(this.source, [this.hint]) : failure = null;
  const BoosterResult.fail(this.failure)
      : source = null,
        hint = null;

  final BoosterSource? source;
  final BoosterFailure? failure;
  final Move? hint;
  bool get ok => failure == null;
}

/// App-wide state: save data, economy, services. Screens listen to it.
/// Every successful action is followed by an atomic save.
class AppController extends ChangeNotifier {
  AppController({
    required this.saveRepository,
    required this.ads,
    required this.billing,
    required this.analytics,
    required this.loadPack,
    DateTime Function()? clock,
    AdPacing? pacing,
  })  : clock = clock ?? DateTime.now,
        pacing = pacing ?? AdPacing();

  final SaveRepository saveRepository;
  final AdsService ads;
  final BillingService billing;
  final AnalyticsService analytics;
  final Future<LevelPack> Function() loadPack;
  final DateTime Function() clock;
  final AdPacing pacing;

  late SaveData save;
  late Economy economy;
  late PurchaseGrants grants;
  late LevelPack pack;
  late DailyPicker daily;
  StreamSubscription<VerifiedPurchase>? _purchaseSub;
  bool ready = false;

  /// Shown once in the UI after a purchase or restore is granted.
  final ValueNotifier<String?> toast = ValueNotifier(null);

  DateTime get nowUtc => clock().toUtc();

  Future<void> init() async {
    save = await saveRepository.load();
    economy = Economy(save);
    grants = PurchaseGrants(save, economy);
    pack = await loadPack();
    daily = DailyPicker(pack.dailyPool);
    economy.checkUnlocks();
    ready = true;
    notifyListeners();
    _purchaseSub = billing.purchases.listen(_onPurchase);
    // Services may be slow or offline; the game is playable without them.
    unawaited(billing.initialize().catchError((_) {}).then((_) => notifyListeners()));
    unawaited(ads.initialize().catchError((_) {}));
    analytics.log('session', {'app_version': '1.0.0'});
  }

  Future<void> persist() => saveRepository.save(save);

  void _changed() {
    notifyListeners();
    unawaited(persist());
  }

  // ---------------------------------------------------------------- levels

  int get adventureCount => pack.adventure.length;

  LevelDef adventureLevel(int number) =>
      pack.adventure[(number - 1).clamp(0, pack.adventure.length - 1)];

  bool isUnlocked(int number) => unlockAllForTesting || number <= save.currentLevel;

  /// Tester-only: every Adventure level is playable until the app restarts.
  /// Set from the code field in Settings, which only test builds show.
  bool unlockAllForTesting = false;

  /// Code that turns on [unlockAllForTesting] (debug / FAKE_SERVICES builds).
  static const testerUnlockCode = 'POTION300';

  /// Returns true when [code] is a tester code and it was applied.
  bool applyTesterCode(String code) {
    if (code.trim().toUpperCase() != testerUnlockCode) return false;
    unlockAllForTesting = true;
    notifyListeners();
    return true;
  }
  bool isCompleted(LevelDef l) => save.completedLevels.contains(l.levelId);

  /// Next level to play from Home ("Continue").
  int get nextAdventureNumber => save.currentLevel.clamp(1, adventureCount);

  bool get dailyUnlocked => save.tutorialDone || save.currentLevel > 5;

  LevelDef get todaysDaily => daily.forDate(nowUtc);

  LevelDef? _findLevel(String id) {
    for (final l in pack.adventure) {
      if (l.levelId == id) return l;
    }
    for (final l in pack.dailyPool) {
      if (l.levelId == id) return l;
    }
    return null;
  }

  String _newAttemptId() {
    save.attemptCounter++;
    return '${nowUtc.millisecondsSinceEpoch}-${save.attemptCounter}';
  }

  /// Starts (or resumes, if one is saved for this level) an attempt.
  GameSession startLevel(LevelDef level, GameMode mode) {
    final saved = save.attempt;
    if (saved != null && saved.levelId == level.levelId &&
        saved.mode == mode.name &&
        (mode != GameMode.daily || saved.dailyDate == Economy.dateKey(nowUtc))) {
      final restored = GameSession.restore(
        level: level,
        mode: mode,
        attemptId: saved.attemptId,
        moves: saved.moves,
        extraBottlesUsed: saved.extraBottlesUsed,
      );
      if (!restored.isWon) return restored;
    }
    final s = GameSession(level: level, mode: mode, attemptId: _newAttemptId());
    analytics.levelStart(levelId: level.levelId, mode: mode.name,
        difficulty: level.difficulty, attemptId: s.attemptId);
    saveAttempt(s);
    return s;
  }

  /// Saved attempt that Home can offer to resume.
  ({LevelDef level, GameMode mode})? get resumable {
    final a = save.attempt;
    if (a == null) return null;
    final l = _findLevel(a.levelId);
    if (l == null) return null;
    final mode = a.mode == 'daily' ? GameMode.daily : GameMode.adventure;
    if (mode == GameMode.daily && a.dailyDate != Economy.dateKey(nowUtc)) return null;
    return (level: l, mode: mode);
  }

  /// Called after every successful pour, undo, restart or booster.
  void saveAttempt(GameSession s) {
    if (s.isWon) {
      save.attempt = null;
    } else {
      save.attempt = ActiveAttempt(
        levelId: s.level.levelId,
        mode: s.mode.name,
        attemptId: s.attemptId,
        moves: s.moves,
        extraBottlesUsed: s.extraBottlesUsed,
        board: s.board,
        dailyDate: s.mode == GameMode.daily ? Economy.dateKey(nowUtc) : null,
      );
    }
    unawaited(persist());
  }

  /// Records the win exactly once and returns the reward.
  LevelReward completeLevel(GameSession s, Duration duration) {
    final wasInTutorial = !save.tutorialDone;
    final reward = s.mode == GameMode.daily
        ? economy.completeDaily(nowUtc)
        : economy.completeAdventure(s.level);
    save.winsSinceInterstitial++;
    save.attempt = null;
    analytics.levelEnd(levelId: s.level.levelId, mode: s.mode.name,
        difficulty: s.level.difficulty, attemptId: s.attemptId,
        moves: s.moveCount, durationSec: duration.inSeconds, result: 'win');
    if (s.mode == GameMode.daily && reward.gold > 0) {
      analytics.log('daily_complete', {'date': Economy.dateKey(nowUtc), 'streak': save.streak});
    }
    for (final p in reward.newPotions) {
      analytics.log('collection_unlock', {'item_id': p.id});
    }
    if (wasInTutorial && save.tutorialDone) {
      analytics.log('tutorial_complete', {'step': 'level_3'});
    }
    _changed();
    return reward;
  }

  void abandonLevel(GameSession s, Duration duration) {
    analytics.levelEnd(levelId: s.level.levelId, mode: s.mode.name,
        difficulty: s.level.difficulty, attemptId: s.attemptId,
        moves: s.moveCount, durationSec: duration.inSeconds, result: 'quit');
  }

  // ---------------------------------------------------------------- ads

  bool get rewardedAvailable => ads.rewardedAvailable.value;

  /// Opt-in rewarded ad. Returns true only when the SDK confirmed the reward.
  Future<bool> watchRewarded(String placement) async {
    analytics.ad('ad_offer', placement: placement, format: 'rewarded');
    if (!ads.rewardedAvailable.value) {
      analytics.ad('ad_impression', placement: placement, format: 'rewarded', result: 'no_fill');
      return false;
    }
    final earned = await ads.showRewarded(placement);
    pacing.recordRewarded(clock());
    analytics.ad('ad_reward', placement: placement, format: 'rewarded',
        result: earned ? 'earned' : 'not_earned');
    return earned;
  }

  /// Called from the result screen only (never during play).
  Future<void> maybeShowInterstitial() async {
    final show = pacing.shouldShowInterstitial(
      totalWins: save.totalWins,
      winsSinceInterstitial: save.winsSinceInterstitial,
      adsRemoved: save.adsRemoved,
      now: clock(),
    );
    if (!show) return;
    final shown = await ads.showInterstitial('level_complete');
    analytics.ad('ad_impression', placement: 'level_complete',
        format: 'interstitial', result: shown ? 'shown' : 'failed');
    if (shown) {
      pacing.recordInterstitial(clock());
      save.winsSinceInterstitial = 0;
      _changed();
    }
  }

  Future<int> doubleReward(LevelReward reward) async {
    if (reward.claimId == null || reward.gold <= 0) return 0;
    if (!await watchRewarded('double_gold')) return 0;
    final extra = economy.claimDouble(reward.claimId!, reward.gold);
    _changed();
    return extra;
  }

  Future<bool> recoverStreakWithAd() async {
    if (!economy.canRecoverStreak(nowUtc)) return false;
    if (!await watchRewarded('streak_recovery')) return false;
    final ok = economy.recoverStreak(nowUtc);
    _changed();
    return ok;
  }

  /// Daily bonus: once per day, opt-in reward ad for +50 Gold.
  bool get dailyBonusAvailable =>
      !save.claimedRewardIds.contains('bonus:${Economy.dateKey(nowUtc)}');

  Future<int> claimDailyBonus() async {
    final key = 'bonus:${Economy.dateKey(nowUtc)}';
    if (save.claimedRewardIds.contains(key)) return 0;
    if (!await watchRewarded('daily_bonus')) return 0;
    if (!save.claimedRewardIds.add(key)) return 0;
    economy.addGold(50);
    _changed();
    return 50;
  }

  // ---------------------------------------------------------------- boosters

  /// Hint: solver first, payment second. If there is no solution from here
  /// the player is told to undo/restart and nothing is charged.
  Future<BoosterResult> useHint(GameSession s, BoosterSource source) async {
    final h = await compute(_solveHint, s.board.toJson());
    if (h == null) {
      analytics.booster('hint', levelId: s.level.levelId, source: source.name, success: false);
      return const BoosterResult.fail(BoosterFailure.noSolution);
    }
    final paid = await _pay('hint', economy.config.hintCost, source, 'hint');
    if (paid != null) return BoosterResult.fail(paid);
    s.hintsUsed++;
    analytics.booster('hint', levelId: s.level.levelId, source: source.name, success: true);
    _changed();
    return BoosterResult.ok(source, h);
  }

  Future<BoosterResult> useExtraBottle(GameSession s, BoosterSource source) async {
    if (!s.canAddExtraBottle) return const BoosterResult.fail(BoosterFailure.limitReached);
    final paid = await _pay('extraBottle', economy.config.extraBottleCost, source, 'extra_bottle');
    if (paid != null) return BoosterResult.fail(paid);
    s.addExtraBottle();
    analytics.booster('extra_bottle', levelId: s.level.levelId, source: source.name, success: true);
    saveAttempt(s);
    _changed();
    return BoosterResult.ok(source);
  }

  Future<BoosterFailure?> _pay(String item, int cost, BoosterSource source, String placement) async {
    switch (source) {
      case BoosterSource.inventory:
        return economy.useInventory(item) ? null : BoosterFailure.limitReached;
      case BoosterSource.gold:
        return economy.spendGold(cost) ? null : BoosterFailure.notEnoughGold;
      case BoosterSource.ad:
        if (!ads.rewardedAvailable.value) return BoosterFailure.adUnavailable;
        return await watchRewarded(placement) ? null : BoosterFailure.adNotCompleted;
    }
  }

  // ---------------------------------------------------------------- shop

  BuyResult buySkin(String id) {
    final r = economy.buySkin(id, nowUtc);
    if (r == BuyResult.ok) {
      analytics.log('collection_unlock', {'item_id': id});
      _changed();
    }
    return r;
  }

  BuyResult buyTheme(String id) {
    final r = economy.buyTheme(id);
    if (r == BuyResult.ok) _changed();
    return r;
  }

  void selectSkin(String id) {
    if (economy.selectSkin(id)) _changed();
  }

  void selectTheme(String id) {
    if (economy.selectTheme(id)) _changed();
  }

  Future<bool> buySku(String sku) async {
    analytics.purchase('purchase', sku: sku, result: 'started');
    return billing.buy(sku);
  }

  Future<void> restorePurchases() async {
    analytics.purchase('restore', sku: '*', result: 'started');
    await billing.restore();
  }

  Future<void> _onPurchase(VerifiedPurchase p) async {
    final outcome = grants.grant(sku: p.sku, purchaseId: p.purchaseId, isRestore: p.isRestore);
    analytics.purchase(p.isRestore ? 'restore' : 'purchase', sku: p.sku, result: outcome.name);
    // Save first, then acknowledge, so a crash in between never loses items.
    await persist();
    await billing.confirm(p);
    notifyListeners();
    if (outcome == GrantOutcome.granted) {
      toast.value = 'Thank you! ${Catalog.sku(p.sku)?.title ?? p.sku} added.';
    } else if (outcome == GrantOutcome.restoredEntitlement) {
      toast.value = 'Restored ${Catalog.sku(p.sku)?.title ?? p.sku}.';
    }
  }

  // ---------------------------------------------------------------- settings

  void updateSettings(void Function(Settings s) change) {
    change(save.settings);
    _changed();
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }
}

/// Runs in a background isolate so a big search never freezes the UI.
Move? _solveHint(Map<String, dynamic> boardJson) {
  final board = Board.fromJson(boardJson);
  final r = const Solver(maxNodes: 80000).solve(board);
  if (r.isSolved && r.moves.isNotEmpty) return Move(r.moves.first.from, r.moves.first.to);
  return null;
}
