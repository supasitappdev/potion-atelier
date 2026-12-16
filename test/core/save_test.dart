import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_atelier/core/board.dart';
import 'package:potion_atelier/core/save_data.dart';
import 'package:potion_atelier/services/save_repository.dart';

void main() {
  test('round trip keeps every field', () {
    final s = SaveData()
      ..gold = 999
      ..currentLevel = 42
      ..streak = 3
      ..selectedSkin = 'rose'
      ..attempt = ActiveAttempt(
        levelId: 'adv_042',
        mode: 'adventure',
        attemptId: 'a',
        moves: const [Move(0, 1)],
        extraBottlesUsed: 1,
        board: Board(bottles: [
          [0],
          [],
        ]),
      );
    s.completedLevels.add('adv_001');
    s.claimedRewardIds.add('clear:adv_001');
    s.entitlements.add('remove_ads');
    s.settings.reduceMotion = true;
    final back = SaveData.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.toJson(), s.toJson());
    expect(back.adsRemoved, isTrue);
  });

  test('migrates a v1 save', () {
    final s = SaveData.fromJson({
      'version': 1,
      'gold': 500,
      'currentLevel': 7,
      'boosters': 2,
      'completedLevels': ['adv_001'],
    });
    expect(s.version, saveSchemaVersion);
    expect(s.gold, 500);
    expect(s.inventory['hint'], 2);
    expect(s.ownedThemes, contains('atelier'));
    expect(s.ownedSkins, contains('classic'));
  });

  group('FileSaveRepository', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('pa_save'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('missing file gives a fresh save', () async {
      final repo = FileSaveRepository(dir);
      final s = await repo.load();
      expect(s.gold, 200);
      expect(repo.recoveredFromCorruption, isFalse);
    });

    test('writes atomically and keeps a backup', () async {
      final repo = FileSaveRepository(dir);
      await repo.save(SaveData()..gold = 1);
      await repo.save(SaveData()..gold = 2);
      expect(File('${dir.path}/save.json.tmp').existsSync(), isFalse);
      expect(File('${dir.path}/save.json.bak').existsSync(), isTrue);
      expect((await repo.load()).gold, 2);
    });

    test('corrupt main file falls back to the backup', () async {
      final repo = FileSaveRepository(dir);
      await repo.save(SaveData()..gold = 111);
      await repo.save(SaveData()..gold = 222);
      File('${dir.path}/save.json').writeAsStringSync('{"gold": 3, broken');
      final s = await repo.load();
      expect(s.gold, 111);
      expect(repo.recoveredFromCorruption, isTrue);
    });

    test('everything corrupt gives a fresh save instead of a crash', () async {
      File('${dir.path}/save.json').writeAsStringSync('garbage');
      File('${dir.path}/save.json.bak').writeAsStringSync('[1,2');
      final repo = FileSaveRepository(dir);
      expect((await repo.load()).gold, 200);
    });

    test('many quick saves end with the last state', () async {
      final repo = FileSaveRepository(dir);
      await Future.wait([for (var i = 0; i < 20; i++) repo.save(SaveData()..gold = i)]);
      expect((await repo.load()).gold, 19);
    });
  });
}
