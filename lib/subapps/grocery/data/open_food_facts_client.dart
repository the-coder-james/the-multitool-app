import 'dart:convert';

import 'package:http/http.dart' as http;

import 'barcode.dart';

/// A product looked up from the Open Food Facts family by barcode. Null fields
/// mean the database didn't have that data — the confirm sheet lets the user
/// fill them in. [source] names which database answered, so the UI can say
/// where a hit came from.
class OffProduct {
  OffProduct({
    required this.name,
    required this.brand,
    required this.imageUrl,
    this.source,
  });

  final String? name;
  final String? brand;
  final String? imageUrl;
  final String? source;
}

/// Thrown when a database throttles us (HTTP 429/503) rather than answering.
///
/// Distinct from a miss on purpose: the caller should tell the user to wait a
/// moment, not that the product is unknown. Limits are per-IP and per-host —
/// 15 product reads/min for Open Food Facts.
class OffRateLimited implements Exception {
  const OffRateLimited();

  @override
  String toString() => 'Barcode lookup is rate limited; try again shortly.';
}

/// One database in the Open Food Facts family. All three expose the identical
/// v2 API on different hosts, so a miss in one can fall through to the next.
class _OffDatabase {
  const _OffDatabase(this.host, this.label);

  final String host;
  final String label;
}

/// Barcode lookup across the Open Food Facts family (docs/sub-apps/
/// GROCERY_TRACKER.md's "scan → confirm" flow). Read-only, unauthenticated,
/// world-editable databases — a miss is expected and routes to manual entry,
/// not an error.
///
/// Why three hosts rather than one: OFF proper is food-only, so a grocery run
/// full of shampoo, detergent, and toothpaste missed every time. Open Beauty
/// Facts and Open Products Facts cover exactly those and share the same free,
/// keyless API. Ordered food-first since that dominates a grocery basket.
///
/// Philippine coverage is real but partial (verified: Jack 'n Jill Chippy
/// resolves and is tagged `en:philippines`; several other local SKUs miss).
/// Nothing here is PH-specific — the databases are global — but a miss is a
/// normal outcome for local goods, which is why manual entry stays a
/// first-class path rather than a fallback for errors.
///
/// Deliberately not using a paid barcode API: Go-UPC and Barcode Spider have
/// no free tier (Go-UPC starts at $74.95/mo), and this is a single-user app.
class OpenFoodFactsClient {
  OpenFoodFactsClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// OFF requires a custom User-Agent identifying the app, and asks for a
  /// contact address so they can reach out about a misbehaving client.
  ///
  /// **If you fork this, set your own**:
  /// `--dart-define=OFF_CONTACT=you@example.com`. No address is hardcoded
  /// because whoever's address ships in a public repo gets both scraped and
  /// blamed for every fork's traffic. Unset, the User-Agent still names the
  /// app — the part OFF actually enforces — and simply admits there is no
  /// contact rather than pointing at someone who cannot help.
  static const _contact = String.fromEnvironment('OFF_CONTACT');

  // `_contact.isEmpty` is not const-evaluable, hence the `== ''` comparison.
  static const _userAgent = _contact == ''
      ? 'TheMultitoolApp/1.0 (grocery tracker; personal use; no contact set)'
      : 'TheMultitoolApp/1.0 (grocery tracker; personal use; $_contact)';

  /// Per-request cap. A miss chains through every database, so without this a
  /// stalled host would hold the confirm sheet open for the default timeout
  /// three times over.
  static const _timeout = Duration(seconds: 6);

  static const _databases = [
    _OffDatabase('world.openfoodfacts.org', 'Open Food Facts'),
    _OffDatabase('world.openbeautyfacts.org', 'Open Beauty Facts'),
    _OffDatabase('world.openproductsfacts.org', 'Open Products Facts'),
  ];

  /// Returns the first database that knows [barcode], or null if none do.
  ///
  /// Throws [OffRateLimited] if a database throttles us — the caller must not
  /// present that as "product not found".
  Future<OffProduct?> lookup(String barcode) async {
    // [barcode] lands in a URL path below, so anything that isn't a GTIN is
    // refused here as well as at the caller — this client must be safe to
    // call directly.
    if (!isLookupableBarcode(barcode)) return null;

    for (final database in _databases) {
      final product = await _lookupIn(database, barcode);
      if (product != null) return product;
    }
    return null;
  }

  /// A single database's lookup. Network failures return null rather than
  /// throwing: one unreachable host shouldn't abort the remaining lookups or
  /// break a scan that manual entry can still complete. Throttling is the
  /// exception — it throws [OffRateLimited], since retrying elsewhere is
  /// both futile and rude.
  Future<OffProduct?> _lookupIn(_OffDatabase database, String barcode) async {
    final uri = Uri.https(
      database.host,
      '/api/v2/product/$barcode.json',
      {'fields': 'product_name,brands,image_url'},
    );

    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: {'User-Agent': _userAgent}).timeout(_timeout);
    } catch (_) {
      return null;
    }

    // Throttling is not a miss. OFF allows 15 product reads/min/IP (measured:
    // 429s begin around the 12th rapid request) and returns an HTML nginx
    // body, not JSON. Treating that as "product not found" would send the
    // user to manual entry for a product the database actually knows, so
    // surface it instead — and stop, since the next host would very likely
    // throttle too if the user is scanning in bursts.
    if (response.statusCode == 429 || response.statusCode == 503) {
      throw const OffRateLimited();
    }

    // A genuine miss is a 404 with a valid `status: 0` body. Any other
    // non-200 is a transient failure for this host; fall through to the next.
    if (response.statusCode != 200) return null;

    final Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
    if (body['status'] != 1) return null;

    final product = body['product'] as Map<String, dynamic>?;
    if (product == null) return null;

    final name = _nonEmpty(product['product_name']);
    final brand = _nonEmpty(product['brands']);
    final imageUrl = _safeImageUrl(product['image_url']);

    // These databases are world-editable, so a row can exist with every
    // useful field blank. That is worth no more than a miss — keep chaining.
    if (name == null && brand == null && imageUrl == null) return null;

    return OffProduct(
      name: name,
      brand: brand,
      imageUrl: imageUrl,
      source: database.label,
    );
  }

  /// OFF returns `""` for absent text fields as often as it omits them.
  static String? _nonEmpty(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Image hosts these databases actually serve from.
  static const _imageHostSuffixes = [
    'openfoodfacts.org',
    'openbeautyfacts.org',
    'openproductsfacts.org',
  ];

  /// [imageUrl], but only when it points somewhere OFF actually serves.
  ///
  /// The same world-editability noted above applies to this field, and unlike
  /// name and brand it is not merely displayed — it is persisted to
  /// `grocery_products.image_url` as part of a permanent cache and fetched by
  /// `Image.network` on every render that shows the product. An edited record
  /// could therefore point every future catalog render at an arbitrary host,
  /// leaking device IP and browsing timing indefinitely. (There is no XSS
  /// path: Flutter has no HTML renderer and `Image.network` only decodes
  /// images.)
  ///
  /// A rejected URL degrades to null, which every call site already renders
  /// as its placeholder — the same outcome as a record with no image.
  static String? _safeImageUrl(Object? value) {
    final raw = _nonEmpty(value);
    if (raw == null) return null;

    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) return null;

    // Match on host segments, not a substring: `evil-openfoodfacts.org` and
    // `openfoodfacts.org.evil.com` must both fail.
    final host = uri.host.toLowerCase();
    final allowed = _imageHostSuffixes.any(
      (suffix) => host == suffix || host.endsWith('.$suffix'),
    );
    return allowed ? raw : null;
  }
}
