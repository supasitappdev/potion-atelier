import 'board.dart';

enum SolveStatus {
  solved,

  /// Search space exhausted: proven unsolvable from this state.
  unsolvable,

  /// Hit the node budget. Not proof of anything; the generator discards it.
  timeout,
}

class SolveResult {
  const SolveResult(this.status, this.moves, this.nodesExpanded);

  final SolveStatus status;

  /// Moves from the start state to a win (empty unless [status] is solved).
  final List<Move> moves;
  final int nodesExpanded;

  bool get isSolved => status == SolveStatus.solved;
}

class _Node {
  _Node(this.board, this.parent, this.move, this.g, this.f);
  final Board board;
  final _Node? parent;
  final Move? move;
  final int g;
  final int f;
}

/// Solver for the water-sort rules in [Board].
///
/// * [solve] is a weighted best-first (A*-style) search with a visited set of
///   canonical states. It finds a solution quickly but not always the shortest.
/// * [shortest] is a breadth-first search. Its length is only reported as the
///   minimum when the search finishes inside the budget.
///
/// Both use the real state, including Mystery layers, so hints and level
/// verification always match what the board will really do.
class Solver {
  const Solver({this.maxNodes = 200000, this.weight = 2});

  final int maxNodes;
  final int weight;

  SolveResult solve(Board start) {
    if (start.isSolved) return const SolveResult(SolveStatus.solved, [], 0);
    final open = _Heap();
    final seen = <String>{start.canonicalKey()};
    open.push(_Node(start.copy(), null, null, 0, weight * heuristic(start)));
    var expanded = 0;
    while (open.isNotEmpty) {
      final node = open.pop();
      if (++expanded > maxNodes) {
        return SolveResult(SolveStatus.timeout, const [], expanded);
      }
      for (final m in usefulMoves(node.board)) {
        final next = node.board.copy();
        next.pour(m.from, m.to);
        final key = next.canonicalKey();
        if (!seen.add(key)) continue;
        final child =
            _Node(next, node, m, node.g + 1, node.g + 1 + weight * heuristic(next));
        if (next.isSolved) {
          return SolveResult(SolveStatus.solved, _path(child), expanded);
        }
        open.push(child);
      }
    }
    return SolveResult(SolveStatus.unsolvable, const [], expanded);
  }

  SolveResult shortest(Board start) {
    if (start.isSolved) return const SolveResult(SolveStatus.solved, [], 0);
    var frontier = <_Node>[_Node(start.copy(), null, null, 0, 0)];
    final seen = <String>{start.canonicalKey()};
    var expanded = 0;
    while (frontier.isNotEmpty) {
      final nextFrontier = <_Node>[];
      for (final node in frontier) {
        if (++expanded > maxNodes) {
          return SolveResult(SolveStatus.timeout, const [], expanded);
        }
        for (final m in usefulMoves(node.board)) {
          final next = node.board.copy();
          next.pour(m.from, m.to);
          if (!seen.add(next.canonicalKey())) continue;
          final child = _Node(next, node, m, node.g + 1, 0);
          if (next.isSolved) {
            return SolveResult(SolveStatus.solved, _path(child), expanded);
          }
          nextFrontier.add(child);
        }
      }
      frontier = nextFrontier;
    }
    return SolveResult(SolveStatus.unsolvable, const [], expanded);
  }

  /// Legal moves minus the ones that can never help:
  /// pouring out of a finished bottle, pouring a single-color bottle into an
  /// empty one, and duplicate pours into several empty bottles.
  static List<Move> usefulMoves(Board b) {
    final out = <Move>[];
    for (var f = 0; f < b.bottleCount; f++) {
      if (b.isEmpty(f) || b.isComplete(f)) continue;
      final uniform = b.topRunLength(f) == b.bottles[f].length;
      var triedEmpty = false;
      for (var t = 0; t < b.bottleCount; t++) {
        if (t == f) continue;
        final n = b.pourAmount(f, t);
        if (n == 0) continue;
        if (b.isEmpty(t)) {
          if (uniform || triedEmpty) continue;
          triedEmpty = true;
        }
        out.add(Move(f, t, n));
      }
    }
    return out;
  }

  /// Admissible-ish estimate: extra color segments on the board.
  static int heuristic(Board b) {
    var segments = 0;
    final colors = <int>{};
    for (var i = 0; i < b.bottleCount; i++) {
      final bottle = b.bottles[i];
      for (var k = 0; k < bottle.length; k++) {
        colors.add(bottle[k]);
        if (k == 0 || bottle[k] != bottle[k - 1]) segments++;
      }
    }
    return segments - colors.length;
  }

  static List<Move> _path(_Node end) {
    final out = <Move>[];
    _Node? n = end;
    while (n != null && n.move != null) {
      out.add(n.move!);
      n = n.parent;
    }
    return out.reversed.toList();
  }
}

/// Minimal binary min-heap on f, ties broken by insertion order.
class _Heap {
  final _items = <_Node>[];
  final _order = <int>[];
  var _counter = 0;

  bool get isNotEmpty => _items.isNotEmpty;

  bool _less(int a, int b) =>
      _items[a].f < _items[b].f ||
      (_items[a].f == _items[b].f && _order[a] < _order[b]);

  void _swap(int a, int b) {
    final t = _items[a];
    _items[a] = _items[b];
    _items[b] = t;
    final o = _order[a];
    _order[a] = _order[b];
    _order[b] = o;
  }

  void push(_Node n) {
    _items.add(n);
    _order.add(_counter++);
    var i = _items.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (!_less(i, p)) break;
      _swap(i, p);
      i = p;
    }
  }

  _Node pop() {
    final top = _items.first;
    final last = _items.removeLast();
    final lastOrder = _order.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      _order[0] = lastOrder;
      var i = 0;
      while (true) {
        final l = 2 * i + 1;
        final r = l + 1;
        var m = i;
        if (l < _items.length && _less(l, m)) m = l;
        if (r < _items.length && _less(r, m)) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }
}
