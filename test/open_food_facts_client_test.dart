import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:the_multitool/subapps/grocery/data/open_food_facts_client.dart';

/// A real OFF-shaped hit body.
///
/// [image] defaults to a real OFF image host because the client drops URLs
/// served from anywhere else — these records are world-editable, so the image
/// URL is attacker-controllable and is validated before it can be persisted.
String _hit({
  String? name = 'Chippy',
  String? brand = "Jack 'n Jill",
  String? image = 'https://images.openfoodfacts.org/images/chippy.jpg',
}) =>
    jsonEncode({
      'status': 1,
      'product': {
        'product_name': name,
        'brands': brand,
        'image_url': image,
      },
    });

/// OFF answers a miss with HTTP 404 *and* a valid `status: 0` body.
final _miss = jsonEncode({'status': 0, 'status_verbose': 'product not found'});

void main() {
  group('OpenFoodFactsClient', () {
    test('returns the first database that has the product', () async {
      final hosts = <String>[];
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          hosts.add(request.url.host);
          return http.Response(_hit(), 200);
        }),
      );

      final product = await client.lookup('4800016641503');

      expect(product?.name, 'Chippy');
      expect(product?.source, 'Open Food Facts');
      // Food is queried first and stops the chain — no wasted requests.
      expect(hosts, ['world.openfoodfacts.org']);
    });

    test('falls through to beauty/products when food misses', () async {
      final hosts = <String>[];
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          hosts.add(request.url.host);
          if (request.url.host == 'world.openbeautyfacts.org') {
            return http.Response(_hit(name: 'Shampoo', brand: 'Head'), 200);
          }
          return http.Response(_miss, 404);
        }),
      );

      final product = await client.lookup('3600542525572');

      expect(product?.name, 'Shampoo');
      expect(product?.source, 'Open Beauty Facts');
      expect(hosts, [
        'world.openfoodfacts.org',
        'world.openbeautyfacts.org',
      ]);
    });

    test('returns null when every database misses', () async {
      final hosts = <String>[];
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          hosts.add(request.url.host);
          return http.Response(_miss, 404);
        }),
      );

      expect(await client.lookup('0000000000000'), isNull);
      // All three are tried before giving up and routing to manual entry.
      expect(hosts, hasLength(3));
    });

    test('treats an all-blank row as a miss and keeps chaining', () async {
      // Real behaviour: Open Beauty Facts row 4305615979557 exists with no
      // name, no brand and no image. That is worth no more than a miss.
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          if (request.url.host == 'world.openfoodfacts.org') {
            return http.Response(_hit(name: '', brand: '', image: ''), 200);
          }
          if (request.url.host == 'world.openproductsfacts.org') {
            return http.Response(_hit(name: 'Detergent'), 200);
          }
          return http.Response(_miss, 404);
        }),
      );

      final product = await client.lookup('4902430698399');

      expect(product?.name, 'Detergent');
      expect(product?.source, 'Open Products Facts');
    });

    test('keeps an image-only hit rather than discarding it', () async {
      // Also real: OBF 3701154700415 has an image but no name/brand. The
      // photo is still worth prefilling — the user types the name.
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          if (request.url.host == 'world.openfoodfacts.org') {
            return http.Response(
              _hit(
                name: null,
                brand: null,
                image: 'https://images.openbeautyfacts.org/images/x.jpg',
              ),
              200,
            );
          }
          return http.Response(_miss, 404);
        }),
      );

      final product = await client.lookup('3701154700415');

      expect(
        product?.imageUrl,
        'https://images.openbeautyfacts.org/images/x.jpg',
      );
      expect(product?.name, isNull);
    });

    test('a failing host does not abort the remaining lookups', () async {
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          if (request.url.host == 'world.openfoodfacts.org') {
            throw http.ClientException('connection reset');
          }
          return http.Response(_hit(name: 'Soap'), 200);
        }),
      );

      expect((await client.lookup('4800016641503'))?.name, 'Soap');
    });

    test('a 429 throws rather than masquerading as a miss', () async {
      // Measured live: OFF allows ~15 product reads/min/IP and answers 429
      // with an nginx HTML body. Reporting that as "not found" would send the
      // user to manual entry for a product the database actually knows.
      final hosts = <String>[];
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          hosts.add(request.url.host);
          return http.Response(
            '<html><head><title>429 Too Many Requests</title></head></html>',
            429,
          );
        }),
      );

      await expectLater(
        client.lookup('4800016641503'),
        throwsA(isA<OffRateLimited>()),
      );
      // Stops at the first throttle instead of hammering the siblings.
      expect(hosts, ['world.openfoodfacts.org']);
    });

    test('a 503 is treated as throttling too', () async {
      final client = OpenFoodFactsClient(
        client: MockClient((request) async => http.Response('busy', 503)),
      );

      await expectLater(
        client.lookup('4800016641503'),
        throwsA(isA<OffRateLimited>()),
      );
    });

    test('identifies the app in the User-Agent, as OFF requires', () async {
      String? agent;
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          agent = request.headers['User-Agent'];
          return http.Response(_hit(), 200);
        }),
      );

      await client.lookup('4800016641503');
      // Naming the app is the part OFF enforces, and the only part this repo
      // can guarantee. The contact is a --dart-define (OFF_CONTACT) each fork
      // sets for itself; no address is hardcoded, because whoever's shipped in
      // a public repo gets scraped and blamed for every fork's traffic.
      expect(agent, contains('TheMultitoolApp/'));

      // Assert against the define rather than a fixed string, so this passes
      // both for a plain checkout and for a fork that has set its own contact.
      const contact = String.fromEnvironment('OFF_CONTACT');
      expect(
        agent,
        contains(contact == '' ? 'no contact set' : contact),
        reason: 'the User-Agent should carry whatever contact was built in',
      );
    });

    test('malformed JSON is swallowed like a miss', () async {
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          if (request.url.host == 'world.openfoodfacts.org') {
            return http.Response('<html>502 Bad Gateway</html>', 200);
          }
          return http.Response(_miss, 404);
        }),
      );

      expect(await client.lookup('4800016641503'), isNull);
    });

    test('a non-GTIN payload never reaches the network', () async {
      // The payload is interpolated into the request path, so it must be
      // refused before the request is built — not merely sanitised in it.
      var called = false;
      final client = OpenFoodFactsClient(
        client: MockClient((request) async {
          called = true;
          return http.Response(_hit(), 200);
        }),
      );

      expect(await client.lookup('../../../../admin/secret'), isNull);
      expect(called, isFalse);
    });

    group('image_url validation', () {
      /// Builds a client whose only database answers with [image].
      OpenFoodFactsClient clientServing(String image) => OpenFoodFactsClient(
            client: MockClient(
              (request) async => http.Response(_hit(image: image), 200),
            ),
          );

      test('keeps an image served by the OFF family', () async {
        for (final url in [
          'https://images.openfoodfacts.org/images/x.jpg',
          'https://static.openbeautyfacts.org/images/x.jpg',
          'https://openproductsfacts.org/images/x.jpg',
        ]) {
          expect((await clientServing(url).lookup('4800016641503'))?.imageUrl,
              url);
        }
      });

      test('drops an image pointing anywhere else', () async {
        // These records are world-editable, and the URL is persisted and then
        // fetched on every render — a poisoned one is a permanent beacon.
        for (final url in [
          'https://evil.example.com/beacon.jpg',
          'http://images.openfoodfacts.org/x.jpg', // not https
          'https://openfoodfacts.org.evil.com/x.jpg', // suffix, not host
          'https://evil-openfoodfacts.org/x.jpg', // substring, not segment
          'not-a-url',
        ]) {
          expect(
            (await clientServing(url).lookup('4800016641503'))?.imageUrl,
            isNull,
            reason: 'should have rejected $url',
          );
        }
      });

      test('a rejected image still yields the product', () async {
        // Dropping the image must not discard a hit whose name and brand are
        // perfectly usable.
        final product = await clientServing('https://evil.example.com/x.jpg')
            .lookup('4800016641503');

        expect(product?.name, 'Chippy');
        expect(product?.imageUrl, isNull);
      });
    });
  });
}
