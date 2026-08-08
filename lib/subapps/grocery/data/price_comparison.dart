import 'package:collection/collection.dart';

import 'grocery_price_entry.dart';

/// What one store charged you for a product, across every trip there.
class StorePriceStat {
  StorePriceStat({
    required this.store,
    required this.lowest,
    required this.average,
    required this.highest,
    required this.count,
    required this.latest,
    required this.latestAt,
  });

  /// Null store means the list had none set — grouped under a single bucket
  /// rather than dropped, since the prices are still real.
  final String? store;
  final double lowest;
  final double average;
  final double highest;
  final int count;
  final double latest;
  final DateTime latestAt;
}

/// "Am I overpaying?" answered from the user's own ledger — which, unlike any
/// public price database, has complete coverage of what they actually buy.
///
/// All derived from already-fetched `grocery_price_entries`; no extra query.
class PriceComparison {
  /// [entries] must contain only purchases. A `shelf_check` is a price seen
  /// without buying, so including one makes every figure here describe a
  /// purchase that never happened — a high shelf price becomes an
  /// overpayment, and `potentialSaving` a loss the user never took.
  ///
  /// Asserted rather than filtered internally: silently dropping entries would
  /// hide a caller passing the wrong set, and the caller is better placed to
  /// decide whether shelf checks belong in what it is showing.
  PriceComparison(List<GroceryPriceEntry> entries)
      : assert(
          entries.every((e) => e.isPurchase),
          'PriceComparison analyses spend: filter to isPurchase first '
          '(a shelf_check is not money spent).',
        ),
        _entries = [...entries]
          ..sort((a, b) => a.observedAt.compareTo(b.observedAt));

  final List<GroceryPriceEntry> _entries;

  bool get isEmpty => _entries.isEmpty;

  /// Chronologically newest price — "what you last paid".
  GroceryPriceEntry get latest => _entries.last;

  double get lowest =>
      _entries.map((e) => e.price).reduce((a, b) => a < b ? a : b);

  double get average =>
      _entries.map((e) => e.price).reduce((a, b) => a + b) / _entries.length;

  double get highest =>
      _entries.map((e) => e.price).reduce((a, b) => a > b ? a : b);

  /// Signed fraction the latest price sits above (+) or below (−) the average
  /// of everything before it. Null when there's no prior purchase to compare
  /// against, or when the prior average is zero (a free/promo item), since a
  /// percentage against zero is meaningless rather than infinite.
  double? get latestVsPriorAverage {
    if (_entries.length < 2) return null;
    final prior = _entries.sublist(0, _entries.length - 1);
    final priorAverage =
        prior.map((e) => e.price).reduce((a, b) => a + b) / prior.length;
    if (priorAverage == 0) return null;
    return (latest.price - priorAverage) / priorAverage;
  }

  /// Per-store breakdown, cheapest average first — the user's *own* market
  /// comparison, and the one that actually has data.
  ///
  /// Entries whose list item was deleted lose their store (`list_item_id` is
  /// `on delete set null`); those land in the null-store bucket alongside
  /// lists that simply had no store set.
  List<StorePriceStat> get byStore {
    final grouped = groupBy(_entries, (GroceryPriceEntry e) => e.store);

    final stats = <StorePriceStat>[];
    for (final entry in grouped.entries) {
      final prices = entry.value.map((e) => e.price).toList();
      final newest = entry.value.reduce(
        (a, b) => a.observedAt.isAfter(b.observedAt) ? a : b,
      );
      stats.add(
        StorePriceStat(
          store: entry.key,
          lowest: prices.reduce((a, b) => a < b ? a : b),
          average: prices.reduce((a, b) => a + b) / prices.length,
          highest: prices.reduce((a, b) => a > b ? a : b),
          count: prices.length,
          latest: newest.price,
          latestAt: newest.observedAt,
        ),
      );
    }

    stats.sort((a, b) => a.average.compareTo(b.average));
    return stats;
  }

  /// The cheapest store on average, when more than one has data. Null with a
  /// single store, where "cheapest" would be vacuous.
  StorePriceStat? get cheapestStore {
    final stats = byStore;
    if (stats.length < 2) return null;
    return stats.first;
  }

  /// How much the latest price is above the cheapest store's average — the
  /// concrete "you could have saved ₱X" figure. Null when there's no
  /// meaningful comparison, or when the latest already is the cheapest.
  double? get potentialSaving {
    final cheapest = cheapestStore;
    if (cheapest == null) return null;
    final diff = latest.price - cheapest.average;
    return diff > 0 ? diff : null;
  }
}
