import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:the_multitool/subapps/grocery/data/open_prices_client.dart';

String _body(List<Map<String, dynamic>> items) =>
    jsonEncode({'items': items, 'total': items.length});

Map<String, dynamic> _price(
  double price, {
  String currency = 'PHP',
  String date = '2026-01-19',
  String? store = 'SM Hypermarket',
}) =>
    {
      'price': price,
      'currency': currency,
      'date': date,
      if (store != null) 'location': {'osm_name': store},
    };

void main() {
  group('OpenPricesClient', () {
    test('summarises matching prices', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response(
              _body([_price(96), _price(122), _price(110)]),
              200,
            )),
      );

      final summary =
          await client.lookup(barcode: '4806502720301', currency: 'PHP');

      expect(summary, isNotNull);
      expect(summary!.lowest, 96);
      expect(summary.highest, 122);
      expect(summary.average, closeTo(109.33, 0.01));
      expect(summary.prices, hasLength(3));
    });

    test('an empty result is null, not an empty summary', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response(_body([]), 200)),
      );

      expect(
        await client.lookup(barcode: '4800016641503', currency: 'PHP'),
        isNull,
      );
    });

    test('never mixes currencies even if the filter is ignored', () async {
      // Guards the real risk: comparing a PHP purchase against EUR prices
      // would be worse than showing nothing at all.
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response(
              _body([
                _price(96),
                _price(27.7, currency: 'EUR'),
                _price(104),
              ]),
              200,
            )),
      );

      final summary = await client.lookup(barcode: '4806502720301', currency: 'PHP');

      expect(summary!.prices, hasLength(2));
      expect(summary.highest, 104);
      expect(summary.prices.every((p) => p.currency == 'PHP'), isTrue);
    });

    test('requests the currency filter server-side', () async {
      Uri? seen;
      final client = OpenPricesClient(
        client: MockClient((request) async {
          seen = request.url;
          return http.Response(_body([_price(96)]), 200);
        }),
      );

      await client.lookup(barcode: '4806502720301', currency: 'PHP');

      expect(seen!.queryParameters['product_code'], '4806502720301');
      expect(seen!.queryParameters['currency'], 'PHP');
    });

    test('latest is the newest observation', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response(
              _body([
                _price(96, date: '2024-07-09'),
                _price(122, date: '2026-01-19'),
                _price(110, date: '2025-03-16'),
              ]),
              200,
            )),
      );

      final summary = await client.lookup(barcode: '4806502720301', currency: 'PHP');
      expect(summary!.latest.price, 122);
    });

    test('malformed rows are skipped, not fatal', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response(
              jsonEncode({
                'items': [
                  {'price': 'not-a-number', 'currency': 'PHP', 'date': '2026-01-01'},
                  {'price': 50, 'currency': 'PHP', 'date': 'not-a-date'},
                  _price(96),
                ],
              }),
              200,
            )),
      );

      final summary = await client.lookup(barcode: '4806502720301', currency: 'PHP');
      expect(summary!.prices, hasLength(1));
      expect(summary.lowest, 96);
    });

    test('a missing store is tolerated', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async =>
            http.Response(_body([_price(96, store: null)]), 200)),
      );

      final summary = await client.lookup(barcode: '4806502720301', currency: 'PHP');
      expect(summary!.prices.single.store, isNull);
    });

    test('network failure returns null rather than throwing', () async {
      // This is supplementary data — it must never break product detail.
      final client = OpenPricesClient(
        client: MockClient(
            (request) async => throw http.ClientException('offline')),
      );

      expect(await client.lookup(barcode: '4806502720301', currency: 'PHP'), isNull);
    });

    test('a non-200 response returns null', () async {
      final client = OpenPricesClient(
        client: MockClient((request) async => http.Response('nope', 500)),
      );

      expect(await client.lookup(barcode: '4806502720301', currency: 'PHP'), isNull);
    });
  });
}
