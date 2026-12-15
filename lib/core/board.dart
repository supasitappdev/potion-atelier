/// Pure puzzle state and pour rules. No Flutter imports: the solver, the
/// generator tool and the tests all run on the plain Dart VM.
library;

/// Rules version stored with every level and in the Daily seed. Bump it when a
/// rule change could make an existing level play differently.
const int rulesVersion = 1;

/// Standard bottle capacity in V1.
const int defaultCapacity = 4;

/// One pour from bottle [from] to bottle [to] that moved [count] units.
class Move {
  const Move(this.from, this.to, [this.count = 0]);

  final int from;
  final int to;

  /// Units moved. 0 when the move is only a (from, to) suggestion.
  final int count;

  List<int> toJson() => [from, to];

  factory Move.fromJson(List<dynamic> json) =>
      Move(json[0] as int, json[1] as int);

  @override
  bool operator ==(Object other) =>
      other is Move && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);

  @override
  String toString() => 'Move($from->$to${count > 0 ? ' x$count' : ''})';
}

/// Why a pour was refused. The UI uses this for gentle feedback only; an
/// illegal pour never changes the board or the move count.
enum PourError { sameBottle, sourceEmpty, targetFull, colorMismatch, badIndex }

/// A board of bottles. Colors are small ints (see `LiquidColors`), stored
/// bottom to top. [hidden] mirrors [bottles]: `true` marks a Mystery layer
/// that the player cannot see yet. A layer is revealed as soon as it becomes
/// the top layer of its bottle.
class Board {
  Board({
    required List<List<int>> bottles,
    List<List<bool>>? hidden,
    this.capacity = defaultCapacity,
  })  : bottles = [for (final b in bottles) List<int>.of(b)],
        hidden = hidden == null
            ? [for (final b in bottles) List<bool>.filled(b.length, false, growable: true)]
            : [for (final h in hidden) List<bool>.of(h)] {
    if (this.hidden.length != this.bottles.length) {
      throw ArgumentError('hidden mask does not match bottles');
    }
    for (var i = 0; i < this.bottles.length; i++) {
      if (this.bottles[i].length > capacity) {
        throw ArgumentError('bottle $i exceeds capacity');
      }
      if (this.hidden[i].length != this.bottles[i].length) {
        throw ArgumentError('hidden mask row $i does not match');
      }
    }
    _revealTops();
  }

  final int capacity;
  final List<List<int>> bottles;
  final List<List<bool>> hidden;

  int get bottleCount => bottles.length;

  Board copy() => Board(bottles: bottles, hidden: hidden, capacity: capacity);

  bool isEmpty(int i) => bottles[i].isEmpty;
  bool isFull(int i) => bottles[i].length >= capacity;
  int space(int i) => capacity - bottles[i].length;
  int? topColor(int i) => bottles[i].isEmpty ? null : bottles[i].last;

  /// Full bottle of one color: shows a cork and sparkle in the UI.
  bool isComplete(int i) {
    final b = bottles[i];
    if (b.length != capacity) return false;
    final c = b.first;
    for (final x in b) {
      if (x != c) return false;
    }
    return true;
  }

  /// Number of contiguous *visible* units of the top color.
  int topRunLength(int i) {
    final b = bottles[i];
    if (b.isEmpty) return 0;
    final c = b.last;
    var n = 0;
    for (var k = b.length - 1; k >= 0; k--) {
      if (b[k] != c || hidden[i][k]) break;
      n++;
    }
    return n;
  }

  /// Checks the pour rules without changing anything.
  PourError? validate(int from, int to) {
    if (from < 0 || to < 0 || from >= bottleCount || to >= bottleCount) {
      return PourError.badIndex;
    }
    if (from == to) return PourError.sameBottle;
    if (bottles[from].isEmpty) return PourError.sourceEmpty;
    if (isFull(to)) return PourError.targetFull;
    final t = topColor(to);
    if (t != null && t != bottles[from].last) return PourError.colorMismatch;
    return null;
  }

  bool canPour(int from, int to) => validate(from, to) == null;

  /// Units that a legal pour would move.
  int pourAmount(int from, int to) {
    if (!canPour(from, to)) return 0;
    final run = topRunLength(from);
    final s = space(to);
    return run < s ? run : s;
  }

  /// Performs a legal pour in place and returns the move, or null if the pour
  /// is illegal (the board is left untouched).
  Move? pour(int from, int to) {
    final n = pourAmount(from, to);
    if (n == 0) return null;
    final src = bottles[from];
    final color = src.last;
    for (var k = 0; k < n; k++) {
      src.removeLast();
      hidden[from].removeLast();
      bottles[to].add(color);
      hidden[to].add(false);
    }
    _revealTop(from);
    return Move(from, to, n);
  }

  /// Every legal move from this state.
  List<Move> legalMoves() {
    final out = <Move>[];
    for (var f = 0; f < bottleCount; f++) {
      if (bottles[f].isEmpty) continue;
      for (var t = 0; t < bottleCount; t++) {
        final n = pourAmount(f, t);
        if (n > 0) out.add(Move(f, t, n));
      }
    }
    return out;
  }

  /// Win: every bottle is empty or full of a single color.
  bool get isSolved {
    for (var i = 0; i < bottleCount; i++) {
      if (bottles[i].isNotEmpty && !isComplete(i)) return false;
    }
    return true;
  }

  /// Appends an empty bottle (the Extra Bottle booster).
  void addEmptyBottle() {
    bottles.add(<int>[]);
    hidden.add(<bool>[]);
  }

  int get hiddenCount {
    var n = 0;
    for (final row in hidden) {
      for (final h in row) {
        if (h) n++;
      }
    }
    return n;
  }

  /// Distinct colors on the board.
  Set<int> get colors => {for (final b in bottles) ...b};

  /// Total units per color; used to check that nothing is ever lost.
  Map<int, int> get colorCounts {
    final m = <int, int>{};
    for (final b in bottles) {
      for (final c in b) {
        m[c] = (m[c] ?? 0) + 1;
      }
    }
    return m;
  }

  /// Order-independent key: bottles that hold the same thing are equivalent,
  /// so the solver sorts the per-bottle strings.
  String canonicalKey() {
    final parts = <String>[];
    for (var i = 0; i < bottleCount; i++) {
      final sb = StringBuffer();
      for (var k = 0; k < bottles[i].length; k++) {
        sb.write(hidden[i][k] ? '?' : '');
        sb.write(String.fromCharCode(65 + bottles[i][k]));
      }
      parts.add(sb.toString());
    }
    parts.sort();
    return parts.join('|');
  }

  /// Exact key (bottle order matters).
  String exactKey() {
    final parts = <String>[];
    for (var i = 0; i < bottleCount; i++) {
      final sb = StringBuffer();
      for (var k = 0; k < bottles[i].length; k++) {
        sb.write(hidden[i][k] ? '?' : '');
        sb.write(String.fromCharCode(65 + bottles[i][k]));
      }
      parts.add(sb.toString());
    }
    return parts.join('|');
  }

  void _revealTop(int i) {
    if (hidden[i].isNotEmpty) hidden[i][hidden[i].length - 1] = false;
  }

  void _revealTops() {
    for (var i = 0; i < bottleCount; i++) {
      _revealTop(i);
    }
  }

  Map<String, dynamic> toJson() => {
        'capacity': capacity,
        'bottles': bottles,
        'hidden': hidden,
      };

  factory Board.fromJson(Map<String, dynamic> json) => Board(
        capacity: json['capacity'] as int? ?? defaultCapacity,
        bottles: [
          for (final b in json['bottles'] as List) [for (final c in b as List) c as int],
        ],
        hidden: json['hidden'] == null
            ? null
            : [
                for (final h in json['hidden'] as List)
                  [for (final x in h as List) x as bool],
              ],
      );

  @override
  String toString() => exactKey();
}
