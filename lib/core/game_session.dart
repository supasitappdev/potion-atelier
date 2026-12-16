import 'board.dart';
import 'level.dart';
import 'solver.dart';

/// Result of a tap, for the UI to animate and give feedback.
sealed class TapOutcome {
  const TapOutcome();
}

class Selected extends TapOutcome {
  const Selected(this.index);
  final int index;
}

class Deselected extends TapOutcome {
  const Deselected();
}

class Ignored extends TapOutcome {
  const Ignored();
}

class IllegalPour extends TapOutcome {
  const IllegalPour(this.from, this.to, this.error);
  final int from;
  final int to;
  final PourError error;
}

class Poured extends TapOutcome {
  const Poured(this.move, this.before, this.after, {required this.won});
  final Move move;
  final Board before;
  final Board after;
  final bool won;
}

enum GameMode { adventure, daily }

/// One attempt at one level. Pure logic: the state is committed the moment a
/// pour is accepted, so pausing the app mid-animation can never lose liquid.
/// The UI only animates from [Poured.before] to [Poured.after].
class GameSession {
  GameSession({
    required this.level,
    required this.mode,
    required this.attemptId,
    this.maxExtraBottles = 1,
  })  : _initial = level.toBoard(),
        board = level.toBoard();

  /// Rebuilds a saved attempt by replaying its moves from the start state.
  /// Anything that does not replay cleanly is dropped (save recovery).
  factory GameSession.restore({
    required LevelDef level,
    required GameMode mode,
    required String attemptId,
    required List<Move> moves,
    required int extraBottlesUsed,
    int maxExtraBottles = 1,
  }) {
    final s = GameSession(
      level: level,
      mode: mode,
      attemptId: attemptId,
      maxExtraBottles: maxExtraBottles,
    );
    for (var i = 0; i < extraBottlesUsed && i < maxExtraBottles; i++) {
      s.addExtraBottle();
    }
    for (final m in moves) {
      if (s.board.isSolved) break;
      final before = s.board.copy();
      final done = s.board.pour(m.from, m.to);
      if (done == null) break;
      s._history.add(_Step(before, done));
    }
    s._won = s.board.isSolved;
    return s;
  }

  final LevelDef level;
  final GameMode mode;
  final String attemptId;
  final int maxExtraBottles;

  final Board _initial;
  Board board;
  final List<_Step> _history = [];
  int? selected;
  int extraBottlesUsed = 0;
  int hintsUsed = 0;
  bool _won = false;

  /// Input is locked while a pour animates and after the win.
  bool inputLocked = false;

  bool get isWon => _won;
  int get moveCount => _history.length;
  bool get canUndo => _history.isNotEmpty && !_won;
  bool get canAddExtraBottle => extraBottlesUsed < maxExtraBottles && !_won;
  List<Move> get moves => [for (final s in _history) s.move];

  /// Handles a tap on bottle [index] following the GDD rules: first tap
  /// selects a non-empty bottle, tapping it again cancels, tapping another
  /// bottle pours if legal.
  TapOutcome tap(int index) {
    if (_won || inputLocked) return const Ignored();
    if (index < 0 || index >= board.bottleCount) return const Ignored();
    final sel = selected;
    if (sel == null) {
      if (board.isEmpty(index)) return const Ignored();
      selected = index;
      return Selected(index);
    }
    if (sel == index) {
      selected = null;
      return const Deselected();
    }
    final error = board.validate(sel, index);
    if (error != null) {
      // Illegal pour: no board change, no move counted; just drop the
      // selection so the player can start over.
      selected = null;
      return IllegalPour(sel, index, error);
    }
    final before = board.copy();
    final move = board.pour(sel, index)!;
    _history.add(_Step(before, move));
    selected = null;
    final won = board.isSolved && !_won;
    if (won) {
      _won = true;
      inputLocked = true;
    }
    return Poured(move, before, board.copy(), won: won);
  }

  /// Unlimited free undo; disabled after the win so rewards can't be farmed.
  bool undo() {
    if (!canUndo || inputLocked) return false;
    final step = _history.removeLast();
    board = step.before;
    selected = null;
    return true;
  }

  /// Back to the level start. Boosters already used stay used (the extra
  /// bottle stays on the board), per the GDD.
  void restart() {
    board = _initial.copy();
    for (var i = 0; i < extraBottlesUsed; i++) {
      board.addEmptyBottle();
    }
    _history.clear();
    selected = null;
    _won = false;
    inputLocked = false;
  }

  /// Adds the Extra Bottle to the current board and to every undo snapshot,
  /// so undo can never take it away.
  bool addExtraBottle() {
    if (!canAddExtraBottle) return false;
    extraBottlesUsed++;
    board.addEmptyBottle();
    for (final s in _history) {
      s.before.addEmptyBottle();
    }
    return true;
  }

  /// Next move from the solver, or null if none was found. A null result
  /// with [SolveStatus.unsolvable] means the player should undo or restart.
  ({Move? move, SolveStatus status}) hint({Solver solver = const Solver(maxNodes: 80000)}) {
    final r = solver.solve(board);
    if (r.isSolved && r.moves.isNotEmpty) {
      return (move: r.moves.first, status: SolveStatus.solved);
    }
    return (move: null, status: r.status);
  }
}

class _Step {
  _Step(this.before, this.move);
  final Board before;
  final Move move;
}
