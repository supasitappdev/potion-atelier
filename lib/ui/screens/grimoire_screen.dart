import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../art/art.dart';
import '../palette.dart';
import '../widgets/common.dart';

Color rarityColor(Rarity r) => switch (r) {
  Rarity.common => const Color(0xFFB9A88A),
  Rarity.rare => AppColors.sky,
  Rarity.epic => AppColors.lavender,
  Rarity.legendary => AppColors.gold,
};

String unlockText(PotionDef p) => switch (p.kind) {
  UnlockKind.levelsCleared =>
    'Clear ${p.target} Adventure level${p.target == 1 ? '' : 's'}',
  UnlockKind.dailiesCompleted =>
    'Complete ${p.target} Daily Ritual${p.target == 1 ? '' : 's'}',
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
      background: Art.home,
      dim: 0.45,
      child: GridView.count(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.66,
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
    final art = ArtImage(
      Art.potion(potion.id),
      // Locked recipes show as a dark silhouette of the same potion.
      color: unlocked ? null : const Color(0xFF1A1230),
      colorBlendMode: unlocked ? null : BlendMode.srcIn,
    );
    return Semantics(
      button: true,
      label: unlocked
          ? '${potion.name}, ${potion.rarity.name}'
          : 'Locked recipe. ${unlockText(potion)}. Progress $progress of ${potion.target}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showDialog<void>(
          context: context,
          builder: (ctx) => _RecipeDialog(
            potion: potion,
            unlocked: unlocked,
            progress: progress,
            art: art,
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: panelDecoration(
            cream: unlocked,
            border: rarityColor(potion.rarity),
            width: 2,
          ),
          child: Column(
            children: [
              Expanded(
                child: Padding(padding: const EdgeInsets.all(2), child: art),
              ),
              Text(
                unlocked ? potion.name : unlockText(potion),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: unlocked ? AppColors.ink : AppColors.cream,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              if (!unlocked)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress / potion.target,
                    minHeight: 5,
                    color: AppColors.gold,
                    backgroundColor: Colors.black38,
                  ),
                )
              else
                Text(
                  potion.rarity.name,
                  style: TextStyle(
                    color: Color.lerp(
                      rarityColor(potion.rarity),
                      AppColors.ink,
                      0.35,
                    ),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recipe page: the open grimoire with the potion on the left page and its
/// name and lore on the right.
class _RecipeDialog extends StatelessWidget {
  const _RecipeDialog({
    required this.potion,
    required this.unlocked,
    required this.progress,
    required this.art,
  });

  final PotionDef potion;
  final bool unlocked;
  final int progress;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    final body = unlocked
        ? potion.lore
        : '${unlockText(potion)}.\nProgress: $progress/${potion.target}';
    return Dialog(
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      insetPadding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: 16 / 11,
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth, h = c.maxHeight;
                return Stack(
                  children: [
                    const Positioned.fill(child: ArtImage(Art.grimoireBook)),
                    Positioned(
                      left: w * 0.12,
                      right: w * 0.53,
                      top: h * 0.16,
                      bottom: h * 0.16,
                      child: art,
                    ),
                    Positioned(
                      left: w * 0.55,
                      right: w * 0.12,
                      top: h * 0.14,
                      bottom: h * 0.14,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: w * 0.33,
                          child: Column(
                            children: [
                              Text(
                                unlocked ? potion.name : '???',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                potion.rarity.name.toUpperCase(),
                                style: TextStyle(
                                  color: Color.lerp(
                                    rarityColor(potion.rarity),
                                    AppColors.ink,
                                    0.4,
                                  ),
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                body,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 13,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 160,
            child: AtelierButton(
              label: 'Close',
              primary: true,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
