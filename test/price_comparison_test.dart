import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_price_entry.dart';
import 'package:the_multitool/subapps/grocery/data/price_comparison.dart';

GroceryPriceEntry _entry(double price, String date, {String? store}) =>
    GroceryPriceEntry(
      id: '$price-$date',
      price: price,
      source: 'purchase',
      observedAt: DateTime.parse(date),
      store: store,
    );

void main() {
  group('PriceComparison', () {
    test('latest is chronological, not input order', () {
      final c = PriceComparison([
        _entry(50, '2026-03-01'),
        _entry(70, '2026-01-01'),
      ]);

      expect(c.latest.price, 50);
    });

    test('lowest/average/highest across all entries', () {
      final c = PriceComparison([
        _entry(40, '2026-01-01'),
        _entry(50, '2026-02-01'),
        _entry(60, '2026-03-01'),
      ]);

      expect(c.lowest, 40);
      expect(c.average, 50);
      expect(c.highest, 60);
    });

    test('latestVsPriorAverage compares against everything before it', () {
      final c = PriceComparison([
        _entry(40, '2026-01-01'),
        _entry(60, '2026-02-01'),
        _entry(75, '2026-03-01'),
      ]);

      // Prior average is (40+60)/2 = 50; 75 is 50% above it.
      expect(c.latestVsPriorAverage, closeTo(0.5, 1e-9));
    });

    test('a cheaper latest price reads as negative', () {
      final c = PriceComparison([
        _entry(100, '2026-01-01'),
        _entry(80, '2026-02-01'),
      ]);

      expect(c.latestVsPriorAverage, closeTo(-0.2, 1e-9));
    });

    test('no comparison from a single purchase', () {
      expect(PriceComparison([_entry(50, '2026-01-01')]).latestVsPriorAverage,
          isNull);
    });

    test('a zero prior average yields null, not infinity', () {
      final c = PriceComparison([
        _entry(0, '2026-01-01'),
        _entry(50, '2026-02-01'),
      ]);

      expect(c.latestVsPriorAverage, isNull);
    });

    group('byStore', () {
      test('groups per store, cheapest average first', () {
        final c = PriceComparison([
          _entry(100, '2026-01-01', store: 'SM'),
          _entry(90, '2026-02-01', store: 'SM'),
          _entry(70, '2026-01-15', store: 'Puregold'),
        ]);

        final stats = c.byStore;
        expect(stats.map((s) => s.store), ['Puregold', 'SM']);
        expect(stats.first.average, 70);
        expect(stats.last.average, 95);
        expect(stats.last.count, 2);
      });

      test('storeless entries group under a null bucket, never dropped', () {
        final c = PriceComparison([
          _entry(50, '2026-01-01'),
          _entry(60, '2026-02-01', store: 'SM'),
        ]);

        expect(c.byStore, hasLength(2));
        expect(
          c.byStore.map((s) => s.store).toSet(),
          {null, 'SM'},
        );
      });

      test('latest per store is the newest, not the last in the list', () {
        final c = PriceComparison([
          _entry(90, '2026-03-01', store: 'SM'),
          _entry(100, '2026-01-01', store: 'SM'),
        ]);

        expect(c.byStore.single.latest, 90);
      });
    });

    test('cheapestStore needs at least two stores to be meaningful', () {
      final single = PriceComparison([
        _entry(50, '2026-01-01', store: 'SM'),
        _entry(60, '2026-02-01', store: 'SM'),
      ]);
      expect(single.cheapestStore, isNull);

      final multi = PriceComparison([
        _entry(50, '2026-01-01', store: 'SM'),
        _entry(40, '2026-02-01', store: 'Puregold'),
      ]);
      expect(multi.cheapestStore?.store, 'Puregold');
    });

    test('potentialSaving is the gap to the cheapest store, when positive', () {
      final c = PriceComparison([
        _entry(40, '2026-01-01', store: 'Puregold'),
        _entry(60, '2026-02-01', store: 'SM'),
      ]);

      // Latest (60 at SM) vs cheapest average (40 at Puregold).
      expect(c.potentialSaving, closeTo(20, 1e-9));
    });

    test('no saving reported when the latest already is the cheapest', () {
      final c = PriceComparison([
        _entry(60, '2026-01-01', store: 'SM'),
        _entry(40, '2026-02-01', store: 'Puregold'),
      ]);

      expect(c.potentialSaving, isNull);
    });
  });
}
