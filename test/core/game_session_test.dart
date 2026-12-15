import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/game_session.dart';
import 'package:potion_atelier/core/solver.dart';

import '../helpers.dart';

GameSession newSession() =>
    GameSession(level: easyLevel(), mode: GameMode.adventure, attemptId: 'a1');

void playToWin(GameSession s) {
  final r = const Solver().solve(s.board);
  for (final m in r.moves) {
    s.tap(m.from);
    s.tap(m.to);
    s.inputLocked = s.isWon; // the UI unlocks after each animation
  }
}

void main() {
  test('tap selects, tapping again cancels', () {
    final s = newSession();
    expect(s.tap(0), isA<Selected>());
    expect(s.selected, 0);
    expect(s.tap(0), isA<Deselected>());
    expect(s.selected, isNull);
  });

  test('tapping an empty bottle first does nothing', () {
    final s = newSession();
    expect(s.tap(2), isA<Ignored>());
    expect(s.selected, isNull);
  });

  test('legal pour commits once and counts one move', () {
    final s = newSession();
    s.tap(0);
    final out = s.tap(2);
    expect(out, isA<Poured>());
    expect(s.moveCount, 1);
    expect(s.board.bottles[2], [1]);
    expect((out as Poured).before.bottles[2], isEmpty);
  });

  test('illegal pour changes nothing and costs no move', () {
    final s = GameSession(
      level: testLevel([
        [0, 1],
        [0, 0, 0, 1],
        [1, 1],
        [],
      ]),
      mode: GameMode.adventure,
      attemptId: 'x',
    );
    final before = s.board.exactKey();
    s.tap(0);
    final out = s.tap(1); // full target
    expect(out, isA<IllegalPour>());
    expect(s.board.exactKey(), before);
    expect(s.moveCount, 0);
  });

  test('rapid taps are ignored while a pour animation has input locked', () {
    final s = newSession();
    s.tap(0);
    s.tap(2);
    s.inputLocked = true; // as BoardView does during the animation
    expect(s.tap(1), isA<Ignored>());
    expect(s.tap(3), isA<Ignored>());
    expect(s.moveCount, 1);
    s.inputLocked = false;
    expect(s.tap(1), isA<Selected>());
  });

  test('undo restores the board and the move count', () {
    final s = newSession();
    final start = s.board.exactKey();
    s.tap(0);
    s.tap(2);
    expect(s.undo(), isTrue);
    expect(s.board.exactKey(), start);
    expect(s.moveCount, 0);
    expect(s.undo(), isFalse);
  });

  test('win fires exactly once and undo is disabled after it', () {
    final s = newSession();
    var wins = 0;
    final r = const Solver().solve(s.board);
    for (final m in r.moves) {
      s.tap(m.from);
      final out = s.tap(m.to);
      if (out is Poured && out.won) wins++;
      if (!s.isWon) s.inputLocked = false;
    }
    expect(s.isWon, isTrue);
    expect(wins, 1);
    expect(s.canUndo, isFalse);
    expect(s.undo(), isFalse);
    expect(s.tap(0), isA<Ignored>());
  });

  test('extra bottle: one per attempt, kept through undo and restart', () {
    final s = newSession();
    s.tap(0);
    s.tap(2);
    expect(s.addExtraBottle(), isTrue);
    expect(s.board.bottleCount, 5);
    expect(s.addExtraBottle(), isFalse, reason: 'limit 1 per attempt');
    s.undo();
    expect(s.board.bottleCount, 5, reason: 'undo does not refund the bottle');
    s.restart();
    expect(s.board.bottleCount, 5, reason: 'restart does not refund items');
    expect(s.moveCount, 0);
  });

  test('restore replays saved moves and extra bottles', () {
    final s = newSession();
    s.addExtraBottle();
    s.tap(0);
    s.tap(4);
    s.tap(1);
    s.tap(2);
    final restored = GameSession.restore(
      level: easyLevel(),
      mode: GameMode.adventure,
      attemptId: 'a1',
      moves: s.moves,
      extraBottlesUsed: s.extraBottlesUsed,
    );
    expect(restored.board.exactKey(), s.board.exactKey());
    expect(restored.moveCount, 2);
  });

  test('restore drops moves that no longer replay (corrupt save)', () {
    final restored = GameSession.restore(
      level: easyLevel(),
      mode: GameMode.adventure,
      attemptId: 'a1',
      moves: const [Move(0, 2), Move(2, 2), Move(1, 3)],
      extraBottlesUsed: 0,
    );
    expect(restored.moveCount, 1);
  });

  test('hint returns a legal first move, and reports a stuck board', () {
    final s = newSession();
    final h = s.hint();
    expect(h.status, SolveStatus.solved);
    expect(s.board.canPour(h.move!.from, h.move!.to), isTrue);

    final stuck = GameSession(
      level: testLevel([
        [0, 1, 0, 1],
        [1, 0, 1, 0],
      ]),
      mode: GameMode.adventure,
      attemptId: 's',
    );
    final sh = stuck.hint();
    expect(sh.move, isNull);
    expect(sh.status, SolveStatus.unsolvable);
  });

  test('a full game can be played to the win', () {
    final s = newSession();
    playToWin(s);
    expect(s.isWon, isTrue);
  });
}
