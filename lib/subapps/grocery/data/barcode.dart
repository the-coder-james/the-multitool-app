/// Canonical form for a scanned or typed barcode.
///
/// The problem this solves: a UPC-A barcode and the EAN-13 that represents the
/// same product differ only by a leading zero — `028400017459` vs
/// `0028400017459` are the same tin of chips. Which one a scan yields is not
/// stable: `mobile_scanner` changed behaviour between 6.x and 7.x (issue
/// #1653), reporting UPC-A codes as EAN-13 with the zero prefixed, and a
/// user typing the digits printed under the bars will usually enter the
/// 12-digit form.
///
/// That matters because the catalog matches barcodes as **exact strings**
/// (`.eq('barcode', ...)`, and `unique (user_id, barcode)`), so without
/// normalisation the same product scanned before and after a package upgrade
/// — or scanned once and typed once — becomes two catalog rows with split
/// price history. (The Open Food Facts API happens to normalise server-side,
/// so lookups tolerate either form; our own database does not.)
///
/// Normalising to **GTIN-13** (zero-padded to 13 digits) rather than
/// stripping zeros: it is the superset format, it is what EAN-13 scans
/// already produce, and it keeps genuinely short codes (EAN-8, internal
/// store codes) distinguishable rather than colliding.
library;

/// Digits only, zero-padded to 13 when the code is a UPC-A/GTIN-12 or shorter
/// numeric form that GTIN-13 can represent.
///
/// Leaves anything that isn't a plain 8–13 digit numeric code untouched apart
/// from trimming: QR payloads, alphanumeric codes and store-internal formats
/// are not GTINs and must not be padded into something they aren't.
String normalizeBarcode(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return trimmed;

  // Non-numeric payloads (QR, Code-128 with letters, URLs) aren't GTINs.
  if (!RegExp(r'^\d+$').hasMatch(trimmed)) return trimmed;

  // EAN-8 is its own format, not a short GTIN-13 — padding it would claim a
  // GTIN-13 that belongs to a different product.
  if (trimmed.length == 8) return trimmed;

  // 12-digit UPC-A (and the 11-digit form some readers emit by also dropping
  // the leading zero) are GTIN-13s with leading zeros elided.
  if (trimmed.length < 13 && trimmed.length >= 11) {
    return trimmed.padLeft(13, '0');
  }

  return trimmed;
}

/// True when [a] and [b] denote the same product once normalised — used for
/// reasoning about equivalence, not for querying.
bool barcodesMatch(String a, String b) =>
    normalizeBarcode(a) == normalizeBarcode(b);

/// The only shapes the Open Food Facts product API accepts: GTIN-8/12/13/14.
final _gtin = RegExp(r'^\d{8,14}$');

/// Whether [barcode] may be sent to a product-lookup API.
///
/// [normalizeBarcode] deliberately passes non-GTIN payloads through untouched
/// so store-internal codes stay distinguishable, which means a scan of an
/// arbitrary QR code reaches the catalog as-is. That is correct for storage
/// but not for the network: the lookup clients interpolate the code into a
/// URL *path*, so a payload containing `../` segments would reshape the
/// request (e.g. `../../../../admin/secret` → `/admin/secret.json`). The host
/// is a compile-time constant so this was never SSRF, but the request shape
/// should not be caller-controlled.
///
/// Non-GTIN payloads are also simply not products — sending them burns the
/// 15-request/minute budget on a lookup that cannot hit.
bool isLookupableBarcode(String barcode) => _gtin.hasMatch(barcode);
