import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_product.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_repository.dart';
import 'package:the_multitool/subapps/grocery/data/open_food_facts_client.dart';

GroceryProduct _product({String? barcode = '4800016641503'}) => GroceryProduct(
      id: 'p1',
      name: 'Chippy',
      brand: "Jack 'n Jill",
      unit: null,
      barcode: barcode,
      imageUrl: null,
      offSynced: false,
      categoryId: null,
    );

void main() {
  group('BarcodeResolution', () {
    test('a catalog hit is authoritative', () {
      final r = BarcodeResolution(barcode: '123', product: _product());

      expect(r.isKnownProduct, isTrue);
      expect(r.hasOffHit, isFalse);
      expect(r.isMiss, isFalse);
    });

    test('an OFF hit is a hit but not a catalog product', () {
      final r = BarcodeResolution(
        barcode: '123',
        offHit: OffProduct(
          name: 'Shampoo',
          brand: 'Head',
          imageUrl: 'https://img/x.jpg',
          source: 'Open Beauty Facts',
        ),
      );

      expect(r.isKnownProduct, isFalse);
      expect(r.hasOffHit, isTrue);
      expect(r.isMiss, isFalse);
      // The image is a plain hotlink, carried straight through.
      expect(r.offHit!.imageUrl, 'https://img/x.jpg');
    });

    test('neither source means a genuine miss', () {
      final r = BarcodeResolution(barcode: '123');

      expect(r.isMiss, isTrue);
      expect(r.rateLimited, isFalse);
    });

    test('a throttled lookup is a miss that says why', () {
      // Matters because "not found" here does NOT mean the databases lack
      // the product — the user should be able to retry rather than assume.
      final r = BarcodeResolution(barcode: '123', rateLimited: true);

      expect(r.isMiss, isTrue);
      expect(r.rateLimited, isTrue);
    });

    test('the barcode is preserved through every outcome', () {
      // The confirm sheet attaches it so the next scan is a catalog hit.
      for (final r in [
        BarcodeResolution(barcode: '4800016641503', product: _product()),
        BarcodeResolution(barcode: '4800016641503', rateLimited: true),
        BarcodeResolution(barcode: '4800016641503'),
      ]) {
        expect(r.barcode, '4800016641503');
      }
    });
  });
}
