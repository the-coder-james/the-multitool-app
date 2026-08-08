import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_price_entry.dart';
import 'package:the_multitool/subapps/grocery/data/price_comparison.dart';

GroceryPriceEntry _entry(
  double price,
  String date, {
  String source = GroceryPriceEntry.sourcePurchase,
}) =>
    GroceryPriceEntry(
      id: '$price-$date-$source',
      price: price,
      source: source,
      observedAt: DateTime.parse(date),
    );

void main() {
  group('GroceryPriceEntry.isPurchase', () {
    test('only a purchase counts as spend', () {
      expect(_entry(100, '2026-01-01').isPurchase, isTrue);
      expect(
        _entry(200, '2026-01-02',
                source: GroceryPriceEntry.sourceShelfCheck)
            .isPurchase,
        isFalse,
      );
    });

    test('an unrecognised source is not treated as spend', () {
      // `source` is plain text with no CHECK constraint, so a value written
      // outside this app is possible. Excluding it from spend is the safe
      // direction: it understates rather than inventing a purchase.
      expect(_entry(100, '2026-01-01', source: 'imported').isPurchase, isFalse);
      expect(_entry(100, '2026-01-01', source: '').isPurchase, isFalse);
    });
  });

  group('PriceComparison rejects non-purchases', () {
    test('asserts rather than silently averaging a shelf check', () {
      // The failure this prevents: a ₱200 shelf check on a product normally
      // bought at ₱100 rendered "+100% vs your average" and a ₱100 saving,
      // for a purchase that never happened.
      expect(
        () => PriceComparison([
          _entry(100, '2026-01-01'),
          _entry(200, '2026-01-02',
              source: GroceryPriceEntry.sourceShelfCheck),
        ]),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a purchases-only set is accepted and unaffected', () {
      final c = PriceComparison([
        _entry(100, '2026-01-01'),
        _entry(120, '2026-01-02'),
      ]);

      expect(c.latest.price, 120);
      expect(c.average, 110);
    });

    test('filtering by isPurchase produces the correct comparison', () {
      // What product_detail_screen does: the shelf check stays visible in the
      // history list, but never reaches the analysis.
      final all = [
        _entry(100, '2026-01-01'),
        _entry(110, '2026-01-02'),
        _entry(200, '2026-01-03',
            source: GroceryPriceEntry.sourceShelfCheck),
      ];

      final c = PriceComparison(all.where((e) => e.isPurchase).toList());

      // Not 136.67, and latest is the ₱110 actually paid — not the ₱200 seen.
      expect(c.average, closeTo(105, 0.001));
      expect(c.latest.price, 110);
      expect(c.highest, 110, reason: 'the ₱200 shelf check is not a price paid');
      expect(all.length, 3, reason: 'history keeps every observation');
    });
  });
}
