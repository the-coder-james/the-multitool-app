import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/currency.dart';
import '../data/grocery_repository.dart';
import '../data/time_bucket.dart';
import '../theme/grocery_chart.dart';
import '../theme/grocery_widgets.dart';

/// Spending trends: totals over time (chart), per-store breakdown, and top
/// products by spend — all derived from `grocery_price_entries` purchases
/// (docs/sub-apps/GROCERY_TRACKER.md's Analytics section). Nav bar's
/// **Analytics** tab.
///
/// Stateful for the day/month/year toggle only; all data still comes from
/// `groceryAnalyticsProvider`, and regrouping happens in-memory rather than
/// re-querying.
class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  var _bucket = TimeBucket.month;

  @override
  Widget build(BuildContext context) {
    final analytics = ref.watch(groceryAnalyticsProvider);
    final currencyCode = ref.watch(groceryCurrencyProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Analytics')),
      body: analytics.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) =>
            Center(child: Text('Failed to load analytics: $error')),
        data: (analytics) {
          if (analytics.purchases.isEmpty) {
            return const Center(
              child: Text('No purchases yet — prices you record show up here.'),
            );
          }

          final points = bucketSeries(
            [for (final p in analytics.purchases) (p.observedAt, p.price)],
            _bucket,
          );
          final byStore = analytics.byStore;
          final topProducts = analytics.topProductsBySpend();

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total spend',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatCurrency(analytics.totalSpend, currencyCode),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Spend over time',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    TimeBucketToggle(
                      value: _bucket,
                      onChanged: (bucket) => setState(() => _bucket = bucket),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: BucketedChart.bars(
                        points: points,
                        bucket: _bucket,
                        currencyFormatter: (value) =>
                            formatCurrency(value, currencyCode),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              GroceryListSection(
                header: const Text('Spend by store'),
                children: [
                  for (final store in byStore)
                    GroceryListRow(
                      title: Text(store.store),
                      trailing: Text(formatCurrency(store.total, currencyCode)),
                    ),
                ],
              ),
              GroceryListSection(
                header: const Text('Top products'),
                children: [
                  for (final product in topProducts)
                    GroceryListRow(
                      title: Text(product.productName),
                      subtitle: Text('${product.purchaseCount} purchase(s)'),
                      trailing:
                          Text(formatCurrency(product.total, currencyCode)),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
