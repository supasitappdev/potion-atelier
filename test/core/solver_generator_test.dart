import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/level_generator.dart';
import 'package:potion_atelier/core/rng.dart';
import 'package:potion_atelier/core/solver.dart';

bool replayWins(Board start, List<Move> moves) {
  final b = start.copy();
  for (final m in moves) {
    if (b.pour(m.from, m.to) == null) return false;
  }
  return b.isSolved;
}

void main() {
  test('solver finds a valid solution', () {
    final b = Board(bottles: [
      [0, 1, 2, 0],
      [1, 2, 0, 1],
      [2, 0, 1, 2],
      [],
      [],
    ]);
    final r = const Solver().solve(b);
    expect(r.status, SolveStatus.solved);
    expect(replayWins(b, r.moves), isTrue);
  });

  test('BFS gives a solution no longer than best-first', () {
    final b = Board(bottles: [
      [0, 1, 0, 1],
      [1, 0, 1, 0],
      [],
      [],
    ]);
    final fast = const Solver().solve(b);
    final shortest = const Solver().shortest(b);
    expect(shortest.isSolved, isTrue);
    expect(shortest.moves.length, lessThanOrEqualTo(fast.moves.length));
    expect(replayWins(b, shortest.moves), isTrue);
  });

  test('proves an impossible board unsolvable', () {
    final b = Board(bottles: [
      [0, 1, 0, 1],
      [1, 0, 1, 0],
    ]);
    expect(const Solver().solve(b).status, SolveStatus.unsolvable);
  });

  test('reports timeout instead of unsolvable when the budget runs out', () {
    final gen = LevelGenerator();
    final b = gen.candidate(const GeneratorParams(colors: 10), 99);
    final r = const Solver(maxNodes: 3).solve(b);
    expect(r.status, isNot(SolveStatus.unsolvable));
  });

  test('solver handles Mystery layers with the real state', () {
    final gen = LevelGenerator();
    final g = gen.generate(const GeneratorParams(colors: 5, hiddenPerBottle: 2), 1234);
    expect(g, isNotNull);
    expect(g!.board.hiddenCount, greaterThan(0));
    expect(replayWins(g.board, g.solution), isTrue);
  });

  test('generator is deterministic for the same seed', () {
    final a = LevelGenerator().generate(const GeneratorParams(colors: 6), 42)!;
    final b = LevelGenerator().generate(const GeneratorParams(colors: 6), 42)!;
    expect(a.board.exactKey(), b.board.exactKey());
    expect(a.seed, b.seed);
    expect(a.report.score, b.report.score);
  });

  test('generated levels respect color counts and capacity', () {
    for (var seed = 0; seed < 5; seed++) {
      final g = LevelGenerator().generate(const GeneratorParams(colors: 7), seed)!;
      expect(g.board.colorCounts.length, 7);
      expect(g.board.colorCounts.values.every((n) => n == 4), isTrue);
      expect(g.board.bottles.where((b) => b.isEmpty).length, 2);
      expect(replayWins(g.board, g.solution), isTrue);
    }
  });

  test('PRNG sequence is stable (protects the level pack and Daily)', () {
    final a = SeededRandom(7);
    final b = SeededRandom(7);
    for (var i = 0; i < 100; i++) {
      expect(a.nextUint32(), b.nextUint32());
    }
    expect(stableHash('2026-12-15'), stableHash('2026-12-15'));
    expect(stableHash('a'), isNot(stableHash('b')));
  });
}
