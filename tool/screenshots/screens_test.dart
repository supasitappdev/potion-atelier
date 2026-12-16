// Renders every main screen with the real art into tool/screenshots/out/.
// Not part of the test suite. Run:
//   flutter test tool/screenshots/screens_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:potion_atelier/app/app_controller.dart';
import 'package:potion_atelier/core/catalog.dart';
import 'package:potion_atelier/core/level.dart';
import 'package:potion_atelier/main.dart';
import 'package:potion_atelier/services/ads_service.dart';
import 'package:potion_atelier/services/analytics_service.dart';
import 'package:potion_atelier/services/billing_service.dart';
import 'package:potion_atelier/services/save_repository.dart';
import 'package:potion_atelier/ui/art/art.dart';
import 'package:potion_atelier/ui/painters/skins.dart';

Future<void> _fonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final f in [
    'Roboto-Regular',
    'Roboto-Medium',
    'Roboto-Bold',
    'Roboto-Black',
  ]) {
    roboto.addFont(
      Future.value(ByteData.sublistView(File('$dir/$f.ttf').readAsBytesSync())),
    );
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File('$dir/MaterialIcons-Regular.otf').readAsBytesSync(),
        ),
      ),
    );
  await icons.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    await tester.pump(const Duration(milliseconds: 50));
    final images = find.byType(Image).evaluate().toList();
    await tester.runAsync(() async {
      for (final e in images) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late LevelPack pack;

  setUpAll(() async {
    await _fonts();
    pack = LevelPack.fromJson(
      jsonDecode(File('assets/levels/levels_v1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  Future<AppController> pumpApp(
    WidgetTester tester, {
    void Function(AppController)? setup,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final c = AppController(
      saveRepository: MemorySaveRepository(),
      ads: FakeAdsService(),
      billing: FakeBillingService(),
      analytics: DebugAnalyticsService(),
      loadPack: () async => pack,
    );
    await tester.pumpWidget(PotionAtelierApp(controller: c));
    await tester.runAsync(() async {
      await c.init();
      for (final s in Catalog.skins) {
        await SpriteCache.load(BottleStyle.of(s.id).spriteAsset);
      }
    });
    setup?.call(c);
    c.updateSettings((_) {});
    await tester.pumpAndSettle();
    await _settle(tester);
    return c;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await _settle(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('out/$name.png'),
    );
  }

  void progress(AppController c) {
    for (var n = 1; n <= 27; n++) {
      c.save.completedLevels.add('adv_${n.toString().padLeft(3, '0')}');
    }
    c.save.currentLevel = 28;
    c.save.gold = 1840;
    c.save.unlockedPotions.addAll([
      'rose_whisper',
      'forest_dew',
      'ember_tea',
      'moonlight_elixir',
    ]);
  }

  testWidgets('home', (tester) async {
    await pumpApp(tester, setup: progress);
    await shot(tester, '01_home');
  });

  testWidgets('map', (tester) async {
    await pumpApp(tester, setup: progress);
    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    await shot(tester, '02_map');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await shot(tester, '03_map_seam');
  });

  testWidgets('map fresh', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Adventure'));
    await tester.pumpAndSettle();
    await shot(tester, '02b_map_fresh');
  });

  testWidgets('game', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await shot(tester, '04_level1');
  });

  for (final skin in ['royal', 'celestial_comet', 'rose']) {
    testWidgets('game $skin', (tester) async {
      await pumpApp(
        tester,
        setup: (c) {
          progress(c);
          c.save.ownedSkins.add(skin);
          c.save.selectedSkin = skin;
          c.save.ownedThemes.add(skin == 'rose' ? 'moonlit' : 'forest');
          c.save.selectedTheme = skin == 'rose' ? 'moonlit' : 'forest';
        },
      );
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      // Select the first bottle to show the lift.
      final box = tester.getRect(find.byType(CustomPaint).last);
      await tester.tapAt(
        Offset(box.left + box.width / 8, box.top + box.height * 0.25),
      );
      await tester.pump();
      await shot(tester, '05_game_$skin');
      if (skin != 'royal') return;
      // Pour into the first empty bottle and catch it mid-pour.
      final emptyX = box.left + box.width * (1.5 / 3);
      await tester.tapAt(Offset(emptyX, box.top + box.height * 0.72));
      await tester.pump(const Duration(milliseconds: 360));
      await shot(tester, '05_game_pouring');
    });
  }

  // Taller 5 and 6 layer bottles.
  for (final n in [41, 55, 102, 177, 252]) {
    testWidgets('game level $n', (tester) async {
      await pumpApp(tester, setup: (c) => c.save.currentLevel = n);
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      await shot(tester, '06_layers_level$n');
    });
  }

  testWidgets('shop', (tester) async {
    await pumpApp(tester, setup: progress);
    await tester.tap(find.text('Shop'));
    await tester.pumpAndSettle();
    await shot(tester, '06_shop_bottles');
    await tester.tap(find.text('Scenes'));
    await tester.pumpAndSettle();
    await shot(tester, '07_shop_scenes');
    await tester.tap(find.text('Boosters'));
    await tester.pumpAndSettle();
    await shot(tester, '08_shop_boosters');
    await tester.tap(find.text('Offers'));
    await tester.pumpAndSettle();
    await shot(tester, '09_shop_offers');
  });

  testWidgets('grimoire', (tester) async {
    await pumpApp(tester, setup: progress);
    await tester.tap(find.text('Grimoire'));
    await tester.pumpAndSettle();
    await shot(tester, '10_grimoire');
    await tester.tap(find.text('Rose Whisper'));
    await tester.pumpAndSettle();
    await shot(tester, '11_grimoire_detail');
  });

  testWidgets('settings', (tester) async {
    await pumpApp(tester, setup: progress);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await shot(tester, '12_settings');
  });
}
