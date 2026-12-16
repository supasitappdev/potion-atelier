import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/daily.dart';
import 'package:potion_atelier/core/level.dart';
import 'package:potion_atelier/core/solver.dart';

/// Release gate from the GDD: every shipped level must be winnable with no
/// boosters. This re-proves it on every test run.
void main() {
  final pack = LevelPack.fromJson(
      jsonDecode(File('assets/levels/levels_v1.json').readAsStringSync())
          as Map<String, dynamic>);

  test('pack has 300 adventure levels and a daily pool', () {
    expect(pack.adventure.length, 300);
    expect(pack.dailyPool.length, greaterThanOrEqualTo(60));
    expect(pack.rulesVersion, rulesVersion);
  });

  test('ids are unique and numbered in order', () {
    final ids = {...pack.adventure.map((l) => l.levelId), ...pack.dailyPool.map((l) => l.levelId)};
    expect(ids.length, pack.adventure.length + pack.dailyPool.length);
    for (var i = 0; i < pack.adventure.length; i++) {
      expect(pack.adventure[i].number, i + 1);
      expect(pack.adventure[i].chapterId, Chapter.forLevel(i + 1).name);
    }
  });

  test('no duplicate puzzles', () {
    final keys = {for (final l in [...pack.adventure, ...pack.dailyPool]) l.toBoard().canonicalKey()};
    expect(keys.length, pack.adventure.length + pack.dailyPool.length);
  });

  test('chapters follow the GDD color ranges', () {
    for (final l in pack.adventure) {
      final c = l.colorCount;
      final range = switch (Chapter.forLevel(l.number)) {
        Chapter.awakening => (3, 4),
        Chapter.forest => (5, 6),
        Chapter.moonlit => (6, 8),
        Chapter.crystal => (8, 10),
        Chapter.celestial => (9, 10),
      };
      // Taller bottles (5-6 layers) use up to 2 fewer colors, and at most 8.
      final low = range.$1 - (l.capacity - 4);
      expect(c, inInclusiveRange(low, range.$2), reason: l.levelId);
      expect(l.capacity, inInclusiveRange(4, 6), reason: l.levelId);
      if (l.capacity == 6) expect(c, lessThanOrEqualTo(8), reason: l.levelId);
      if (l.number < 40) expect(l.capacity, 4, reason: l.levelId);
      if (l.number <= 60) expect(l.hasMystery, isFalse, reason: l.levelId);
    }
    expect(pack.adventure.where((l) => l.hasMystery), isNotEmpty);
  });

  test('every level is valid and solvable without boosters', () {
    const solver = Solver(maxNodes: 200000);
    for (final l in [...pack.adventure, ...pack.dailyPool]) {
      expect(l.verified, isTrue);
      final b = l.toBoard();
      expect(b.colorCounts.values.every((n) => n == l.capacity), isTrue, reason: l.levelId);
      expect(b.isSolved, isFalse, reason: l.levelId);
      final r = solver.solve(b);
      expect(r.status, SolveStatus.solved, reason: l.levelId);
      final replay = b.copy();
      for (final m in r.moves) {
        expect(replay.pour(m.from, m.to), isNotNull);
      }
      expect(replay.isSolved, isTrue, reason: l.levelId);
      if (l.minMoves != null) {
        expect(l.minMoves, lessThanOrEqualTo(l.solutionMoves), reason: l.levelId);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('daily is the same for everyone on a UTC date and changes by day', () {
    final picker = DailyPicker(pack.dailyPool);
    final a = picker.forDate(DateTime.utc(2026, 12, 15, 1));
    final b = picker.forDate(DateTime.utc(2026, 12, 15, 23));
    expect(a.levelId, b.levelId);
    final week = {for (var d = 0; d < 7; d++) picker.forDate(DateTime.utc(2026, 12, 15 + d)).levelId};
    expect(week.length, greaterThan(3));
  });
}
