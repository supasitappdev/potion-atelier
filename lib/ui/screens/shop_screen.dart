import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/economy.dart';
import '../painters/board_painter.dart';
import '../painters/skins.dart';
import '../../core/board.dart';
import '../palette.dart';
import '../widgets/common.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: SceneScaffold(
        title: 'Shop',
        actions: const [Padding(padding: EdgeInsets.only(right: 12), child: GoldChip())],
        child: Column(
          children: [
            const SizedBox(height: kToolbarHeight),
            const TabBar(
              labelColor: AppColors.gold,
              unselectedLabelColor: AppColors.parchment,
              indicatorColor: AppColors.gold,
              tabs: [
                Tab(text: 'Bottles'),
                Tab(text: 'Scenes'),
                Tab(text: 'Boosters'),
                Tab(text: 'Offers'),
              ],
            ),
            const Expanded(
              child: TabBarView(children: [_SkinsTab(), _ThemesTab(), _BoostersTab(), _OffersTab()]),
            ),
          ],
        ),
      ),
    );
  }
}

String _buyMessage(BuyResult r) => switch (r) {
      BuyResult.ok => 'Added to your atelier!',
      BuyResult.notEnoughGold => 'Not enough Gold yet.',
      BuyResult.alreadyOwned => 'You already own this.',
      BuyResult.unavailable => 'Not available right now.',
    };

class _SkinsTab extends StatelessWidget {
  const _SkinsTab();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final featured = Catalog.featuredLimitedSkin(app.nowUtc);
    final skins = Catalog.skins
        .where((s) => !s.limited || s.id == featured.id || app.save.ownedSkins.contains(s.id))
        .where((s) => s.iapSku == null || app.save.ownedSkins.contains(s.id))
        .toList();
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 3,
      childAspectRatio: 0.62,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        for (final skin in skins)
          _ItemCard(
            title: skin.name,
            tag: skin.limited ? 'This week only' : null,
            preview: _SkinPreview(skinId: skin.id),
            owned: app.save.ownedSkins.contains(skin.id),
            selected: app.save.selectedSkin == skin.id,
            price: skin.price,
            onBuy: () => showToast(context, _buyMessage(app.buySkin(skin.id))),
            onSelect: () => app.selectSkin(skin.id),
          ),
      ],
    );
  }
}

class _ThemesTab extends StatelessWidget {
  const _ThemesTab();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final t in Catalog.themes)
          Card(
            color: AppColors.mystic,
            child: ListTile(
              title: Text(t.name, style: const TextStyle(color: AppColors.parchment)),
              subtitle: Text(
                app.save.ownedThemes.contains(t.id) ? 'Owned' : '${t.price} Gold',
                style: const TextStyle(color: AppColors.gold),
              ),
              trailing: app.save.selectedTheme == t.id
                  ? const Icon(Icons.check_circle, color: AppColors.gold)
                  : app.save.ownedThemes.contains(t.id)
                      ? TextButton(
                          onPressed: () => app.selectTheme(t.id), child: const Text('Use'))
                      : FilledButton(
                          onPressed: () =>
                              showToast(context, _buyMessage(app.buyTheme(t.id))),
                          child: const Text('Buy')),
            ),
          ),
      ],
    );
  }
}

class _BoostersTab extends StatelessWidget {
  const _BoostersTab();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cfg = app.economy.config;
    Widget row(String name, String key, int cost, IconData icon) => Card(
          color: AppColors.mystic,
          child: ListTile(
            leading: Icon(icon, color: AppColors.gold),
            title: Text(name, style: const TextStyle(color: AppColors.parchment)),
            subtitle: Text('You have ${app.economy.inventory(key)}',
                style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.7))),
            trailing: FilledButton(
              onPressed: () {
                if (app.economy.spendGold(cost)) {
                  app.economy.addInventory(key, 1);
                  app.updateSettings((_) {}); // persist + notify
                  showToast(context, '$name added.');
                } else {
                  showToast(context, 'Not enough Gold yet.');
                }
              },
              child: Text('$cost Gold'),
            ),
          ),
        );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        row('Hint', 'hint', cfg.hintCost, Icons.lightbulb_outline),
        row('Extra Bottle', 'extraBottle', cfg.extraBottleCost, Icons.science_outlined),
      ],
    );
  }
}

class _OffersTab extends StatelessWidget {
  const _OffersTab();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final products = app.billing.products;
    final skus = Catalog.skus.where((s) => s.enabled).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!app.billing.available)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('The store is not available right now.',
                style: TextStyle(color: AppColors.parchment)),
          ),
        for (final sku in skus)
          Card(
            color: AppColors.mystic,
            child: ListTile(
              title: Text(sku.title, style: const TextStyle(color: AppColors.parchment)),
              subtitle: Text(sku.description,
                  style: TextStyle(color: AppColors.parchment.withValues(alpha: 0.75))),
              trailing: app.save.entitlements.contains(sku.id)
                  ? const Text('Owned', style: TextStyle(color: AppColors.gold))
                  : FilledButton(
                      // Price always comes from the store, never hardcoded.
                      onPressed: products[sku.id] == null ? null : () => app.buySku(sku.id),
                      child: Text(products[sku.id]?.price ?? '...'),
                    ),
            ),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () async {
            await app.restorePurchases();
            if (context.mounted) showToast(context, 'Checking your purchases...');
          },
          child: const Text('Restore purchases', style: TextStyle(color: AppColors.gold)),
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.title,
    required this.preview,
    required this.owned,
    required this.selected,
    required this.price,
    required this.onBuy,
    required this.onSelect,
    this.tag,
  });

  final String title;
  final String? tag;
  final Widget preview;
  final bool owned;
  final bool selected;
  final int price;
  final VoidCallback onBuy;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: selected ? AppColors.gold : Colors.white12, width: selected ? 2 : 1),
      ),
      child: Column(
        children: [
          if (tag != null)
            Text(tag!, style: const TextStyle(color: AppColors.gold, fontSize: 10)),
          Expanded(child: preview),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.parchment, fontSize: 12)),
          const SizedBox(height: 4),
          SizedBox(
            height: 30,
            child: selected
                ? const Icon(Icons.check_circle, color: AppColors.gold)
                : owned
                    ? TextButton(onPressed: onSelect, child: const Text('Use'))
                    : FilledButton(
                        style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: onBuy,
                        child: Text('$price', style: const TextStyle(fontSize: 12)),
                      ),
          ),
        ],
      ),
    );
  }
}

class _SkinPreview extends StatelessWidget {
  const _SkinPreview({required this.skinId});
  final String skinId;

  @override
  Widget build(BuildContext context) {
    final board = Board(bottles: [
      [5, 3, 0],
    ]);
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      return CustomPaint(
        size: size,
        painter: BoardPainter(
          board: board,
          slots: layoutBottles(size, 1),
          style: BottleStyle.of(skinId),
          showSymbols: false,
        ),
      );
    });
  }
}
