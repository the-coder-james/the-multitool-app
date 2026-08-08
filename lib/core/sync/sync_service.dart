import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/app_database.dart';
import '../db/row_mapping.dart';
import '../supabase/supabase_providers.dart';

/// Optional backup and restore of the local store to Supabase.
///
/// **Scope, stated plainly:** this is a one-way mirror in each direction, not a
/// merge engine. [backup] replaces the server's copy with this device's;
/// [restore] replaces this device's copy with the server's. Neither reconciles
/// concurrent edits, because doing that properly needs per-row change tracking
/// (updated-at clocks or a tombstone log) that the schema does not carry — and
/// a half-built merge that silently drops edits is worse than an explicit
/// replace the user chose.
///
/// The local database stays the source of truth throughout: nothing here runs
/// unless the user asks, and no read path in the app consults the server.
class SyncService {
  SyncService(this._db, this._client);

  final AppDatabase _db;

  /// Null when no backend is configured; every method then reports
  /// [SyncStatus.unavailable] rather than throwing.
  final SupabaseClient? _client;

  /// Tables pushed and pulled, ordered so foreign keys always resolve:
  /// a row's parents are written before it, and deletes run in reverse.
  static const _tableOrder = [
    'grocery_categories',
    'grocery_products',
    'grocery_lists',
    'grocery_list_items',
    'grocery_price_entries',
    'grocery_list_reminders',
    'wifi_scans',
    'wifi_findings',
  ];

  /// Uploads a full snapshot of the local store, replacing the server's copy.
  ///
  /// ⚠️ **Not atomic on the server.** The clear and the re-insert are separate
  /// PostgREST calls, so a connection drop between them leaves the *backup*
  /// partially wiped. Local data is untouched either way — it is the source of
  /// truth and is never read from here — so the failure mode is "your backup is
  /// stale or incomplete", not "you lost data"; re-running a successful backup
  /// fully repairs it. The reported message says the backup failed, which is
  /// the actionable part.
  ///
  /// Making this genuinely atomic needs a server-side transaction (a Postgres
  /// function called via RPC) rather than a sequence of REST calls. Worth doing
  /// before this is relied on as a sole backup; deliberately not built now,
  /// since it moves logic into the backend this migration just stopped
  /// depending on.
  Future<SyncResult> backup() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const SyncResult(SyncStatus.unavailable, 'Sync is not enabled.');
    }

    try {
      final snapshot = await _readLocal();
      var rowCount = 0;

      // Deleted children-first so foreign keys never block the clear, then
      // re-inserted parents-first below.
      for (final table in _tableOrder.reversed) {
        await client.from(table).delete().eq('user_id', userId);
      }

      for (final table in _tableOrder) {
        final rows = snapshot[table] ?? const [];
        if (rows.isEmpty) continue;
        // `user_id` is not stored locally (it would be a constant), so it is
        // attached here on the way out — it is what the server's RLS scopes on.
        await client.from(table).insert([
          for (final row in rows) {...row, 'user_id': userId},
        ]);
        rowCount += rows.length;
      }

      return SyncResult(
        SyncStatus.ok,
        'Backed up $rowCount ${rowCount == 1 ? 'row' : 'rows'}.',
      );
    } on Object catch (e) {
      // Never interpolate the raw exception: for network failures it carries
      // the backend host and port, which has no place in the UI.
      return SyncResult(SyncStatus.failed, _friendlyError(e));
    }
  }

  /// Downloads the server's snapshot, replacing everything on this device.
  ///
  /// Destructive by design and gated behind an explicit confirmation in the UI:
  /// local rows absent from the backup are removed, because the alternative —
  /// merging — is the conflict resolution this deliberately does not attempt.
  Future<SyncResult> restore() async {
    final client = _client;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) {
      return const SyncResult(SyncStatus.unavailable, 'Sync is not enabled.');
    }

    try {
      final remote = <String, List<Map<String, dynamic>>>{};
      for (final table in _tableOrder) {
        final rows = await client.from(table).select().eq('user_id', userId);
        remote[table] = (rows as List).cast<Map<String, dynamic>>();
      }

      final rowCount = await _writeLocal(remote);
      return SyncResult(
        SyncStatus.ok,
        'Restored $rowCount ${rowCount == 1 ? 'row' : 'rows'}.',
      );
    } on Object catch (e) {
      return SyncResult(SyncStatus.failed, _friendlyError(e));
    }
  }

  /// Every local row, keyed by its server table name and shaped for PostgREST.
  Future<Map<String, List<Map<String, dynamic>>>> _readLocal() async {
    return {
      'grocery_categories': [
        for (final r in await _db.select(_db.groceryCategories).get())
          {
            'id': r.id,
            'name': r.name,
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'grocery_products': [
        for (final r in await _db.select(_db.groceryProducts).get())
          {
            'id': r.id,
            'barcode': r.barcode,
            'name': r.name,
            'brand': r.brand,
            'unit': r.unit,
            'image_url': r.imageUrl,
            'off_synced': r.offSynced,
            'category_id': r.categoryId,
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'grocery_lists': [
        for (final r in await _db.select(_db.groceryLists).get())
          {
            'id': r.id,
            'name': r.name,
            'store': r.store,
            'status': r.status,
            'list_date': r.listDate.toIso8601String(),
            'shopped_at': r.shoppedAt?.toIso8601String(),
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'grocery_list_items': [
        for (final r in await _db.select(_db.groceryListItems).get())
          {
            'id': r.id,
            'list_id': r.listId,
            'product_id': r.productId,
            'quantity': r.quantity,
            'price': r.price,
            'checked': r.checked,
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'grocery_price_entries': [
        for (final r in await _db.select(_db.groceryPriceEntries).get())
          {
            'id': r.id,
            'product_id': r.productId,
            'price': r.price,
            'source': r.source,
            'list_item_id': r.listItemId,
            'observed_at': r.observedAt.toIso8601String(),
          },
      ],
      'grocery_list_reminders': [
        for (final r in await _db.select(_db.groceryListReminders).get())
          {
            'id': r.id,
            'list_id': r.listId,
            'trigger_at': r.triggerAt.toIso8601String(),
            'repeat': r.repeat,
            'notification_id': r.notificationId,
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'wifi_scans': [
        for (final r in await _db.select(_db.wifiScans).get())
          {
            'id': r.id,
            'ssid': r.ssid,
            'bssid': r.bssid,
            'security_type': r.securityType,
            'vendor': r.vendor,
            'gateway_ip': r.gatewayIp,
            'verdict': r.verdict,
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
      'wifi_findings': [
        for (final r in await _db.select(_db.wifiFindings).get())
          {
            'id': r.id,
            'scan_id': r.scanId,
            'probe': r.probe,
            'severity': r.severity,
            'status': r.status,
            'title': r.title,
            'detail': r.detail,
            'advice': r.advice,
            // Postgres wants a real array; SQLite held it as a JSON string.
            'matched_ids': decodeStringList(r.matchedIds),
            'created_at': r.createdAt.toIso8601String(),
          },
      ],
    };
  }

  /// Replaces the local store with [remote], in one transaction so a failure
  /// partway cannot leave a half-restored database.
  ///
  /// `@visibleForTesting` rather than private: this and [_readLocal] are
  /// hand-written column lists, the kind of code that silently drifts when a
  /// column is added to `tables.dart` and missed here — and the loss only
  /// surfaces when someone restores. Exposing it lets a test drive the real
  /// path instead of reimplementing it, which would pass while this broke.
  @visibleForTesting
  Future<int> writeLocal(Map<String, List<Map<String, dynamic>>> remote) =>
      _writeLocal(remote);

  /// The local snapshot a backup would upload. See [writeLocal] for why this is
  /// reachable from tests.
  @visibleForTesting
  Future<Map<String, List<Map<String, dynamic>>>> readLocal() => _readLocal();

  Future<int> _writeLocal(Map<String, List<Map<String, dynamic>>> remote) {
    return _db.transaction(() async {
      // Children first: foreign keys are enforced locally (PRAGMA in
      // app_database.dart), so a parent cannot be deleted while a child
      // still points at it.
      await _db.delete(_db.wifiFindings).go();
      await _db.delete(_db.wifiScans).go();
      await _db.delete(_db.groceryListReminders).go();
      await _db.delete(_db.groceryPriceEntries).go();
      await _db.delete(_db.groceryListItems).go();
      await _db.delete(_db.groceryLists).go();
      await _db.delete(_db.groceryProducts).go();
      await _db.delete(_db.groceryCategories).go();

      var count = 0;

      for (final r in remote['grocery_categories'] ?? const []) {
        await _db.into(_db.groceryCategories).insert(
              GroceryCategoriesCompanion.insert(
                id: Value(r['id'] as String),
                name: r['name'] as String,
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['grocery_products'] ?? const []) {
        await _db.into(_db.groceryProducts).insert(
              GroceryProductsCompanion.insert(
                id: Value(r['id'] as String),
                barcode: Value(r['barcode'] as String?),
                name: r['name'] as String,
                brand: Value(r['brand'] as String?),
                unit: Value(r['unit'] as String?),
                imageUrl: Value(r['image_url'] as String?),
                offSynced: Value(r['off_synced'] as bool? ?? false),
                categoryId: Value(r['category_id'] as String?),
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['grocery_lists'] ?? const []) {
        await _db.into(_db.groceryLists).insert(
              GroceryListsCompanion.insert(
                id: Value(r['id'] as String),
                name: r['name'] as String,
                store: Value(r['store'] as String?),
                status: Value(r['status'] as String? ?? 'planned'),
                listDate: DateTime.parse(r['list_date'] as String),
                shoppedAt: Value(
                  r['shopped_at'] == null
                      ? null
                      : DateTime.parse(r['shopped_at'] as String),
                ),
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['grocery_list_items'] ?? const []) {
        await _db.into(_db.groceryListItems).insert(
              GroceryListItemsCompanion.insert(
                id: Value(r['id'] as String),
                listId: r['list_id'] as String,
                productId: r['product_id'] as String,
                quantity: Value((r['quantity'] as num?)?.toDouble() ?? 1),
                price: Value((r['price'] as num?)?.toDouble()),
                checked: Value(r['checked'] as bool? ?? false),
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['grocery_price_entries'] ?? const []) {
        await _db.into(_db.groceryPriceEntries).insert(
              GroceryPriceEntriesCompanion.insert(
                id: Value(r['id'] as String),
                productId: r['product_id'] as String,
                price: (r['price'] as num).toDouble(),
                source: Value(r['source'] as String? ?? 'purchase'),
                listItemId: Value(r['list_item_id'] as String?),
                observedAt: _date(r['observed_at']),
              ),
            );
        count++;
      }

      for (final r in remote['grocery_list_reminders'] ?? const []) {
        await _db.into(_db.groceryListReminders).insert(
              GroceryListRemindersCompanion.insert(
                id: Value(r['id'] as String),
                listId: r['list_id'] as String,
                triggerAt: DateTime.parse(r['trigger_at'] as String),
                repeat: Value(r['repeat'] as String?),
                notificationId: r['notification_id'] as int,
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['wifi_scans'] ?? const []) {
        await _db.into(_db.wifiScans).insert(
              WifiScansCompanion.insert(
                id: Value(r['id'] as String),
                ssid: Value(r['ssid'] as String?),
                bssid: Value(r['bssid'] as String?),
                securityType: Value(r['security_type'] as String?),
                vendor: Value(r['vendor'] as String?),
                gatewayIp: Value(r['gateway_ip'] as String?),
                verdict: r['verdict'] as String,
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      for (final r in remote['wifi_findings'] ?? const []) {
        await _db.into(_db.wifiFindings).insert(
              WifiFindingsCompanion.insert(
                id: Value(r['id'] as String),
                scanId: r['scan_id'] as String,
                probe: r['probe'] as String,
                severity: r['severity'] as String,
                status: r['status'] as String,
                title: r['title'] as String,
                detail: Value(r['detail'] as String?),
                advice: Value(r['advice'] as String?),
                matchedIds: Value(
                  encodeStringList(
                    (r['matched_ids'] as List?)?.cast<String>() ?? const [],
                  ),
                ),
                createdAt: _date(r['created_at']),
              ),
            );
        count++;
      }

      return count;
    });
  }

  /// Timestamps absent from a backup fall back to "now" rather than failing the
  /// restore — a missing `created_at` is cosmetic, losing the row is not.
  static Value<DateTime> _date(Object? raw) => Value(
        raw is String ? DateTime.parse(raw) : DateTime.now(),
      );

  static String _friendlyError(Object error) => switch (error) {
        PostgrestException(:final message) => message,
        AuthException(:final message) => message,
        _ => 'Could not reach the server. Check your connection.',
      };
}

enum SyncStatus { ok, failed, unavailable }

class SyncResult {
  const SyncResult(this.status, this.message);

  final SyncStatus status;
  final String message;

  bool get isOk => status == SyncStatus.ok;
}

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(
    ref.watch(appDatabaseProvider),
    ref.watch(supabaseClientProvider),
  ),
);
