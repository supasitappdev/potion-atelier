import 'catalog.dart';
import 'level.dart';
import 'save_data.dart';

/// Tunable economy values (GDD 05). Keep in sync with docs/economy.csv.
class EconomyConfig {
  const EconomyConfig({
    this.startingGold = 200,
    this.normalLevelReward = 30,
    this.hardLevelReward = 50,
    this.dailyReward = 100,
    this.hintCost = 80,
    this.extraBottleCost = 120,
    this.freezeEveryStreakDays = 7,
    this.maxFreezes = 2,
  });

  final int startingGold;
  final int normalLevelReward;
  final int hardLevelReward;
  final int dailyReward;
  final int hintCost;
  final int extraBottleCost;
  final int freezeEveryStreakDays;
  final int maxFreezes;
}

class LevelReward {
  const LevelReward({
    required this.gold,
    required this.firstClear,
    required this.claimId,
    required this.newPotions,
  });

  final int gold;
  final bool firstClear;

  /// Id the rewarded "double Gold" offer uses; null when nothing was earned.
  final String? claimId;
  final List<PotionDef> newPotions;
}

enum BuyResult { ok, notEnoughGold, alreadyOwned, unavailable }

/// Gold, rewards, unlocks and the Daily streak. Mutates [save]; the caller
/// persists it afterwards. Every grant is keyed so it can only happen once.
class Economy {
  Economy(this.save, {this.config = const EconomyConfig()});

  final SaveData save;
  final EconomyConfig config;

  static String dateKey(DateTime t) {
    final u = t.toUtc();
    return '${u.year.toString().padLeft(4, '0')}-'
        '${u.month.toString().padLeft(2, '0')}-'
        '${u.day.toString().padLeft(2, '0')}';
  }

  void addGold(int amount) {
    if (amount <= 0) return;
    save.gold += amount;
  }

  /// Gold never goes negative: a spend that can't be afforded does nothing.
  bool spendGold(int amount) {
    if (amount < 0 || save.gold < amount) return false;
    save.gold -= amount;
    return true;
  }

  int inventory(String item) => save.inventory[item] ?? 0;

  void addInventory(String item, int n) {
    if (n <= 0) return;
    save.inventory[item] = inventory(item) + n;
  }

  bool useInventory(String item) {
    final have = inventory(item);
    if (have <= 0) return false;
    save.inventory[item] = have - 1;
    return true;
  }

  /// Adventure win. Gold is paid on the first clear only; replays are free.
  LevelReward completeAdventure(LevelDef level) {
    save.totalWins++;
    final claimId = 'clear:${level.levelId}';
    final first = !save.claimedRewardIds.contains(claimId);
    save.completedLevels.add(level.levelId);
    if (level.number + 1 > save.currentLevel) save.currentLevel = level.number + 1;
    var gold = 0;
    if (first) {
      save.claimedRewardIds.add(claimId);
      gold = level.hard ? config.hardLevelReward : config.normalLevelReward;
      addGold(gold);
    }
    if (save.currentLevel > 3) save.tutorialDone = true;
    return LevelReward(
      gold: gold,
      firstClear: first,
      claimId: first ? claimId : null,
      newPotions: checkUnlocks(),
    );
  }

  /// Daily win. Paid once per UTC day; also advances the streak.
  LevelReward completeDaily(DateTime nowUtc) {
    save.totalWins++;
    final today = dateKey(nowUtc);
    final claimId = 'daily:$today';
    if (save.claimedRewardIds.contains(claimId)) {
      return const LevelReward(gold: 0, firstClear: false, claimId: null, newPotions: []);
    }
    save.claimedRewardIds.add(claimId);
    _advanceStreak(nowUtc);
    save.dailyDate = today;
    save.dailiesCompleted++;
    addGold(config.dailyReward);
    return LevelReward(
      gold: config.dailyReward,
      firstClear: true,
      claimId: claimId,
      newPotions: checkUnlocks(),
    );
  }

  /// Rewarded "double Gold": grants the base reward once more, once per claim.
  /// Call only after the ad SDK confirms the reward.
  int claimDouble(String claimId, int baseGold) {
    final key = 'double:$claimId';
    if (baseGold <= 0 || save.claimedRewardIds.contains(key)) return 0;
    if (!save.claimedRewardIds.contains(claimId)) return 0;
    save.claimedRewardIds.add(key);
    addGold(baseGold);
    return baseGold;
  }

  bool dailyDoneToday(DateTime nowUtc) =>
      save.claimedRewardIds.contains('daily:${dateKey(nowUtc)}');

  /// Streak rules: it only grows on a win on a new day. One missed day is
  /// covered by a free freeze if one is banked; otherwise the old streak is
  /// kept aside for an optional reward-ad recovery. Nothing is ever taken away
  /// from the collection.
  void _advanceStreak(DateTime nowUtc) {
    final today = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day);
    final last = save.dailyDate == null ? null : DateTime.parse('${save.dailyDate}T00:00:00Z');
    if (last == null) {
      save.streak = 1;
    } else {
      final gap = today.difference(last).inDays;
      if (gap <= 0) return;
      if (gap == 1) {
        save.streak++;
      } else if (gap == 2 && save.streakFreezes > 0) {
        save.streakFreezes--;
        save.streak++;
      } else {
        save.brokenStreak = save.streak;
        save.brokenStreakDate = dateKey(nowUtc);
        save.streak = 1;
      }
    }
    if (save.streak > save.bestStreak) save.bestStreak = save.streak;
    if (save.streak % config.freezeEveryStreakDays == 0 &&
        save.streakFreezes < config.maxFreezes) {
      save.streakFreezes++;
    }
  }

  /// Whether the opt-in "recover streak" reward ad can be offered today.
  bool canRecoverStreak(DateTime nowUtc) =>
      save.brokenStreak > 0 && save.brokenStreakDate == dateKey(nowUtc);

  /// Restores the broken streak (+ today). Call after the ad reward is confirmed.
  bool recoverStreak(DateTime nowUtc) {
    if (!canRecoverStreak(nowUtc)) return false;
    save.streak = save.brokenStreak + 1;
    save.brokenStreak = 0;
    save.brokenStreakDate = null;
    if (save.streak > save.bestStreak) save.bestStreak = save.streak;
    return true;
  }

  int potionProgress(PotionDef p) => switch (p.kind) {
        UnlockKind.levelsCleared =>
          save.completedLevels.where((id) => id.startsWith('adv_')).length,
        UnlockKind.dailiesCompleted => save.dailiesCompleted,
        UnlockKind.skinsOwned => save.ownedSkins.length,
      };

  /// Unlocks every potion whose milestone is reached. Permanent.
  List<PotionDef> checkUnlocks() {
    final out = <PotionDef>[];
    for (final p in Catalog.potions) {
      if (save.unlockedPotions.contains(p.id)) continue;
      if (potionProgress(p) >= p.target) {
        save.unlockedPotions.add(p.id);
        out.add(p);
      }
    }
    return out;
  }

  BuyResult buyHint() => spendGold(config.hintCost) ? BuyResult.ok : BuyResult.notEnoughGold;

  BuyResult buyExtraBottle() =>
      spendGold(config.extraBottleCost) ? BuyResult.ok : BuyResult.notEnoughGold;

  bool skinAvailable(SkinDef skin, DateTime nowUtc) {
    if (skin.iapSku != null) return false;
    if (!skin.limited) return true;
    return Catalog.featuredLimitedSkin(nowUtc).id == skin.id;
  }

  BuyResult buySkin(String id, DateTime nowUtc) {
    final skin = Catalog.skin(id);
    if (skin == null) return BuyResult.unavailable;
    if (save.ownedSkins.contains(id)) return BuyResult.alreadyOwned;
    if (!skinAvailable(skin, nowUtc)) return BuyResult.unavailable;
    if (!spendGold(skin.price)) return BuyResult.notEnoughGold;
    save.ownedSkins.add(id);
    checkUnlocks();
    return BuyResult.ok;
  }

  BuyResult buyTheme(String id) {
    final theme = Catalog.theme(id);
    if (theme == null) return BuyResult.unavailable;
    if (save.ownedThemes.contains(id)) return BuyResult.alreadyOwned;
    if (!spendGold(theme.price)) return BuyResult.notEnoughGold;
    save.ownedThemes.add(id);
    return BuyResult.ok;
  }

  bool selectSkin(String id) {
    if (!save.ownedSkins.contains(id)) return false;
    save.selectedSkin = id;
    return true;
  }

  bool selectTheme(String id) {
    if (!save.ownedThemes.contains(id)) return false;
    save.selectedTheme = id;
    return true;
  }
}
