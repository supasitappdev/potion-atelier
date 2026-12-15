import 'board.dart';

/// Chapter ids, matching the GDD progression table.
enum Chapter {
  awakening('Awakening', 1, 20),
  forest('Enchanted Forest', 21, 60),
  moonlit('Moonlit Garden', 61, 120),
  crystal('Crystal Cavern', 121, 200),
  celestial('Celestial Tower', 201, 300);

  const Chapter(this.title, this.firstLevel, this.lastLevel);
  final String title;
  final int firstLevel;
  final int lastLevel;

  static Chapter forLevel(int number) {
    for (final c in values) {
      if (number <= c.lastLevel) return c;
    }
    return celestial;
  }
}

/// One verified level from the versioned level pack.
class LevelDef {
  const LevelDef({
    required this.levelId,
    required this.number,
    required this.seed,
    required this.rulesVersion,
    required this.capacity,
    required this.bottles,
    required this.hiddenMask,
    required this.chapterId,
    required this.difficulty,
    required this.hard,
    required this.solutionMoves,
    required this.minMoves,
    required this.verified,
  });

  final String levelId;

  /// 1-based number inside its list (adventure number, or daily pool index).
  final int number;
  final int seed;
  final int rulesVersion;
  final int capacity;
  final List<List<int>> bottles;
  final List<List<bool>> hiddenMask;
  final String chapterId;

  /// 1.0 (gentle) .. 10.0 (hardest).
  final double difficulty;

  /// "Hard" levels pay the higher Gold reward.
  final bool hard;

  /// Length of the verified solution found by the solver.
  final int solutionMoves;

  /// Proven minimum, or null when BFS did not finish in budget.
  final int? minMoves;
  final bool verified;

  int get colorCount => {for (final b in bottles) ...b}.length;
  int get emptyCount => bottles.where((b) => b.isEmpty).length;
  bool get hasMystery => hiddenMask.any((r) => r.any((h) => h));

  Board toBoard() =>
      Board(bottles: bottles, hidden: hiddenMask, capacity: capacity);

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        'number': number,
        'seed': seed,
        'rulesVersion': rulesVersion,
        'capacity': capacity,
        'bottles': bottles,
        'hiddenMask': hiddenMask,
        'chapterId': chapterId,
        'difficulty': difficulty,
        'hard': hard,
        'solutionMoves': solutionMoves,
        'minMoves': minMoves,
        'verified': verified,
      };

  factory LevelDef.fromJson(Map<String, dynamic> j) => LevelDef(
        levelId: j['levelId'] as String,
        number: j['number'] as int,
        seed: j['seed'] as int,
        rulesVersion: j['rulesVersion'] as int,
        capacity: j['capacity'] as int,
        bottles: [
          for (final b in j['bottles'] as List) [for (final c in b as List) c as int],
        ],
        hiddenMask: [
          for (final h in j['hiddenMask'] as List) [for (final x in h as List) x as bool],
        ],
        chapterId: j['chapterId'] as String,
        difficulty: (j['difficulty'] as num).toDouble(),
        hard: j['hard'] as bool? ?? false,
        solutionMoves: j['solutionMoves'] as int,
        minMoves: j['minMoves'] as int?,
        verified: j['verified'] as bool,
      );
}

/// The whole pack: adventure levels plus a pool the Daily Ritual draws from.
class LevelPack {
  const LevelPack({
    required this.packVersion,
    required this.rulesVersion,
    required this.adventure,
    required this.dailyPool,
  });

  final int packVersion;
  final int rulesVersion;
  final List<LevelDef> adventure;
  final List<LevelDef> dailyPool;

  Map<String, dynamic> toJson() => {
        'packVersion': packVersion,
        'rulesVersion': rulesVersion,
        'adventure': [for (final l in adventure) l.toJson()],
        'dailyPool': [for (final l in dailyPool) l.toJson()],
      };

  factory LevelPack.fromJson(Map<String, dynamic> j) => LevelPack(
        packVersion: j['packVersion'] as int,
        rulesVersion: j['rulesVersion'] as int,
        adventure: [
          for (final l in j['adventure'] as List)
            LevelDef.fromJson(l as Map<String, dynamic>),
        ],
        dailyPool: [
          for (final l in j['dailyPool'] as List)
            LevelDef.fromJson(l as Map<String, dynamic>),
        ],
      );
}
