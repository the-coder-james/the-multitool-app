import 'package:collection/collection.dart';

/// One purchase (source = 'purchase') for analytics purposes — a flattened
/// view over `grocery_price_entries` joined through `list_item_id` to the
/// list it was bought on, since `grocery_price_entries.store` itself is
/// never populated (store lives on `grocery_lists`, not the price ledger).
class GroceryPurchase {
  GroceryPurchase({
    required this.productName,
    required this.price,
    required this.store,
    required this.observedAt,
  });

  final String productName;
  final double price;
  final String? store;
  final DateTime observedAt;
}

/// Spend total for one calendar month, in the app's ambient local time.
class MonthlySpend {
  MonthlySpend({required this.month, required this.total});

  /// First-of-month, for sorting/labeling.
  final DateTime month;
  final double total;
}

class StoreSpend {
  StoreSpend({required this.store, required this.total});

  final String store;
  final double total;
}

class ProductSpend {
  ProductSpend({
    required this.productName,
    required this.total,
    required this.purchaseCount,
  });

  final String productName;
  final double total;
  final int purchaseCount;
}

/// Derives the Analytics screen's three views from the raw purchase list —
/// pure functions over already-fetched data, no additional queries.
class GroceryAnalytics {
  GroceryAnalytics(this.purchases);

  final List<GroceryPurchase> purchases;

  double get totalSpend => purchases.fold(0, (sum, p) => sum + p.price);

  /// Oldest-to-newest, one entry per month that has at least one purchase.
  List<MonthlySpend> get monthly {
    final byMonth = groupBy(
      purchases,
      (p) => DateTime(p.observedAt.year, p.observedAt.month),
    );
    final entries = byMonth.entries
        .map((e) => MonthlySpend(
              month: e.key,
              total: e.value.fold(0, (sum, p) => sum + p.price),
            ))
        .toList()
      ..sort((a, b) => a.month.compareTo(b.month));
    return entries;
  }

  /// Highest-spend store first. Purchases with no store (list had none set)
  /// are grouped under "No store set".
  List<StoreSpend> get byStore {
    final byStore = groupBy(purchases, (p) => p.store ?? 'No store set');
    final entries = byStore.entries
        .map((e) => StoreSpend(
              store: e.key,
              total: e.value.fold(0, (sum, p) => sum + p.price),
            ))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return entries;
  }

  /// Top products by total spend, highest first.
  List<ProductSpend> topProductsBySpend({int limit = 10}) {
    final byProduct = groupBy(purchases, (p) => p.productName);
    final entries = byProduct.entries
        .map((e) => ProductSpend(
              productName: e.key,
              total: e.value.fold(0, (sum, p) => sum + p.price),
              purchaseCount: e.value.length,
            ))
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));
    return entries.take(limit).toList();
  }
}
