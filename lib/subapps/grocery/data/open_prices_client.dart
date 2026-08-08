import 'dart:convert';

import 'package:http/http.dart' as http;

import 'barcode.dart';

/// A crowd-sourced market price for a barcode, from Open Prices.
class MarketPrice {
  MarketPrice({
    required this.price,
    required this.currency,
    required this.store,
    required this.observedAt,
  });

  final double price;
  final String currency;
  final String? store;
  final DateTime observedAt;
}

/// Aggregate of the market prices found for one product, in a single
/// currency. Only ever built from prices that match the user's own currency —
/// comparing ₱ against € would be worse than showing nothing.
class MarketPriceSummary {
  MarketPriceSummary({required this.prices, required this.currency});

  final List<MarketPrice> prices;
  final String currency;

  double get lowest =>
      prices.map((p) => p.price).reduce((a, b) => a < b ? a : b);

  double get average =>
      prices.map((p) => p.price).reduce((a, b) => a + b) / prices.length;

  double get highest =>
      prices.map((p) => p.price).reduce((a, b) => a > b ? a : b);

  /// Most recent observation first — what a "latest market price" row shows.
  MarketPrice get latest {
    final sorted = [...prices]..sort((a, b) => b.observedAt.compareTo(a.observedAt));
    return sorted.first;
  }

  /// How stale the freshest observation is. Crowd-sourced prices can be years
  /// old, and a two-year-old price is not a market price — the UI says so
  /// rather than quietly implying it's current.
  Duration get age => DateTime.now().difference(latest.observedAt);
}

/// Human-readable staleness for a market observation, e.g. "3 days ago".
///
/// Bucketed by days before months so the label degrades gradually. The
/// previous `age.inDays ~/ 30` collapsed everything under 30 days into "this
/// month", so a 28-day-old price read as current — undercutting the exact
/// intent [MarketPriceSummary.age] documents. Months likewise use `.round()`
/// rather than truncation, which reported 23 months as "1 year ago".
String describeObservationAge(Duration age) {
  final days = age.inDays;
  if (days < 0) return 'just now'; // clock skew; never render a negative age
  if (days == 0) return 'today';
  if (days == 1) return 'yesterday';
  if (days < 7) return '$days days ago';

  if (days < 31) {
    final weeks = (days / 7).floor();
    return weeks == 1 ? 'last week' : '$weeks weeks ago';
  }

  // Average month length: these are approximations by nature, and 30 would
  // drift a full month across a year.
  final months = (days / 30.44).round();
  if (months < 12) return months <= 1 ? 'last month' : '$months months ago';

  final years = (days / 365.25).round();
  return years <= 1 ? 'about a year ago' : 'about $years years ago';
}

/// Open Prices (https://prices.openfoodfacts.org) — the Open Food Facts
/// family's crowd-sourced price database. Free, keyless, read-only here.
///
/// **Coverage is the whole story for this app.** Measured 2026-07: 281,797
/// prices worldwide but only **21 in PHP**, across 13 stores, spanning two
/// years. Realistic Philippine grocery barcodes almost always return nothing.
/// So this is deliberately wired as a *bonus*: product detail shows a market
/// row only on a hit, and renders nothing at all otherwise — never an empty
/// "no market data" state that would be the norm rather than the exception.
///
/// The user's own ledger remains the primary comparison, since it has full
/// coverage of the products they actually buy.
class OpenPricesClient {
  OpenPricesClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _host = 'prices.openfoodfacts.org';

  /// See `open_food_facts_client.dart` for why this is a define rather than a
  /// hardcoded address: `--dart-define=OFF_CONTACT=you@example.com`.
  static const _contact = String.fromEnvironment('OFF_CONTACT');

  // `_contact.isEmpty` is not const-evaluable, hence the `== ''` comparison.
  static const _userAgent = _contact == ''
      ? 'TheMultitoolApp/1.0 (grocery tracker; personal use; no contact set)'
      : 'TheMultitoolApp/1.0 (grocery tracker; personal use; $_contact)';
  static const _timeout = Duration(seconds: 6);

  /// Market prices for [barcode] in [currency], or null when there are none.
  ///
  /// Returns null rather than throwing on any failure: this is supplementary
  /// data, and a lookup problem must never degrade a screen whose primary
  /// content (the user's own price history) loaded fine.
  Future<MarketPriceSummary?> lookup({
    required String barcode,
    required String currency,
  }) async {
    // Mirrors the guard in OpenFoodFactsClient: a non-GTIN payload cannot
    // match a market price, and this client must be safe called directly.
    if (!isLookupableBarcode(barcode)) return null;

    final uri = Uri.https(_host, '/api/v1/prices', {
      'product_code': barcode,
      // Filter server-side: a mixed-currency response can't be aggregated,
      // and the API supports this directly.
      'currency': currency,
      'size': '50',
    });

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'User-Agent': _userAgent}).timeout(_timeout);
    } catch (_) {
      return null;
    }
    if (response.statusCode != 200) return null;

    final List<dynamic> items;
    try {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      items = body['items'] as List<dynamic>? ?? const [];
    } catch (_) {
      return null;
    }
    if (items.isEmpty) return null;

    final prices = <MarketPrice>[];
    for (final item in items.cast<Map<String, dynamic>>()) {
      final price = item['price'];
      final itemCurrency = item['currency'];
      final date = item['date'];
      if (price is! num || itemCurrency is! String || date is! String) continue;

      // Belt-and-braces: never mix currencies even if the filter is ignored.
      if (itemCurrency != currency) continue;

      final observedAt = DateTime.tryParse(date);
      if (observedAt == null) continue;

      final location = item['location'] as Map<String, dynamic>?;
      prices.add(
        MarketPrice(
          price: price.toDouble(),
          currency: itemCurrency,
          store: location?['osm_name'] as String?,
          observedAt: observedAt,
        ),
      );
    }

    if (prices.isEmpty) return null;
    return MarketPriceSummary(prices: prices, currency: currency);
  }
}
