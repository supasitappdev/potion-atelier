import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app_controller.dart';
import 'core/level.dart';
import 'services/ads_service.dart';
import 'services/analytics_service.dart';
import 'services/billing_service.dart';
import 'services/save_repository.dart';
import 'ui/screens/home_screen.dart';
import 'ui/widgets/common.dart';

/// `--dart-define=FAKE_SERVICES=true` runs with fake ads and store (no SDKs).
const fakeServices = bool.fromEnvironment('FAKE_SERVICES');

Future<LevelPack> loadLevelPack() async {
  final text = await rootBundle.loadString('assets/levels/levels_v1.json');
  return compute((String t) => LevelPack.fromJson(jsonDecode(t) as Map<String, dynamic>), text);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final dir = await getApplicationSupportDirectory();
  final controller = AppController(
    saveRepository: FileSaveRepository(dir),
    ads: fakeServices ? FakeAdsService() : AdMobAdsService(),
    billing: fakeServices ? FakeBillingService() : StoreBillingService(),
    analytics: DebugAnalyticsService(),
    loadPack: loadLevelPack,
  );
  runApp(PotionAtelierApp(controller: controller));
  await controller.init();
}

class PotionAtelierApp extends StatelessWidget {
  const PotionAtelierApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: MaterialApp(
        title: 'Potion Atelier',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.ready
              ? const HomeScreen()
              : const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
      ),
    );
  }
}
