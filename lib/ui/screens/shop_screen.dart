import 'package:material_ui/material_ui.dart';

import '../../core/catalog.dart';
import '../../core/economy.dart';
import '../art/art.dart';
import '../painters/skins.dart';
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
        background: Art.shop,
        dim: 0.3,
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: GoldChip()),
        ],
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              decoration: panelDecoration(),
              child: const TabBar(
                labelColor: AppColors.gold,
                unselectedLabelColor: AppColors.cream,
                indicatorColor: AppColors.gold,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.label,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
                tabs: [
                  Tab(text: 'Bottles'),
                  Tab(text: 'Scenes'),
                  Tab(text: 'Boosters'),
                  Tab(text: 'Offers'),
                ],
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [
                  _SkinsTab(),
                  _ThemesTab(),
                  _BoostersTab(),
                  _OffersTab(),
                ],
              ),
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
        .where(
          (s) =>
              !s.limited ||
              s.id == featured.id ||
              app.save.ownedSkins.contains(s.id),
        )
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
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 3,
      childAspectRatio: 0.5,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        for (final t in Catalog.themes)
          _ItemCard(
            title: t.name,
            preview: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ArtImage(
                Art.gameplay(t.id),
                decodeWidth: 360,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
            owned: app.save.ownedThemes.contains(t.id),
            selected: app.save.selectedTheme == t.id,
            price: t.price,
            onBuy: () => showToast(context, _buyMessage(app.buyTheme(t.id))),
            onSelect: () => app.selectTheme(t.id),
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
    Widget row(String name, String key, int cost, String icon) => PanelCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
        leading: ArtImage(Art.icon(icon), size: 52),
        title: Text(
          name,
          style: const TextStyle(
            color: AppColors.cream,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          'You have ${app.economy.inventory(key)}',
          style: TextStyle(color: AppColors.cream.withValues(alpha: 0.7)),
        ),
        trailing: PricePill(
          label: '$cost',
          coin: true,
          onPressed: () {
            if (app.economy.spendGold(cost)) {
              app.economy.addInventory(key, 1);
              app.updateSettings((_) {}); // persist + notify
              showToast(context, '$name added.');
            } else {
              showToast(context, 'Not enough Gold yet.');
            }
          },
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        row('Hint', 'hint', cfg.hintCost, 'hint'),
        row('Extra Bottle', 'extraBottle', cfg.extraBottleCost, 'extra_bottle'),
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
            child: Text(
              'The store is not available right now.',
              style: TextStyle(color: AppColors.parchment),
            ),
          ),
        for (final sku in skus)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(10),
            decoration: panelDecoration(),
            child: Row(
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: Art.offer(sku.id) == null
                      ? ArtImage(Art.item('gift_box'))
                      : ArtImage(Art.offer(sku.id)!),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sku.title,
                        style: const TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sku.description,
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                app.save.entitlements.contains(sku.id)
                    ? const Text(
                        'Owned',
                        style: TextStyle(
                          color: AppColors.gold,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : PricePill(
                        // Price always comes from the store, never hardcoded.
                        label: products[sku.id]?.price ?? '...',
                        onPressed: products[sku.id] == null
                            ? null
                            : () => app.buySku(sku.id),
                      ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () async {
            await app.restorePurchases();
            if (context.mounted) {
              showToast(context, 'Checking your purchases...');
            }
          },
          child: const Text(
            'Restore purchases',
            style: TextStyle(color: AppColors.gold),
          ),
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
      decoration: panelDecoration(
        border: selected
            ? AppColors.gold
            : AppColors.gold.withValues(alpha: 0.3),
        width: selected ? 2.5 : 1,
      ),
      child: Column(
        children: [
          if (tag != null)
            Text(
              tag!,
              style: const TextStyle(
                color: AppColors.gold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          Expanded(child: preview),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              color: AppColors.cream,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 30,
            child: selected
                ? const Icon(Icons.check_circle, color: AppColors.gold)
                : owned
                ? PricePill(label: 'Use', onPressed: onSelect)
                : PricePill(label: '$price', coin: true, onPressed: onBuy),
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
  Widget build(BuildContext context) => ArtImage(
    BottleStyle.of(skinId).shopAsset,
    width: double.infinity,
    height: double.infinity,
  );
}
