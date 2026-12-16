import 'package:material_ui/material_ui.dart';

import '../../app/app_controller.dart';
import '../../core/game_session.dart';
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
    final allDone = app.save.completedLevels
            .where((id) => id.startsWith('adv_'))
            .length >=
        app.adventureCount;
    final dailyDone = app.economy.dailyDoneToday(app.nowUtc);
    return SceneScaffold(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Column(
          children: [
            const Align(alignment: Alignment.centerRight, child: GoldChip()),
            const Spacer(),
            const Text('Potion Atelier',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 40,
                    color: AppColors.gold,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2)),
            Text('Sort. Brew. Collect. Relax.',
                style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.8))),
            const Spacer(),
            if (resume != null)
              AtelierButton(
                label: 'Resume',
                subtitle: resume.mode == GameMode.daily
                    ? 'Daily Ritual'
                    : 'Level ${resume.level.number}',
                primary: true,
                icon: Icons.play_arrow,
                onPressed: () => _open(GameScreen(level: resume.level, mode: resume.mode)),
              )
            else
              AtelierButton(
                label: allDone ? 'All levels brewed!' : 'Play',
                subtitle: allDone ? 'Replay any level from Adventure' : 'Level $next',
                primary: true,
                icon: Icons.play_arrow,
                onPressed: allDone
                    ? () => _open(const LevelSelectScreen())
                    : () => _open(GameScreen(
                        level: app.adventureLevel(next), mode: GameMode.adventure)),
              ),
            const SizedBox(height: 12),
            AtelierButton(
              label: 'Adventure',
              icon: Icons.map_outlined,
              onPressed: () => _open(const LevelSelectScreen()),
            ),
            const SizedBox(height: 12),
            AtelierButton(
              label: 'Daily Ritual',
              subtitle: !app.dailyUnlocked
                  ? 'Unlocks after level 5'
                  : dailyDone
                      ? 'Done today · streak ${app.save.streak}'
                      : 'New puzzle · +100 Gold · streak ${app.save.streak}',
              icon: Icons.wb_sunny_outlined,
              onPressed: !app.dailyUnlocked || dailyDone
                  ? null
                  : () => _open(GameScreen(level: app.todaysDaily, mode: GameMode.daily)),
            ),
            if (app.economy.canRecoverStreak(app.nowUtc))
              _AdOffer(
                label: 'Recover your ${app.save.brokenStreak}-day streak',
                onTap: () async {
                  final ok = await app.recoverStreakWithAd();
                  if (context.mounted && ok) showToast(context, 'Streak restored!');
                },
              ),
            if (app.dailyBonusAvailable)
              _AdOffer(
                label: 'Daily bonus: +50 Gold',
                onTap: () async {
                  final g = await app.claimDailyBonus();
                  if (context.mounted && g > 0) showToast(context, '+$g Gold');
                },
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _IconTile(
                    icon: Icons.menu_book_outlined,
                    label: 'Grimoire',
                    onTap: () => _open(const GrimoireScreen()),
                  ),
                ),
                Expanded(
                  child: _IconTile(
                    icon: Icons.storefront_outlined,
                    label: 'Shop',
                    onTap: () => _open(const ShopScreen()),
                  ),
                ),
                Expanded(
                  child: _IconTile(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => _open(const SettingsScreen()),
                  ),
                ),
              ],
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

/// Opt-in rewarded offer; hidden while no video is loaded (offline / no fill).
class _AdOffer extends StatelessWidget {
  const _AdOffer({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ValueListenableBuilder<bool>(
      valueListenable: app.ads.rewardedAvailable,
      builder: (context, ready, _) => !ready
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.play_circle_outline, color: AppColors.gold),
                label: Text(label, style: const TextStyle(color: AppColors.gold)),
              ),
            ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.wood,
              child: Icon(icon, color: AppColors.parchment),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(color: AppColors.parchment)),
          ],
        ),
      ),
    );
  }
}
