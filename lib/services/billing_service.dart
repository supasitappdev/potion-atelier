import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/catalog.dart';

/// A purchase the store reports as paid (or restored) and that the game
/// should grant. [purchaseId] is the store's order id, used for idempotency.
class VerifiedPurchase {
  const VerifiedPurchase({
    required this.sku,
    required this.purchaseId,
    required this.isRestore,
  });

  final String sku;
  final String purchaseId;
  final bool isRestore;
}

enum PurchaseEventKind { pending, canceled, error }

class PurchaseEvent {
  const PurchaseEvent(this.kind, this.sku, [this.message]);
  final PurchaseEventKind kind;
  final String sku;
  final String? message;
}

/// Store item as returned by Google Play / App Store. [price] is the
/// localized string from the store and is what the UI shows.
class StoreProduct {
  const StoreProduct({required this.sku, required this.title, required this.price});
  final String sku;
  final String title;
  final String price;
}

abstract class BillingService {
  Future<void> initialize();
  bool get available;
  Map<String, StoreProduct> get products;

  /// Paid or restored purchases to grant. The listener grants and saves,
  /// then calls [confirm] so the store can acknowledge/consume.
  Stream<VerifiedPurchase> get purchases;
  Stream<PurchaseEvent> get events;

  Future<bool> buy(String sku);
  Future<void> restore();

  /// Acknowledge (non-consumable) or consume (consumable) after granting.
  Future<void> confirm(VerifiedPurchase purchase);
  void dispose();
}

class StoreBillingService implements BillingService {
  StoreBillingService([InAppPurchase? iap]) : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  final _purchases = StreamController<VerifiedPurchase>.broadcast();
  final _events = StreamController<PurchaseEvent>.broadcast();
  final Map<String, ProductDetails> _details = {};
  final Map<String, PurchaseDetails> _awaitingConfirm = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _available = false;

  @override
  bool get available => _available;

  @override
  Map<String, StoreProduct> get products => {
        for (final d in _details.values)
          d.id: StoreProduct(sku: d.id, title: d.title, price: d.price),
      };

  @override
  Stream<VerifiedPurchase> get purchases => _purchases.stream;

  @override
  Stream<PurchaseEvent> get events => _events.stream;

  @override
  Future<void> initialize() async {
    _sub = _iap.purchaseStream.listen(_onUpdates, onError: (_) {});
    _available = await _iap.isAvailable();
    if (!_available) return;
    final ids = {for (final s in Catalog.skus) if (s.enabled) s.id};
    final response = await _iap.queryProductDetails(ids);
    for (final d in response.productDetails) {
      _details[d.id] = d;
    }
  }

  void _onUpdates(List<PurchaseDetails> updates) {
    for (final p in updates) {
      switch (p.status) {
        case PurchaseStatus.pending:
          _events.add(PurchaseEvent(PurchaseEventKind.pending, p.productID));
        case PurchaseStatus.canceled:
          _events.add(PurchaseEvent(PurchaseEventKind.canceled, p.productID));
          _completeIfNeeded(p);
        case PurchaseStatus.error:
          _events.add(PurchaseEvent(
              PurchaseEventKind.error, p.productID, p.error?.message));
          _completeIfNeeded(p);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          // NOTE: for production, send p.verificationData to your server and
          // verify with the Play Developer API before granting. See
          // docs/TECHNICAL_DESIGN.md "Purchase verification".
          final id = p.purchaseID ?? '${p.productID}:${p.transactionDate}';
          final vp = VerifiedPurchase(
            sku: p.productID,
            purchaseId: id,
            isRestore: p.status == PurchaseStatus.restored,
          );
          _awaitingConfirm[id] = p;
          _purchases.add(vp);
      }
    }
  }

  void _completeIfNeeded(PurchaseDetails p) {
    if (p.pendingCompletePurchase) _iap.completePurchase(p);
  }

  @override
  Future<bool> buy(String sku) async {
    final d = _details[sku];
    final def = Catalog.sku(sku);
    if (d == null || def == null || !def.enabled) return false;
    final param = PurchaseParam(productDetails: d);
    if (def.type == SkuType.consumable) {
      return _iap.buyConsumable(purchaseParam: param, autoConsume: true);
    }
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Future<void> confirm(VerifiedPurchase purchase) async {
    final p = _awaitingConfirm.remove(purchase.purchaseId);
    if (p != null) _completeIfNeeded(p);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _purchases.close();
    _events.close();
  }
}

/// Debug/test store: every purchase succeeds instantly with a unique id.
class FakeBillingService implements BillingService {
  final _purchases = StreamController<VerifiedPurchase>.broadcast();
  final _events = StreamController<PurchaseEvent>.broadcast();
  final Set<String> owned = {};
  final List<VerifiedPurchase> confirmed = [];
  int _counter = 0;

  @override
  bool get available => true;

  @override
  Map<String, StoreProduct> get products => {
        for (final s in Catalog.skus)
          if (s.enabled)
            s.id: StoreProduct(
                sku: s.id,
                title: s.title,
                price: '\$${s.fallbackPriceUsd.toStringAsFixed(2)}'),
      };

  @override
  Stream<VerifiedPurchase> get purchases => _purchases.stream;

  @override
  Stream<PurchaseEvent> get events => _events.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> buy(String sku) async {
    final def = Catalog.sku(sku);
    if (def == null || !def.enabled) return false;
    if (def.type == SkuType.nonConsumable) owned.add(sku);
    _purchases.add(VerifiedPurchase(
        sku: sku, purchaseId: 'FAKE.${++_counter}', isRestore: false));
    return true;
  }

  @override
  Future<void> restore() async {
    for (final sku in owned) {
      _purchases.add(VerifiedPurchase(
          sku: sku, purchaseId: 'RESTORE.$sku', isRestore: true));
    }
  }

  @override
  Future<void> confirm(VerifiedPurchase purchase) async => confirmed.add(purchase);

  @override
  void dispose() {
    _purchases.close();
    _events.close();
  }
}
