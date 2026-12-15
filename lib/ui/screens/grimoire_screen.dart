import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../palette.dart';
import '../widgets/common.dart';

Color rarityColor(Rarity r) => switch (r) {
      Rarity.common => const Color(0xFF9FB8A0),
      Rarity.rare => const Color(0xFF5FA8F5),
      Rarity.epic => const Color(0xFFB57BE8),
      Rarity.legendary => AppColors.gold,
    };

String unlockText(PotionDef p) => switch (p.kind) {
      UnlockKind.levelsCleared => 'Clear ${p.target} Adventure level${p.target == 1 ? '' : 's'}',
      UnlockKind.dailiesCompleted => 'Complete ${p.target} Daily Ritual${p.target == 1 ? '' : 's'}',
      UnlockKind.skinsOwned => 'Own ${p.target} bottle skins',
    };

class GrimoireScreen extends StatelessWidget {
  const GrimoireScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final owned = app.save.unlockedPotions.length;
    return SceneScaffold(
      title: 'Potion Grimoire  $owned/${Catalog.potions.length}',
      child: GridView.count(
        padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 8, 16, 16),
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
        children: [
          for (var i = 0; i < Catalog.potions.length; i++)
            _PotionCard(potion: Catalog.potions[i], index: i),
        ],
      ),
    );
  }
}

class _PotionCard extends StatelessWidget {
  const _PotionCard({required this.potion, required this.index});
  final PotionDef potion;
  final int index;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final unlocked = app.save.unlockedPotions.contains(potion.id);
    final progress = app.economy.potionProgress(potion).clamp(0, potion.target);
    final color = LiquidColors.of(index).color;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(unlocked ? potion.name : '???'),
          content: Text(unlocked
              ? '${potion.rarity.name.toUpperCase()}\n\n${potion.lore}'
              : '${unlockText(potion)}.\nProgress: $progress/${potion.target}'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.parchment.withValues(alpha: unlocked ? 0.95 : 0.25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: rarityColor(potion.rarity), width: 2),
        ),
        child: Column(
          children: [
            Expanded(
              child: Icon(
                Icons.science,
                size: 48,
                color: unlocked ? color : Colors.black45,
              ),
            ),
            Text(
              unlocked ? potion.name : 'Locked',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: unlocked ? AppColors.ink : AppColors.parchment,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            if (!unlocked)
              LinearProgressIndicator(
                value: progress / potion.target,
                color: AppColors.gold,
                backgroundColor: Colors.black26,
              )
            else
              Text(potion.rarity.name,
                  style: TextStyle(color: rarityColor(potion.rarity), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
