import 'board.dart';
import 'rng.dart';
import 'solver.dart';

/// Inputs for one generated level.
class GeneratorParams {
  const GeneratorParams({
    required this.colors,
    this.emptyBottles = 2,
    this.capacity = defaultCapacity,
    this.hiddenPerBottle = 0,
  });

  final int colors;
  final int emptyBottles;
  final int capacity;

  /// Mystery layers hidden under the top of each filled bottle.
  final int hiddenPerBottle;
}

/// Difficulty measurements for a candidate.
class DifficultyReport {
  const DifficultyReport({
    required this.colors,
    required this.emptyBottles,
    required this.layerSwitches,
    required this.solutionMoves,
    required this.minMoves,
    required this.deadEndRate,
    required this.hiddenLayers,
    required this.score,
  });

  final int colors;
  final int emptyBottles;
  final int layerSwitches;
  final int solutionMoves;
  final int? minMoves;

  /// Share of random playouts that got stuck before winning (0..1).
  final double deadEndRate;
  final int hiddenLayers;

  /// Combined score, 1..10.
  final double score;
}

class GeneratedLevel {
  const GeneratedLevel(this.board, this.seed, this.solution, this.report);
  final Board board;
  final int seed;
  final List<Move> solution;
  final DifficultyReport report;
}

/// Seeded level generator: candidate -> rule checks -> solver -> difficulty.
/// The same seed and params always give the same level.
class LevelGenerator {
  LevelGenerator({
    this.solver = const Solver(maxNodes: 60000),
    this.shortestSolver = const Solver(maxNodes: 30000),
    this.playouts = 24,
  });

  final Solver solver;
  final Solver shortestSolver;
  final int playouts;

  /// Builds a candidate board from [seed]. It is not checked for solvability.
  Board candidate(GeneratorParams p, int seed) {
    final rng = SeededRandom(seed);
    final units = <int>[
      for (var c = 0; c < p.colors; c++)
        for (var k = 0; k < p.capacity; k++) c,
    ];
    rng.shuffle(units);
    final bottles = <List<int>>[
      for (var i = 0; i < p.colors; i++)
        units.sublist(i * p.capacity, (i + 1) * p.capacity),
      for (var i = 0; i < p.emptyBottles; i++) <int>[],
    ];
    final hidden = <List<bool>>[
      for (final b in bottles)
        [
          for (var k = 0; k < b.length; k++)
            k < b.length - 1 && k >= b.length - 1 - p.hiddenPerBottle,
        ],
    ];
    return Board(bottles: bottles, hidden: hidden, capacity: p.capacity);
  }

  /// Rejects boards that are trivially boring: a bottle already finished, or
  /// a bottle that is almost one color.
  bool passesRuleChecks(Board b, GeneratorParams p) {
    final counts = b.colorCounts;
    if (counts.length != p.colors) return false;
    if (counts.values.any((n) => n != p.capacity)) return false;
    for (var i = 0; i < b.bottleCount; i++) {
      final bottle = b.bottles[i];
      if (bottle.isEmpty) continue;
      if (b.isComplete(i)) return false;
      // Three or more of one color at the bottom makes the bottle "almost done".
      final first = bottle.first;
      var same = 0;
      for (final c in bottle) {
        if (c == first) same++;
      }
      if (same >= p.capacity - 1 && bottle.length == p.capacity) return false;
    }
    return true;
  }

  /// Tries seeds starting at [seed] until one passes every check, or gives
  /// up after [maxAttempts]. Timeouts are discarded, never called unsolvable.
  GeneratedLevel? generate(GeneratorParams p, int seed, {int maxAttempts = 40}) {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final s = stableHash('$seed:$attempt');
      final board = candidate(p, s);
      if (!passesRuleChecks(board, p)) continue;
      final result = solver.solve(board);
      if (!result.isSolved) continue;
      final report = measure(board, result.moves, s);
      return GeneratedLevel(board, s, result.moves, report);
    }
    return null;
  }

  DifficultyReport measure(Board board, List<Move> solution, int seed) {
    var switches = 0;
    for (final b in board.bottles) {
      for (var k = 1; k < b.length; k++) {
        if (b[k] != b[k - 1]) switches++;
      }
    }
    final shortest = shortestSolver.shortest(board);
    final minMoves = shortest.isSolved ? shortest.moves.length : null;
    final deadEnd = deadEndRate(board, seed);
    final colors = board.colors.length;
    final empties = board.bottles.where((b) => b.isEmpty).length;
    final moves = minMoves ?? solution.length;
    final hiddenLayers = board.hiddenCount;
    // Weighted blend; tuned so 3 colors ~1.5-2.5 and 10 colors with
    // Mystery ~9-10. See docs/TECHNICAL_DESIGN.md.
    var score = 0.35 * colors +
        0.05 * switches +
        0.03 * moves +
        2.5 * deadEnd +
        0.05 * hiddenLayers +
        0.6 * (board.capacity - defaultCapacity) -
        0.8 * (empties - 2) -
        0.6;
    score = score.clamp(1.0, 10.0);
    return DifficultyReport(
      colors: colors,
      emptyBottles: empties,
      layerSwitches: switches,
      solutionMoves: solution.length,
      minMoves: minMoves,
      deadEndRate: deadEnd,
      hiddenLayers: hiddenLayers,
      score: double.parse(score.toStringAsFixed(2)),
    );
  }

  /// Random playouts that never revisit a state. A playout that runs out of
  /// new moves before winning counts as a dead end.
  double deadEndRate(Board board, int seed) {
    final rng = SeededRandom(seed ^ 0x5bd1e995);
    var dead = 0;
    for (var p = 0; p < playouts; p++) {
      final b = board.copy();
      final seen = <String>{b.canonicalKey()};
      var steps = 0;
      while (!b.isSolved && steps < 400) {
        final moves = Solver.usefulMoves(b).where((m) {
          final n = b.copy()..pour(m.from, m.to);
          return !seen.contains(n.canonicalKey());
        }).toList();
        if (moves.isEmpty) {
          dead++;
          break;
        }
        final m = moves[rng.nextInt(moves.length)];
        b.pour(m.from, m.to);
        seen.add(b.canonicalKey());
        steps++;
      }
    }
    return dead / playouts;
  }
}
