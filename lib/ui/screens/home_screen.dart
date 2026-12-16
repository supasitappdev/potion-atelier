import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/game_session.dart';
import '../art/art.dart';
import '../palette.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'grimoire_screen.dart';
import 'level_select_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final AppController _app;

  @override
  void initState() {
    super.initState();
    _app = AppScope.read(context);
    _app.toast.addListener(_onToast);
  }

  @override
  void dispose() {
    _app.toast.removeListener(_onToast);
    super.dispose();
  }

  void _onToast() {
    final app = _app;
    final text = app.toast.value;
    if (text != null && mounted) {
      showToast(context, text);
      app.toast.value = null;
    }
  }

  void _open(Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final resume = app.resumable;
    final next = app.nextAdventureNumber;
    final allDone =
        app.save.completedLevels.where((id) => id.startsWith('adv_')).length >=
        app.adventureCount;
    final dailyDone = app.economy.dailyDoneToday(app.nowUtc);
    return SceneScaffold(
      background: Art.home,
      child: LayoutBuilder(
        builder: (context, c) {
          final roomy = c.maxHeight > 680;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
            child: Column(
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: GoldChip(),
                ),
                Flexible(
                  flex: 5,
                  child: Semantics(
                    header: true,
                    label: 'Potion Atelier',
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: ArtImage(Art.logo),
                    ),
                  ),
                ),
                if (roomy)
                  Flexible(
                    flex: 3,
                    child: ArtImage(
                      Art.mascot(dailyDone ? 'sleeping' : 'waving'),
                    ),
                  ),
                const SizedBox(height: 10),
                if (resume != null)
                  AtelierButton(
                    label: 'Resume',
                    subtitle: resume.mode == GameMode.daily
                        ? 'Daily Ritual'
                        : 'Level ${resume.level.number}',
                    primary: true,
                    iconAsset: Art.icon('play'),
                    onPressed: () => _open(
                      GameScreen(level: resume.level, mode: resume.mode),
                    ),
                  )
                else
                  AtelierButton(
                    label: allDone ? 'All levels brewed!' : 'Play',
                    subtitle: allDone
                        ? 'Replay any level from Adventure'
                        : 'Level $next',
                    primary: true,
                    iconAsset: Art.icon('play'),
                    onPressed: allDone
                        ? () => _open(const LevelSelectScreen())
                        : () => _open(
                            GameScreen(
                              level: app.adventureLevel(next),
                              mode: GameMode.adventure,
                            ),
                          ),
                  ),
                const SizedBox(height: 10),
                AtelierButton(
                  label: 'Adventure',
                  iconAsset: Art.icon('adventure'),
                  onPressed: () => _open(const LevelSelectScreen()),
                ),
                const SizedBox(height: 10),
                AtelierButton(
                  label: 'Daily Ritual',
                  subtitle: !app.dailyUnlocked
                      ? 'Unlocks after level 5'
                      : dailyDone
                      ? 'Done today · streak ${app.save.streak}'
                      : 'New puzzle · +100 Gold · streak ${app.save.streak}',
                  iconAsset: Art.icon('daily'),
                  onPressed: !app.dailyUnlocked || dailyDone
                      ? null
                      : () => _open(
                          GameScreen(
                            level: app.todaysDaily,
                            mode: GameMode.daily,
                          ),
                        ),
                ),
                if (app.economy.canRecoverStreak(app.nowUtc))
                  _AdOffer(
                    label: 'Recover your ${app.save.brokenStreak}-day streak',
                    onTap: () async {
                      final ok = await app.recoverStreakWithAd();
                      if (context.mounted && ok) {
                        showToast(context, 'Streak restored!');
                      }
                    },
                  ),
                if (app.dailyBonusAvailable)
                  _AdOffer(
                    label: 'Daily bonus: +50 Gold',
                    gift: true,
                    onTap: () async {
                      final g = await app.claimDailyBonus();
                      if (context.mounted && g > 0) {
                        showToast(context, '+$g Gold');
                      }
                    },
                  ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    RoundArtButton(
                      iconAsset: Art.icon('grimoire'),
                      label: 'Grimoire',
                      onPressed: () => _open(const GrimoireScreen()),
                    ),
                    RoundArtButton(
                      iconAsset: Art.icon('shop'),
                      label: 'Shop',
                      onPressed: () => _open(const ShopScreen()),
                    ),
                    RoundArtButton(
                      iconAsset: Art.icon('settings'),
                      label: 'Settings',
                      onPressed: () => _open(const SettingsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Opt-in rewarded offer; hidden while no video is loaded (offline / no fill).
class _AdOffer extends StatelessWidget {
  const _AdOffer({required this.label, required this.onTap, this.gift = false});
  final String label;
  final VoidCallback onTap;
  final bool gift;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: app.ads.rewardedAvailable,
      builder: (context, ready, _) => !ready
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.deepIndigo.withValues(alpha: 0.75),
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: AppColors.gold.withValues(alpha: 0.6),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(10, 4, 16, 4),
                ),
                onPressed: onTap,
                icon: ArtImage(
                  gift ? Art.item('gift_box') : Art.icon('video_ad'),
                  size: 28,
                ),
                label: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black87, blurRadius: 6)],
                  ),
                ),
              ),
            ),
    );
  }
}
