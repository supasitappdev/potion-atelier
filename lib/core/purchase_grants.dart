import 'catalog.dart';
import 'economy.dart';
import 'save_data.dart';

enum GrantOutcome { granted, duplicate, unknownSku, restoredEntitlement }

/// Turns a verified store purchase into in-game items, exactly once.
///
/// * New purchases are keyed by the store's purchase/order id. A replayed
///   callback with the same id grants nothing.
/// * Restores only bring back non-consumable *entitlements* (Remove Ads,
///   skins). Gold and boosters inside a bundle are never paid again on
///   restore, so reinstalling can't farm currency.
class PurchaseGrants {
  PurchaseGrants(this.save, this.economy);

  final SaveData save;
  final Economy economy;

  GrantOutcome grant({
    required String sku,
    required String purchaseId,
    required bool isRestore,
  }) {
    final def = Catalog.sku(sku);
    if (def == null) return GrantOutcome.unknownSku;
    if (isRestore) {
      if (def.type != SkuType.nonConsumable) return GrantOutcome.duplicate;
      final had = save.entitlements.contains(sku);
      _grantEntitlement(def);
      return had ? GrantOutcome.duplicate : GrantOutcome.restoredEntitlement;
    }
    if (save.grantedPurchaseIds.contains(purchaseId)) return GrantOutcome.duplicate;
    if (def.type == SkuType.nonConsumable && save.entitlements.contains(sku)) {
      save.grantedPurchaseIds.add(purchaseId);
      return GrantOutcome.duplicate;
    }
    save.grantedPurchaseIds.add(purchaseId);
    _grantEntitlement(def);
    economy.addGold(def.gold);
    economy.addInventory('hint', def.hints);
    economy.addInventory('extraBottle', def.extraBottles);
    economy.checkUnlocks();
    return GrantOutcome.granted;
  }

  void _grantEntitlement(SkuDef def) {
    if (def.type == SkuType.nonConsumable) save.entitlements.add(def.id);
    save.ownedSkins.addAll(def.skinIds);
    save.ownedThemes.addAll(def.themeIds);
  }
}
