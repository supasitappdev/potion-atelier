import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/level.dart';

LevelDef testLevel(
  List<List<int>> bottles, {
  String id = 'adv_001',
  int number = 1,
  bool hard = false,
  List<List<bool>>? hidden,
}) {
  final b = Board(bottles: bottles, hidden: hidden);
  return LevelDef(
    levelId: id,
    number: number,
    seed: 1,
    rulesVersion: rulesVersion,
    capacity: 4,
    bottles: b.bottles,
    hiddenMask: b.hidden,
    chapterId: 'awakening',
    difficulty: 1,
    hard: hard,
    solutionMoves: 0,
    minMoves: null,
    verified: true,
  );
}

/// Two colors, two empties: solvable in a few pours.
LevelDef easyLevel({String id = 'adv_001', int number = 1, bool hard = false}) => testLevel(
      [
        [0, 1, 0, 1],
        [1, 0, 1, 0],
        [],
        [],
      ],
      id: id,
      number: number,
      hard: hard,
    );

LevelPack testPack({int adventure = 12}) => LevelPack(
      packVersion: 1,
      rulesVersion: rulesVersion,
      adventure: [
        for (var i = 1; i <= adventure; i++)
          easyLevel(id: 'adv_${i.toString().padLeft(3, '0')}', number: i, hard: i % 5 == 0),
      ],
      dailyPool: [
        for (var i = 1; i <= 3; i++) easyLevel(id: 'daily_00$i', number: i),
      ],
    );
