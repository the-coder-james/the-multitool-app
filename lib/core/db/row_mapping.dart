/// Converts drift rows into the `Map<String, dynamic>` shape the model classes'
/// `fromRow` factories already expect.
///
/// Those factories were written against PostgREST's wire format and are used by
/// every screen and a good part of the test suite. Rather than rewrite them —
/// and re-verify every screen — the query layer hands back the same shape it
/// always did, so `GroceryProduct.fromRow` and friends are untouched by the
/// move off Supabase.
///
/// Three conventions have to be reproduced exactly:
///
/// - **snake_case keys.** Drift generates camelCase Dart fields; the factories
///   read `row['image_url']`, `row['off_synced']`, `row['list_date']`.
/// - **ISO-8601 date strings**, not `DateTime`. The factories call
///   `DateTime.parse(row['created_at'] as String)`; handing them a `DateTime`
///   would throw a cast error.
/// - **Nested maps for joins.** A joined query embeds the related row under the
///   Postgres table name, e.g. `row['grocery_products']` — see
///   `GroceryListItem.fromRow` and `GroceryPriceEntry.fromRow`.
library;

import 'dart:convert';

/// Postgres renders `timestamptz` as an ISO-8601 string, which is what the
/// `fromRow` factories parse. Null passes through so nullable columns
/// (`shopped_at`) keep reading as null rather than becoming "null".
String? isoOrNull(DateTime? value) => value?.toIso8601String();

/// Decodes a `jsonb` column stored as text. Returns an empty map for null,
/// empty, or malformed content — settings blobs must never break a screen, and
/// a corrupt one is better read as "no preferences set" than thrown from a
/// provider the UI renders with `.value ?? default`.
Map<String, dynamic> decodeJsonMap(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  try {
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : {};
  } on FormatException {
    return {};
  }
}

/// Decodes `wifi_findings.matched_ids`, which Postgres held as `text[]` and
/// SQLite stores as a JSON array string. Degrades to empty for the same reason
/// as [decodeJsonMap]: advisory ids are supplementary, never load-bearing.
List<String> decodeStringList(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    return decoded is List ? decoded.map((e) => '$e').toList() : const [];
  } on FormatException {
    return const [];
  }
}

/// Encodes a list back to the storage form used by [decodeStringList].
String encodeStringList(List<String> values) => jsonEncode(values);

/// Encodes a settings map back to the storage form used by [decodeJsonMap].
String encodeJsonMap(Map<String, dynamic> value) => jsonEncode(value);
