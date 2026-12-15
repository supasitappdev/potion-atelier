import 'package:material_ui/material_ui.dart';

import '../palette.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.save.settings;
    Widget toggle(String title, String subtitle, bool value, void Function(bool) set) =>
        SwitchListTile(
          title: Text(title, style: const TextStyle(color: AppColors.parchment)),
          subtitle: Text(subtitle,
              style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.7))),
          value: value,
          activeThumbColor: AppColors.gold,
          onChanged: (v) => app.updateSettings((st) => set(v)),
        );
    return SceneScaffold(
      title: 'Settings',
      child: ListView(
        padding: const EdgeInsets.only(top: kToolbarHeight),
        children: [
          toggle('Music', 'Background music', s.music, (v) => s.music = v),
          toggle('Sound effects', 'Pours, corks and sparkles', s.sfx, (v) => s.sfx = v),
          toggle('Vibration', 'Light taps on pours', s.haptics, (v) => s.haptics = v),
          toggle('Reduce motion', 'Shorter pours, no sparkles or shaking', s.reduceMotion,
              (v) => s.reduceMotion = v),
          toggle('Color symbols', 'Show a shape on every liquid', s.showSymbols,
              (v) => s.showSymbols = v),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.restore, color: AppColors.gold),
            title: const Text('Restore purchases', style: TextStyle(color: AppColors.parchment)),
            onTap: () async {
              await app.restorePurchases();
              if (context.mounted) showToast(context, 'Checking your purchases...');
            },
          ),
          if (app.ads.privacyOptionsRequired)
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.gold),
              title: const Text('Privacy choices',
                  style: TextStyle(color: AppColors.parchment)),
              onTap: () => app.ads.showPrivacyOptions(),
            ),
          ListTile(
            leading: const Icon(Icons.description_outlined, color: AppColors.gold),
            title: const Text('Privacy policy', style: TextStyle(color: AppColors.parchment)),
            subtitle: Text(privacyPolicyUrl,
                style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.6))),
          ),
          const ListTile(
            title: Text('Potion Atelier 1.0.0', style: TextStyle(color: Colors.white54)),
            subtitle: Text('Pocketlark Studio', style: TextStyle(color: Colors.white38)),
          ),
        ],
      ),
    );
  }
}

/// Replace with the hosted policy URL before release (docs/store/privacy_policy.md).
const privacyPolicyUrl = 'https://example.com/potion-atelier/privacy';
