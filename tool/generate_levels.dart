// Generates the versioned level pack: assets/levels/levels_v1.json
//
//   dart run tool/generate_levels.dart            (or compile it for speed:)
//   dart compile exe tool/generate_levels.dart -o /tmp/gen && /tmp/gen
//
// Pipeline (GDD 03): seeded candidate -> rule checks -> solver proves it can
// be won with no boosters -> difficulty measured -> duplicates removed ->
// written with packVersion/rulesVersion. Same script + same version = same file.
import 'dart:convert';
import 'dart:io';

import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/level.dart';
import 'package:potion_atelier/core/level_generator.dart';
import 'package:potion_atelier/core/rng.dart';

const packVersion = 1;
const adventureCount = 300;
const dailyCount = 120;
const candidatesPerLevel = 3;

class Spec {
  const Spec(this.params, this.hard, this.target);
  final GeneratorParams params;
  final bool hard;
  final double target;
}

Spec adventureSpec(int n) {
  int colors;
  var hidden = 0;
  if (n <= 5) {
    colors = 3;
  } else if (n <= 20) {
    colors = n % 4 == 0 ? 3 : 4;
  } else if (n <= 40) {
    colors = 5;
  } else if (n <= 60) {
    colors = 6;
  } else if (n <= 80) {
    colors = 6;
  } else if (n <= 100) {
    colors = 7;
  } else if (n <= 120) {
    colors = 8;
  } else if (n <= 145) {
    colors = 8;
  } else if (n <= 175) {
    colors = 9;
  } else {
    colors = 10;
  }
  // Mystery starts in Moonlit Garden (GDD: 61-120 adds Mystery).
  if (n >= 66 && n <= 120 && n % 3 == 0) hidden = 1;
  if (n > 120 && n <= 200 && n % 3 == 0) hidden = 2;
  if (n > 200 && n % 2 == 0) hidden = n > 250 ? 3 : 2;
  // Taller bottles (5-6 layers) in some ranges; the other difficulty knobs
  // drop there so the level stays fair (Off's layer plan, 2026-12-16).
  final capacity = adventureCapacity(n);
  if (capacity == 5) {
    colors -= 1;
    if (hidden > 0) hidden -= 1;
  } else if (capacity == 6) {
    colors = (colors - 2).clamp(5, 8);
    if (hidden > 0) hidden -= 1;
  }
  final hard = n > 20 && n % 5 == 0;
  // Gentle sawtooth target inside the chapter.
  final chapter = Chapter.forLevel(n);
  final t = (n - chapter.firstLevel) /
      (chapter.lastLevel - chapter.firstLevel).clamp(1, 1000);
  final base = switch (chapter) {
    Chapter.awakening => 1.5,
    Chapter.forest => 3.0,
    Chapter.moonlit => 4.5,
    Chapter.crystal => 6.0,
    Chapter.celestial => 7.5,
  };
  final target = base + 1.5 * t + (n % 10 >= 7 ? 0.5 : 0);
  return Spec(
      GeneratorParams(colors: colors, hiddenPerBottle: hidden, capacity: capacity),
      hard,
      target);
}

/// Layers per bottle for adventure level [n].
///   1-39: 4 | 40-54: 5 | 55-65: 6 | 66-85: 4 | 86-120: 5-6 | 121-175: 4
///   176-200: 5-6 | 201-250: 4 | 251-300: 5-6
/// In the 5-6 ranges the first part is mostly 5 and the later part mostly 6,
/// with a 5 every few levels as a breather.
int adventureCapacity(int n) {
  if (n < 40) return 4;
  if (n <= 54) return 5;
  if (n <= 65) return 6;
  if (n <= 85) return 4;
  if (n <= 120) return mixed(n, 86, 120);
  if (n <= 175) return 4;
  if (n <= 200) return mixed(n, 176, 200);
  if (n <= 250) return 4;
  return mixed(n, 251, 300);
}

int mixed(int n, int first, int last) {
  final half = first + (last - first) ~/ 2;
  if (n < half) return n % 3 == 0 ? 6 : 5;
  return n % 4 == 0 ? 5 : 6;
}

Spec dailySpec(int i) {
  final colors = 6 + i % 3; // 6..8
  final hidden = i % 4 == 3 ? 1 : 0;
  return Spec(GeneratorParams(colors: colors, hiddenPerBottle: hidden), false, 5.0);
}

LevelDef? build(LevelGenerator gen, Spec spec, String id, int number,
    String chapterId, Set<String> seen) {
  GeneratedLevel? best;
  for (var c = 0; c < candidatesPerLevel; c++) {
    final seed = stableHash('$id:pack$packVersion:cand$c');
    final g = gen.generate(spec.params, seed);
    if (g == null) continue;
    if (seen.contains(g.board.canonicalKey())) continue;
    if (best == null) {
      best = g;
    } else if (spec.hard) {
      if (g.report.score > best.report.score) best = g;
    } else if ((g.report.score - spec.target).abs() <
        (best.report.score - spec.target).abs()) {
      best = g;
    }
  }
  if (best == null) return null;
  seen.add(best.board.canonicalKey());
  final b = best.board;
  return LevelDef(
    levelId: id,
    number: number,
    seed: best.seed,
    rulesVersion: rulesVersion,
    capacity: b.capacity,
    bottles: b.bottles,
    hiddenMask: b.hidden,
    chapterId: chapterId,
    difficulty: best.report.score,
    hard: spec.hard,
    solutionMoves: best.solution.length,
    minMoves: best.report.minMoves,
    verified: true,
  );
}

void main(List<String> args) {
  final out = args.isNotEmpty ? args.first : 'assets/levels/levels_v1.json';
  final gen = LevelGenerator();
  final seen = <String>{};
  final adventure = <LevelDef>[];
  final sw = Stopwatch()..start();
  for (var n = 1; n <= adventureCount; n++) {
    final id = 'adv_${n.toString().padLeft(3, '0')}';
    final level = build(gen, adventureSpec(n), id, n, Chapter.forLevel(n).name, seen);
    if (level == null) {
      stderr.writeln('FAILED to build $id');
      exit(1);
    }
    adventure.add(level);
    if (n % 25 == 0) {
      stdout.writeln('adventure $n/$adventureCount  ${sw.elapsed.inSeconds}s');
    }
  }
  final daily = <LevelDef>[];
  for (var i = 1; i <= dailyCount; i++) {
    final id = 'daily_${i.toString().padLeft(3, '0')}';
    final level = build(gen, dailySpec(i), id, i, 'daily', seen);
    if (level == null) {
      stderr.writeln('FAILED to build $id');
      exit(1);
    }
    daily.add(level);
  }
  final pack = LevelPack(
    packVersion: packVersion,
    rulesVersion: rulesVersion,
    adventure: adventure,
    dailyPool: daily,
  );
  File(out)
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(pack.toJson()));
  stdout.writeln('wrote $out: ${adventure.length} adventure, ${daily.length} daily '
      'in ${sw.elapsed.inSeconds}s');
}
