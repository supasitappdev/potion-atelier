import 'package:potion_atelier/core/board.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pour rules', () {
    test('pours the top run into an empty bottle', () {
      final b = Board(bottles: [
        [0, 1, 1],
        [],
      ]);
      final m = b.pour(0, 1);
      expect(m, isNotNull);
      expect(m!.count, 2);
      expect(b.bottles[0], [0]);
      expect(b.bottles[1], [1, 1]);
    });

    test('partial pour when the target has less space than the run', () {
      final b = Board(bottles: [
        [1, 1, 1],
        [0, 0, 1],
      ]);
      expect(b.pour(0, 1)!.count, 1);
      expect(b.bottles[0], [1, 1]);
      expect(b.bottles[1], [0, 0, 1, 1]);
    });

    test('refuses a full target, a color mismatch, the same bottle and an empty source', () {
      final b = Board(bottles: [
        [0, 1],
        [2, 2, 2, 2],
        [0, 0],
        [],
      ]);
      expect(b.validate(0, 1), PourError.targetFull);
      expect(b.validate(0, 2), PourError.colorMismatch);
      expect(b.validate(0, 0), PourError.sameBottle);
      expect(b.validate(3, 0), PourError.sourceEmpty);
      expect(b.validate(0, 9), PourError.badIndex);
      final before = b.exactKey();
      expect(b.pour(0, 2), isNull);
      expect(b.exactKey(), before, reason: 'illegal pour must not change state');
    });

    test('a finished bottle can still be poured out by the rules', () {
      final b = Board(bottles: [
        [3, 3, 3, 3],
        [],
      ]);
      expect(b.isComplete(0), isTrue);
      expect(b.canPour(0, 1), isTrue);
    });

    test('liquid is conserved over many random legal pours', () {
      final b = Board(bottles: [
        [0, 1, 2, 0],
        [1, 2, 0, 1],
        [2, 0, 1, 2],
        [],
        [],
      ]);
      final counts = b.colorCounts;
      for (var i = 0; i < 200; i++) {
        final moves = b.legalMoves();
        if (moves.isEmpty) break;
        final m = moves[(i * 7) % moves.length];
        b.pour(m.from, m.to);
        expect(b.colorCounts, counts);
        for (final bottle in b.bottles) {
          expect(bottle.length, lessThanOrEqualTo(b.capacity));
        }
      }
    });

    test('win when every bottle is empty or full of one color', () {
      expect(
          Board(bottles: [
            [0, 0, 0, 0],
            [1, 1, 1, 1],
            [],
          ]).isSolved,
          isTrue);
      expect(
          Board(bottles: [
            [0, 0, 0],
            [0],
          ]).isSolved,
          isFalse);
    });
  });

  group('mystery layers', () {
    test('top layer is always revealed; layers under it stay hidden', () {
      final b = Board(
        bottles: [
          [0, 1, 2],
          [],
        ],
        hidden: [
          [true, true, true],
          [],
        ],
      );
      expect(b.hidden[0], [true, true, false]);
      b.pour(0, 1);
      expect(b.hidden[0], [true, false], reason: 'new top is revealed');
    });

    test('a run stops at a hidden layer even if it is the same color', () {
      final b = Board(
        bottles: [
          [1, 1, 1],
          [],
        ],
        hidden: [
          [false, true, false],
          [],
        ],
      );
      expect(b.topRunLength(0), 1);
      expect(b.pour(0, 1)!.count, 1);
      expect(b.hidden[0], [false, false]);
      expect(b.topRunLength(0), 2);
    });
  });

  test('canonical key ignores bottle order, exact key does not', () {
    final a = Board(bottles: [
      [0, 1],
      [1],
    ]);
    final b = Board(bottles: [
      [1],
      [0, 1],
    ]);
    expect(a.canonicalKey(), b.canonicalKey());
    expect(a.exactKey(), isNot(b.exactKey()));
  });

  test('json round trip', () {
    final b = Board(bottles: [
      [0, 1, 2],
      [],
    ], hidden: [
      [true, false, false],
      [],
    ]);
    final c = Board.fromJson(b.toJson());
    expect(c.exactKey(), b.exactKey());
  });
}
