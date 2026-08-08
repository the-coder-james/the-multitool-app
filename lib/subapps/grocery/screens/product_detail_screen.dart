import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/currency.dart';
import '../data/grocery_category.dart';
import '../data/grocery_price_entry.dart';
import '../data/grocery_product.dart';
import '../data/grocery_repository.dart';
import '../data/open_prices_client.dart';
import '../data/price_comparison.dart';
import '../data/time_bucket.dart';
import '../theme/grocery_chart.dart';
import '../theme/grocery_widgets.dart';

/// Product detail: catalog info, photo, a price-history chart with a
/// day/month/year toggle, and the underlying entries as a list
/// (docs/sub-apps/GROCERY_TRACKER.md).
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  var _bucket = TimeBucket.month;

  String get productId => widget.productId;

  Future<void> _setCategory(
    BuildContext context,
    WidgetRef ref,
    String? categoryId,
  ) async {
    await ref.read(groceryRepositoryProvider).updateProductCategory(
          productId: productId,
          categoryId: categoryId,
        );
    ref.invalidate(groceryProductDetailProvider(productId));
    ref.invalidate(groceryCatalogProvider);
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(groceryProductDetailProvider(productId));
    final categories = ref.watch(groceryCategoriesProvider);
    final currencyCode = ref.watch(groceryCurrencyProvider);

    return Scaffold(
      appBar: GlassAppBar(title: const Text('Product')),
      body: detail.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) => Center(child: Text('Failed to load product: $error')),
        data: (result) {
          final (product, entries) = result;
          final sortedByRecent = entries.reversed.toList();

          // A shelf_check records a price seen without buying, so it is not
          // spend: including it would report "+100% vs your average" and a
          // saving on a purchase that never happened, while Analytics — which
          // does filter (fetchAnalyticsPurchases) — shows no such spend.
          //
          // Filtered here rather than in the fetch because the Price history
          // list below deliberately shows both kinds, tagged by source.
          final purchases = entries.where((e) => e.isPurchase).toList();

          // Built once and shared by the stats row, the comparison section and
          // the market row — it sorts its input, so constructing it per widget
          // repeated that work on every rebuild. Null when there is nothing to
          // compare; its accessors assume a non-empty set.
          final comparison =
              purchases.isEmpty ? null : PriceComparison(purchases);

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (product.imageUrl != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            product.imageUrl!,
                            height: 160,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stack) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    Text(product.name,
                        style: Theme.of(context).textTheme.headlineSmall),
                    if (product.brand != null)
                      Text(product.brand!,
                          style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 8),
                    Text('SKU: ${product.barcode ?? 'none'}'),
                    if (product.unit != null) Text('Unit: ${product.unit}'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              GroceryListSection(
                children: [
                  _CategoryPicker(
                    product: product,
                    categories: categories.value ?? const [],
                    onChanged: (categoryId) =>
                        _setCategory(context, ref, categoryId),
                  ),
                ],
              ),
              if (purchases.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Price trend',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      _PriceStats(
                        comparison: comparison!,
                        currencyCode: currencyCode,
                      ),
                      const SizedBox(height: 12),
                      TimeBucketToggle(
                        value: _bucket,
                        onChanged: (bucket) => setState(() => _bucket = bucket),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 200,
                        // Average, not total: several observations of one
                        // product's price should trend, not accumulate.
                        child: BucketedChart.line(
                          points: bucketSeries(
                            [
                              for (final e in purchases) (e.observedAt, e.price),
                            ],
                            _bucket,
                          ),
                          bucket: _bucket,
                          currencyFormatter: (value) =>
                              formatCurrency(value, currencyCode),
                        ),
                      ),
                    ],
                  ),
                ),
              if (purchases.isNotEmpty) ...[
                const SizedBox(height: 8),
                _ComparisonSection(
                  comparison: comparison!,
                  currencyCode: currencyCode,
                ),
                // Market data is a bonus, not a section with an empty state:
                // it renders only on a hit (see OpenPricesClient's coverage
                // note), so nothing appears for the overwhelming majority.
                if (product.barcode != null)
                  _MarketSection(
                    barcode: product.barcode!,
                    currencyCode: currencyCode,
                    paid: comparison.latest.price,
                  ),
              ],
              const SizedBox(height: 8),
              GroceryListSection(
                header: const Text('Price history'),
                children: sortedByRecent.isEmpty
                    ? [const GroceryListRow(title: Text('No price recorded yet.'))]
                    : [
                        for (final entry in sortedByRecent)
                          _PriceEntryTile(
                              entry: entry, currencyCode: currencyCode),
                      ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Am I overpaying?" answered from the user's own ledger: how the last price
/// compares to their prior average, and what each store they've bought it at
/// charges. Unlike any public price database, this has complete coverage of
/// what they actually buy.
class _ComparisonSection extends StatelessWidget {
  const _ComparisonSection({
    required this.comparison,
    required this.currencyCode,
  });

  final PriceComparison comparison;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vsPrior = comparison.latestVsPriorAverage;
    final stores = comparison.byStore;
    final saving = comparison.potentialSaving;

    // A single purchase at a single store supports no comparison at all.
    if (vsPrior == null && stores.length < 2) return const SizedBox.shrink();

    return GroceryListSection(
      header: const Text('How this compares'),
      children: [
        if (vsPrior != null)
          GroceryListRow(
            title: const Text('Last price vs. your average'),
            subtitle: Text(
              'You last paid ${formatCurrency(comparison.latest.price, currencyCode)}',
            ),
            trailing: Text(
              // Sign is the point: "+12%" and "−8%" read very differently.
              '${vsPrior >= 0 ? '+' : '−'}${(vsPrior.abs() * 100).toStringAsFixed(0)}%',
              style: theme.textTheme.titleMedium?.copyWith(
                color: vsPrior > 0
                    ? CupertinoColors.systemRed
                    : CupertinoColors.systemGreen,
              ),
            ),
          ),
        if (saving != null)
          GroceryListRow(
            title: const Text('Cheapest you have found'),
            subtitle: Text(
              '${comparison.cheapestStore!.store ?? 'No store set'} · '
              'avg ${formatCurrency(comparison.cheapestStore!.average, currencyCode)}',
            ),
            trailing: Text(
              '${formatCurrency(saving, currencyCode)} more',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: CupertinoColors.systemRed),
            ),
          ),
        for (final stat in stores)
          if (stores.length > 1)
            GroceryListRow(
              title: Text(stat.store ?? 'No store set'),
              subtitle: Text(
                '${stat.count} purchase(s) · '
                'low ${formatCurrency(stat.lowest, currencyCode)} · '
                'high ${formatCurrency(stat.highest, currencyCode)}',
              ),
              trailing: Text(formatCurrency(stat.average, currencyCode)),
            ),
      ],
    );
  }
}

/// Crowd-sourced market prices from Open Prices, shown **only** when there's
/// a hit. PH coverage is near-zero (21 PHP prices database-wide as of
/// 2026-07), so an always-present "no market data" row would be the norm and
/// pure noise — while loading or on a miss this renders nothing at all.
class _MarketSection extends ConsumerWidget {
  const _MarketSection({
    required this.barcode,
    required this.currencyCode,
    required this.paid,
  });

  final String barcode;
  final String currencyCode;
  final double paid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final market = ref.watch(
      groceryMarketPriceProvider(
        (barcode: barcode, currency: currencyCode),
      ),
    );

    // Loading and error both collapse to nothing: this is supplementary, and
    // a third-party outage must not put an error on the user's own screen.
    final summary = market.value;
    if (summary == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final diff = paid - summary.average;
    final freshness = describeObservationAge(summary.age);

    return GroceryListSection(
      header: const Text('Market prices (Open Prices)'),
      children: [
        GroceryListRow(
          title: const Text('Community average'),
          subtitle: Text(
            '${summary.prices.length} report(s) · latest $freshness',
          ),
          trailing: Text(formatCurrency(summary.average, currencyCode)),
        ),
        GroceryListRow(
          title: const Text('You paid'),
          subtitle: Text(
            diff.abs() < 0.01
                ? 'About the same'
                : diff > 0
                    ? '${formatCurrency(diff, currencyCode)} above market'
                    : '${formatCurrency(-diff, currencyCode)} below market',
          ),
          trailing: Text(
            formatCurrency(paid, currencyCode),
            style: theme.textTheme.titleMedium?.copyWith(
              color: diff > 0
                  ? CupertinoColors.systemRed
                  : CupertinoColors.systemGreen,
            ),
          ),
        ),
        GroceryListRow(
          title: const Text('Range reported'),
          trailing: Text(
            '${formatCurrency(summary.lowest, currencyCode)} – '
            '${formatCurrency(summary.highest, currencyCode)}',
          ),
        ),
      ],
    );
  }
}

/// Lowest / average / highest price ever recorded for this product — the
/// "am I paying more than last time?" question at a glance, above the chart
/// that shows how it got there.
class _PriceStats extends StatelessWidget {
  const _PriceStats({required this.comparison, required this.currencyCode});

  /// Takes the [PriceComparison] the screen already built rather than
  /// recomputing lowest/average/highest from the raw entries.
  ///
  /// Two reasons the duplicate was worth removing: it was the untested copy
  /// of arithmetic that `PriceComparison` has tests for, and it applied the
  /// purchase filter independently — so filtering shelf checks out of
  /// `PriceComparison` alone would have left these three numbers still
  /// counting them.
  ///
  /// `PriceComparison`'s accessors assume a non-empty set (`lowest` reduces,
  /// `latest` takes `.last`), which is why the caller guards on
  /// `purchases.isNotEmpty`. That guard is load-bearing.
  final PriceComparison comparison;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Stat(
          label: 'Lowest',
          value: comparison.lowest,
          currencyCode: currencyCode,
        ),
        _Stat(
          label: 'Average',
          value: comparison.average,
          currencyCode: currencyCode,
        ),
        _Stat(
          label: 'Highest',
          value: comparison.highest,
          currencyCode: currencyCode,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.currencyCode,
  });

  final String label;
  final double value;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            formatCurrency(value, currencyCode),
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.product,
    required this.categories,
    required this.onChanged,
  });

  final GroceryProduct product;
  final List<GroceryCategory> categories;
  final ValueChanged<String?> onChanged;

  static const _uncategorized = '__uncategorized__';

  @override
  Widget build(BuildContext context) {
    final current = categories.firstWhere(
      (c) => c.id == product.categoryId,
      orElse: () => GroceryCategory(id: _uncategorized, name: 'Uncategorized'),
    );

    return GroceryListRow(
      title: const Text('Category'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(current.name),
          const SizedBox(width: 4),
          const Icon(CupertinoIcons.chevron_forward),
        ],
      ),
      onTap: () async {
        final options = [
          GroceryCategory(id: _uncategorized, name: 'Uncategorized'),
          ...categories,
        ];
        final picked = await GroceryActionSheetPicker.show<GroceryCategory>(
          context,
          title: 'Category',
          items: options,
          labelOf: (c) => c.name,
          current: current,
          isCurrent: (item, current) => item.id == current.id,
        );
        if (picked == null) return;
        onChanged(picked.id == _uncategorized ? null : picked.id);
      },
    );
  }
}

class _PriceEntryTile extends StatelessWidget {
  const _PriceEntryTile({required this.entry, required this.currencyCode});

  final GroceryPriceEntry entry;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return GroceryListRow(
      title: Text(formatCurrency(entry.price, currencyCode)),
      subtitle: Text(
        '${DateFormat.yMMMd().format(entry.observedAt)} · '
        '${entry.source == 'purchase' ? 'Purchased' : 'Shelf check'}',
      ),
    );
  }
}
