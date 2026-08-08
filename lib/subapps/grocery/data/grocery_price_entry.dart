/// A `grocery_price_entries` row — one observed price for a product, per
/// docs/DATA_MODEL.md's price ledger.
///
/// Carries no `store`: the ledger's store column was never written (migration
/// 0008 dropped it). Store lives on `grocery_lists` and is reached by joining
/// through `list_item_id` — see `fetchAnalyticsPurchases`.
class GroceryPriceEntry {
  GroceryPriceEntry({
    required this.id,
    required this.price,
    required this.source,
    required this.observedAt,
    this.store,
  });

  /// [row] may embed the joined list/store when the query asked for it
  /// (`grocery_list_items(grocery_lists(store))`); [store] is null otherwise,
  /// and also for an entry whose list item was deleted — `list_item_id` is
  /// `on delete set null`, so the path to the store can genuinely be gone.
  factory GroceryPriceEntry.fromRow(Map<String, dynamic> row) {
    final listItem = row['grocery_list_items'] as Map<String, dynamic>?;
    final list = listItem?['grocery_lists'] as Map<String, dynamic>?;

    return GroceryPriceEntry(
      id: row['id'] as String,
      price: (row['price'] as num).toDouble(),
      source: row['source'] as String,
      observedAt: DateTime.parse(row['observed_at'] as String),
      store: list?['store'] as String?,
    );
  }

  /// A price actually paid. Counts as spend.
  static const sourcePurchase = 'purchase';

  /// A price seen on a shelf without buying (GROCERY_TRACKER.md). **Not**
  /// spend: it must be excluded from anything that averages what the user
  /// pays, or a high shelf price reads as an overpayment that never happened.
  static const sourceShelfCheck = 'shelf_check';

  final String id;
  final double price;

  /// One of [sourcePurchase] or [sourceShelfCheck]. Plain `text` in the
  /// schema with no CHECK constraint, so an unrecognised value is possible;
  /// [isPurchase] treats anything that isn't a purchase as non-spend, which is
  /// the safe direction.
  final String source;
  final DateTime observedAt;

  /// Whether this entry represents money spent — the test every price
  /// *analysis* must apply, as opposed to display.
  bool get isPurchase => source == sourcePurchase;

  /// Where this price was observed, joined through `list_item_id`. Null when
  /// the query didn't request it, the list had no store set, or the list item
  /// was deleted.
  final String? store;
}
