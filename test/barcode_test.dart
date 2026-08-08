import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/barcode.dart';

void main() {
  group('normalizeBarcode', () {
    test('pads a 12-digit UPC-A to GTIN-13', () {
      // The real case: mobile_scanner 7.x reports UPC-A as EAN-13 with a
      // leading zero, 6.x did not, and a user typing the digits under the
      // bars enters the 12-digit form.
      expect(normalizeBarcode('028400017459'), '0028400017459');
    });

    test('leaves an already-13-digit EAN-13 alone', () {
      expect(normalizeBarcode('0028400017459'), '0028400017459');
      expect(normalizeBarcode('4800016641503'), '4800016641503');
    });

    test('the two forms of one product converge', () {
      expect(
        normalizeBarcode('028400017459'),
        normalizeBarcode('0028400017459'),
      );
      expect(barcodesMatch('028400017459', '0028400017459'), isTrue);
    });

    test('pads an 11-digit code, which some readers emit', () {
      expect(normalizeBarcode('28400017459'), '0028400017459');
    });

    test('EAN-8 is left intact, never padded', () {
      // EAN-8 is its own format; padding would claim a GTIN-13 belonging to
      // a completely different product.
      expect(normalizeBarcode('96385074'), '96385074');
    });

    test('non-numeric payloads pass through untouched', () {
      // QR codes, Code-128 with letters, URLs — not GTINs.
      expect(normalizeBarcode('ABC-123'), 'ABC-123');
      expect(
        normalizeBarcode('https://example.com/p/1'),
        'https://example.com/p/1',
      );
    });

    test('whitespace is trimmed', () {
      expect(normalizeBarcode('  0028400017459  '), '0028400017459');
      expect(normalizeBarcode(' 028400017459 '), '0028400017459');
    });

    test('empty input stays empty', () {
      expect(normalizeBarcode(''), '');
      expect(normalizeBarcode('   '), '');
    });

    test('longer numeric codes (GTIN-14 cases) are not truncated', () {
      expect(normalizeBarcode('10028400017459'), '10028400017459');
    });

    test('distinct products do not collide', () {
      expect(barcodesMatch('4800016641503', '4800016641504'), isFalse);
      // An EAN-8 must not be treated as the padded GTIN-13 of another code.
      expect(barcodesMatch('96385074', '0000096385074'), isFalse);
    });
  });

  group('isLookupableBarcode', () {
    test('accepts the GTIN lengths the OFF API serves', () {
      expect(isLookupableBarcode('96385074'), isTrue); // EAN-8
      expect(isLookupableBarcode('028400017459'), isTrue); // UPC-A
      expect(isLookupableBarcode('4800016641503'), isTrue); // EAN-13
      expect(isLookupableBarcode('12345678901234'), isTrue); // GTIN-14
    });

    test('rejects payloads that would reshape the request path', () {
      // The reason this guard exists: normalizeBarcode passes non-numeric
      // payloads through untouched, and the lookup clients interpolate the
      // result into a URL path. Left unguarded, this rewrites the request to
      // https://world.openfoodfacts.org/admin/secret.json.
      expect(isLookupableBarcode('../../../../admin/secret'), isFalse);
      expect(isLookupableBarcode('../../etc/passwd'), isFalse);
      expect(isLookupableBarcode('https://evil.example.com/x'), isFalse);
    });

    test('rejects non-GTIN payloads a scanner can still produce', () {
      // mobile_scanner is constructed with default formats, so rawValue can
      // be any symbology's payload — QR included.
      expect(isLookupableBarcode('STORE-INTERNAL-42'), isFalse);
      expect(isLookupableBarcode(''), isFalse);
      expect(isLookupableBarcode('1234567'), isFalse); // too short
      expect(isLookupableBarcode('123456789012345'), isFalse); // too long
      expect(isLookupableBarcode('4800016641503 '), isFalse); // untrimmed
    });

    test('a rejected payload is still a valid catalog key', () {
      // Rejection governs the network only. A store-internal code must still
      // normalise and match itself, since the user can save it by hand.
      expect(normalizeBarcode('STORE-INTERNAL-42'), 'STORE-INTERNAL-42');
      expect(barcodesMatch('STORE-INTERNAL-42', 'STORE-INTERNAL-42'), isTrue);
    });
  });
}
