import 'package:material_ui/material_ui.dart';

import '../art/art.dart';
import '../palette.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.save.settings;
    Widget toggle(
      String title,
      String subtitle,
      bool value,
      void Function(bool) set,
    ) => SwitchListTile(
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.cream,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.7)),
      ),
      value: value,
      activeThumbColor: AppColors.gold,
      onChanged: (v) => app.updateSettings((st) => set(v)),
    );
    return SceneScaffold(
      title: 'Settings',
      background: Art.home,
      dim: 0.4,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          PanelCard(
            child: Column(
              children: [
                toggle(
                  'Music',
                  'Background music',
                  s.music,
                  (v) => s.music = v,
                ),
                toggle(
                  'Sound effects',
                  'Pours, corks and sparkles',
                  s.sfx,
                  (v) => s.sfx = v,
                ),
                toggle(
                  'Vibration',
                  'Light taps on pours',
                  s.haptics,
                  (v) => s.haptics = v,
                ),
                toggle(
                  'Reduce motion',
                  'Shorter pours, no sparkles or shaking',
                  s.reduceMotion,
                  (v) => s.reduceMotion = v,
                ),
                toggle(
                  'Color symbols',
                  'Show a shape on every liquid',
                  s.showSymbols,
                  (v) => s.showSymbols = v,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PanelCard(
            child: Column(
              children: [
                ListTile(
                  leading: ArtImage(Art.icon('restart'), size: 30),
                  title: const Text(
                    'Restore purchases',
                    style: TextStyle(color: AppColors.parchment),
                  ),
                  onTap: () async {
                    await app.restorePurchases();
                    if (context.mounted) {
                      showToast(context, 'Checking your purchases...');
                    }
                  },
                ),
                if (app.ads.privacyOptionsRequired)
                  ListTile(
                    leading: ArtImage(Art.icon('lock'), size: 30),
                    title: const Text(
                      'Privacy choices',
                      style: TextStyle(color: AppColors.parchment),
                    ),
                    onTap: () => app.ads.showPrivacyOptions(),
                  ),
                ListTile(
                  leading: ArtImage(Art.icon('info'), size: 30),
                  title: const Text(
                    'Privacy policy',
                    style: TextStyle(color: AppColors.parchment),
                  ),
                  subtitle: Text(
                    privacyPolicyUrl,
                    style: TextStyle(
                      color: AppColors.parchment.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                const ListTile(
                  leading: ArtImage(Art.logo, size: 30),
                  title: Text(
                    'Potion Atelier 1.0.0',
                    style: TextStyle(color: AppColors.parchment),
                  ),
                  subtitle: Text(
                    'Pocketlark Studio',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Replace with the hosted policy URL before release (docs/store/privacy_policy.md).
const privacyPolicyUrl = 'https://example.com/potion-atelier/privacy';
