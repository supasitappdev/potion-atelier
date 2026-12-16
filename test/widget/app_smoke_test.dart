import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:potion_atelier/app/app_controller.dart';
import 'package:potion_atelier/main.dart';
import 'package:potion_atelier/services/ads_service.dart';
import 'package:potion_atelier/services/analytics_service.dart';
import 'package:potion_atelier/services/billing_service.dart';
import 'package:potion_atelier/services/save_repository.dart';
import 'package:potion_atelier/ui/widgets/board_view.dart';

import '../helpers.dart';

void main() {
  Future<AppController> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final c = AppController(
      saveRepository: MemorySaveRepository(),
      ads: FakeAdsService(),
      billing: FakeBillingService(),
      analytics: DebugAnalyticsService(),
      loadPack: () async => testPack(),
    );
    await tester.pumpWidget(PotionAtelierApp(controller: c));
    await c.init();
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets('home shows the main entry points', (tester) async {
    await pumpApp(tester);
    expect(find.bySemanticsLabel('Potion Atelier'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Grimoire'), findsOneWidget);
    expect(find.text('Shop'), findsOneWidget);
  });

  testWidgets('play a level by tapping bottles', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardView), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);

    // Tap bottle 0 then bottle 2 (empty) using the board layout.
    final box = tester.getRect(find.byType(BoardView));
    Offset centerOf(int i) {
      final w = box.width / 4;
      return Offset(box.left + w * (i + 0.5), box.center.dy);
    }

    await tester.tapAt(centerOf(0));
    await tester.pump();
    await tester.tapAt(centerOf(2));
    await tester.pumpAndSettle();
    expect(app.save.attempt?.moves.length, 1);
    expect(find.textContaining('Moves 1'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Moves 0'), findsOneWidget);
  });

  testWidgets('shop, grimoire and settings open', (tester) async {
    await pumpApp(tester);
    for (final name in ['Shop', 'Grimoire', 'Settings']) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('tester code in Settings unlocks every level', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tester code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'POTION300');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(app.isUnlocked(app.adventureCount), isTrue);
    expect(find.text('All Adventure levels unlocked.'), findsOneWidget);
  });
}
