import 'board.dart';

/// Current save schema version. Add a step to [SaveData.migrate] when it changes.
const int saveSchemaVersion = 2;

class Settings {
  Settings({
    this.music = true,
    this.sfx = true,
    this.haptics = true,
    this.reduceMotion = false,
    this.showSymbols = true,
  });

  bool music;
  bool sfx;
  bool haptics;
  bool reduceMotion;

  /// Shape symbols on each liquid so color is never the only cue.
  bool showSymbols;

  Map<String, dynamic> toJson() => {
        'music': music,
        'sfx': sfx,
        'haptics': haptics,
        'reduceMotion': reduceMotion,
        'showSymbols': showSymbols,
      };

  factory Settings.fromJson(Map<String, dynamic>? j) {
    if (j == null) return Settings();
    return Settings(
      music: j['music'] as bool? ?? true,
      sfx: j['sfx'] as bool? ?? true,
      haptics: j['haptics'] as bool? ?? true,
      reduceMotion: j['reduceMotion'] as bool? ?? false,
      showSymbols: j['showSymbols'] as bool? ?? true,
    );
  }
}

/// An in-progress attempt, saved after every successful action so the game
/// resumes exactly where the player left it.
class ActiveAttempt {
  ActiveAttempt({
    required this.levelId,
    required this.mode,
    required this.attemptId,
    required this.moves,
    required this.extraBottlesUsed,
    required this.board,
    this.dailyDate,
  });

  final String levelId;

  /// 'adventure' or 'daily'.
  final String mode;
  final String attemptId;
  final List<Move> moves;
  final int extraBottlesUsed;

  /// Board after [moves]; used to double-check the replay on load.
  final Board board;
  final String? dailyDate;

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        'mode': mode,
        'attemptId': attemptId,
        'moveHistory': [for (final m in moves) m.toJson()],
        'extraBottlesUsed': extraBottlesUsed,
        'board': board.toJson(),
        'dailyDate': dailyDate,
      };

  factory ActiveAttempt.fromJson(Map<String, dynamic> j) => ActiveAttempt(
        levelId: j['levelId'] as String,
        mode: j['mode'] as String,
        attemptId: j['attemptId'] as String,
        moves: [for (final m in j['moveHistory'] as List) Move.fromJson(m as List)],
        extraBottlesUsed: j['extraBottlesUsed'] as int? ?? 0,
        board: Board.fromJson(j['board'] as Map<String, dynamic>),
        dailyDate: j['dailyDate'] as String?,
      );
}

/// Everything the game persists. Field names follow the GDD save schema.
class SaveData {
  SaveData({
    this.version = saveSchemaVersion,
    this.currentLevel = 1,
    this.attempt,
    Set<String>? completedLevels,
    this.gold = 200,
    Map<String, int>? inventory,
    Set<String>? unlockedPotions,
    Set<String>? ownedSkins,
    this.selectedSkin = 'classic',
    Set<String>? ownedThemes,
    this.selectedTheme = 'atelier',
    this.dailyDate,
    this.streak = 0,
    this.bestStreak = 0,
    this.streakFreezes = 1,
    this.dailiesCompleted = 0,
    this.brokenStreak = 0,
    this.brokenStreakDate,
    Set<String>? claimedRewardIds,
    Set<String>? grantedPurchaseIds,
    Set<String>? entitlements,
    Settings? settings,
    this.totalWins = 0,
    this.winsSinceInterstitial = 0,
    this.tutorialDone = false,
    this.attemptCounter = 0,
  })  : completedLevels = completedLevels ?? <String>{},
        inventory = inventory ?? {'hint': 0, 'extraBottle': 0},
        unlockedPotions = unlockedPotions ?? <String>{},
        ownedSkins = ownedSkins ?? {'classic'},
        ownedThemes = ownedThemes ?? {'atelier'},
        claimedRewardIds = claimedRewardIds ?? <String>{},
        grantedPurchaseIds = grantedPurchaseIds ?? <String>{},
        entitlements = entitlements ?? <String>{},
        settings = settings ?? Settings();

  int version;

  /// Highest unlocked adventure level number (1-based).
  int currentLevel;
  ActiveAttempt? attempt;
  final Set<String> completedLevels;
  int gold;

  /// Booster stock: 'hint', 'extraBottle'.
  final Map<String, int> inventory;
  final Set<String> unlockedPotions;
  final Set<String> ownedSkins;
  String selectedSkin;
  final Set<String> ownedThemes;
  String selectedTheme;

  /// UTC date (yyyy-MM-dd) of the last Daily win.
  String? dailyDate;
  int streak;
  int bestStreak;
  int streakFreezes;
  int dailiesCompleted;

  /// A streak that broke and can still be recovered with an opt-in reward ad.
  int brokenStreak;
  String? brokenStreakDate;

  /// One-time reward claims (first clears, daily claims, double-ups ...).
  final Set<String> claimedRewardIds;

  /// Purchase/order ids already granted, so a purchase never grants twice.
  final Set<String> grantedPurchaseIds;

  /// Non-consumable SKUs the player owns (remove_ads, starter_pack, ...).
  final Set<String> entitlements;
  final Settings settings;
  int totalWins;
  int winsSinceInterstitial;
  bool tutorialDone;
  int attemptCounter;

  bool get adsRemoved =>
      entitlements.contains('remove_ads') ||
      entitlements.contains('no_ads_bundle') ||
      entitlements.contains('master_bundle');

  Map<String, dynamic> toJson() => {
        'version': version,
        'currentLevel': currentLevel,
        'board': attempt?.toJson(),
        'completedLevels': completedLevels.toList()..sort(),
        'gold': gold,
        'inventory': inventory,
        'unlockedPotions': unlockedPotions.toList()..sort(),
        'ownedSkins': ownedSkins.toList()..sort(),
        'selectedSkin': selectedSkin,
        'ownedThemes': ownedThemes.toList()..sort(),
        'selectedTheme': selectedTheme,
        'dailyDate': dailyDate,
        'streak': streak,
        'bestStreak': bestStreak,
        'streakFreezes': streakFreezes,
        'dailiesCompleted': dailiesCompleted,
        'brokenStreak': brokenStreak,
        'brokenStreakDate': brokenStreakDate,
        'claimedRewardIds': claimedRewardIds.toList()..sort(),
        'grantedPurchaseIds': grantedPurchaseIds.toList()..sort(),
        'entitlements': entitlements.toList()..sort(),
        'settings': settings.toJson(),
        'totalWins': totalWins,
        'winsSinceInterstitial': winsSinceInterstitial,
        'tutorialDone': tutorialDone,
        'attemptCounter': attemptCounter,
      };

  /// Upgrades older JSON to the current schema, step by step.
  static Map<String, dynamic> migrate(Map<String, dynamic> j) {
    final out = Map<String, dynamic>.of(j);
    var v = out['version'] as int? ?? 1;
    if (v < 2) {
      // v1 stored a single 'boosters' int for hints and had no themes,
      // freezes or purchase ledger.
      final boosters = out.remove('boosters') as int? ?? 0;
      out['inventory'] = {'hint': boosters, 'extraBottle': 0};
      out['ownedThemes'] ??= ['atelier'];
      out['selectedTheme'] ??= 'atelier';
      out['streakFreezes'] ??= 1;
      out['grantedPurchaseIds'] ??= <String>[];
      v = 2;
    }
    out['version'] = v;
    return out;
  }

  factory SaveData.fromJson(Map<String, dynamic> raw) {
    final j = migrate(raw);
    Set<String> strings(String key) =>
        {for (final x in (j[key] as List? ?? const [])) x as String};
    final inv = <String, int>{'hint': 0, 'extraBottle': 0};
    (j['inventory'] as Map?)?.forEach((k, v) => inv[k as String] = (v as num).toInt());
    final gold = (j['gold'] as num?)?.toInt() ?? 200;
    return SaveData(
      version: j['version'] as int,
      currentLevel: (j['currentLevel'] as int? ?? 1).clamp(1, 100000),
      attempt: j['board'] == null
          ? null
          : ActiveAttempt.fromJson(j['board'] as Map<String, dynamic>),
      completedLevels: strings('completedLevels'),
      gold: gold < 0 ? 0 : gold,
      inventory: inv,
      unlockedPotions: strings('unlockedPotions'),
      ownedSkins: strings('ownedSkins').union({'classic'}),
      selectedSkin: j['selectedSkin'] as String? ?? 'classic',
      ownedThemes: strings('ownedThemes').union({'atelier'}),
      selectedTheme: j['selectedTheme'] as String? ?? 'atelier',
      dailyDate: j['dailyDate'] as String?,
      streak: j['streak'] as int? ?? 0,
      bestStreak: j['bestStreak'] as int? ?? 0,
      streakFreezes: j['streakFreezes'] as int? ?? 1,
      dailiesCompleted: j['dailiesCompleted'] as int? ?? 0,
      brokenStreak: j['brokenStreak'] as int? ?? 0,
      brokenStreakDate: j['brokenStreakDate'] as String?,
      claimedRewardIds: strings('claimedRewardIds'),
      grantedPurchaseIds: strings('grantedPurchaseIds'),
      entitlements: strings('entitlements'),
      settings: Settings.fromJson(j['settings'] as Map<String, dynamic>?),
      totalWins: j['totalWins'] as int? ?? 0,
      winsSinceInterstitial: j['winsSinceInterstitial'] as int? ?? 0,
      tutorialDone: j['tutorialDone'] as bool? ?? false,
      attemptCounter: j['attemptCounter'] as int? ?? 0,
    );
  }
}
