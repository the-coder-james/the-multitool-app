import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/core/db/app_database.dart'
    hide
        GroceryCategory,
        GroceryList,
        GroceryListItem,
        GroceryListReminder,
        GroceryPriceEntry,
        GroceryProduct;
import 'package:the_multitool/core/sync/sync_service.dart';

/// Backup → restore, driven through the real `SyncService` code with the
/// network stubbed out at the seam.
///
/// `_readLocal` and `_writeLocal` are hand-written column lists on both sides of
/// a serialization boundary — the classic place for a field to go missing. A
/// column added to `tables.dart` but forgotten in the backup payload loses user
/// data, and only at restore time, on someone's real device.
///
/// The round-trip catches exactly that: seed the database, read a snapshot,
/// wipe, write it back, and assert the data survived. Anything dropped from
/// either half fails here rather than in production.
void main() {
  late AppDatabase db;
  late SyncService sync;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    sync = SyncService(db, null);
  });

  tearDown(() => db.close());

  /// One row in every table, with every nullable field populated — a null would
  /// round-trip as null whether or not the column was carried at all, so the
  /// test would pass on a dropped column.
  Future<void> seed() async {
    await db.into(db.groceryCategories).insert(
          GroceryCategoriesCompanion.insert(
            id: const Value('cat-1'),
            name: 'Dairy',
          ),
        );
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(
            id: const Value('prod-1'),
            barcode: const Value('4800000000017'),
            name: 'Milk',
            brand: const Value('Alaska'),
            unit: const Value('L'),
            imageUrl: const Value('file:///photos/milk.jpg'),
            offSynced: const Value(true),
            categoryId: const Value('cat-1'),
          ),
        );
    await db.into(db.groceryLists).insert(
          GroceryListsCompanion.insert(
            id: const Value('list-1'),
            name: 'Weekly',
            store: const Value('Puregold'),
            status: const Value('done'),
            listDate: DateTime.utc(2026, 8, 2, 9),
            shoppedAt: Value(DateTime.utc(2026, 8, 2, 11, 30)),
          ),
        );
    await db.into(db.groceryListItems).insert(
          GroceryListItemsCompanion.insert(
            id: const Value('item-1'),
            listId: 'list-1',
            productId: 'prod-1',
            quantity: const Value(2),
            price: const Value(85.5),
            checked: const Value(true),
          ),
        );
    await db.into(db.groceryPriceEntries).insert(
          GroceryPriceEntriesCompanion.insert(
            id: const Value('price-1'),
            productId: 'prod-1',
            price: 85.5,
            listItemId: const Value('item-1'),
            observedAt: Value(DateTime.utc(2026, 8, 2, 9, 15)),
          ),
        );
    await db.into(db.groceryListReminders).insert(
          GroceryListRemindersCompanion.insert(
            id: const Value('rem-1'),
            listId: 'list-1',
            triggerAt: DateTime.utc(2026, 8, 2, 8),
            repeat: const Value('weekly'),
            notificationId: 12345,
          ),
        );
    await db.into(db.wifiScans).insert(
          WifiScansCompanion.insert(
            id: const Value('scan-1'),
            ssid: const Value('HomeNet'),
            bssid: const Value('aa:bb:cc:dd:ee:ff'),
            securityType: const Value('personal'),
            vendor: const Value('Acme'),
            gatewayIp: const Value('192.168.1.1'),
            verdict: 'caution',
          ),
        );
    await db.into(db.wifiFindings).insert(
          WifiFindingsCompanion.insert(
            id: const Value('find-1'),
            scanId: 'scan-1',
            probe: 'dns',
            severity: 'medium',
            status: 'fail',
            title: 'DNS hijack suspected',
            detail: const Value('Resolver returned an unexpected address.'),
            advice: const Value('Use a trusted resolver.'),
            matchedIds: const Value('["DNS-HIJACK","OPEN-RESOLVER"]'),
          ),
        );
  }

  test('a full round-trip preserves every field', () async {
    await seed();

    // The snapshot a backup would upload, then the restore that consumes it.
    final snapshot = await sync.readLocal();
    final written = await sync.writeLocal(snapshot);

    expect(written, 8, reason: 'one row per table');

    final product = await db.select(db.groceryProducts).getSingle();
    expect(product.id, 'prod-1');
    expect(product.barcode, '4800000000017');
    expect(product.brand, 'Alaska');
    expect(product.unit, 'L');
    expect(product.imageUrl, 'file:///photos/milk.jpg');
    expect(product.offSynced, isTrue);
    expect(product.categoryId, 'cat-1');

    final list = await db.select(db.groceryLists).getSingle();
    expect(list.store, 'Puregold');
    expect(list.status, 'done');
    expect(list.shoppedAt, isNotNull);
    // Compared as an instant, not as a zone representation: drift hands back
    // local-zone `DateTime`s, so the round-tripped value is the same moment
    // wearing a different offset. `isAtSameMomentAs` is the real invariant —
    // equality here would fail on every machine outside UTC.
    expect(
      list.listDate.isAtSameMomentAs(DateTime.utc(2026, 8, 2, 9)),
      isTrue,
      reason: 'planned date must survive the round-trip as the same instant',
    );

    final item = await db.select(db.groceryListItems).getSingle();
    expect(item.quantity, 2);
    expect(item.price, 85.5);
    expect(item.checked, isTrue);

    final entry = await db.select(db.groceryPriceEntries).getSingle();
    expect(entry.price, 85.5);
    expect(entry.listItemId, 'item-1');
    expect(entry.source, 'purchase');

    final reminder = await db.select(db.groceryListReminders).getSingle();
    expect(reminder.repeat, 'weekly');
    // This id is what cancels the scheduled OS notification; losing it orphans
    // a notification the app can no longer turn off.
    expect(reminder.notificationId, 12345);

    final scan = await db.select(db.wifiScans).getSingle();
    expect(scan.ssid, 'HomeNet');
    expect(scan.bssid, 'aa:bb:cc:dd:ee:ff');
    expect(scan.securityType, 'personal');
    expect(scan.vendor, 'Acme');
    expect(scan.gatewayIp, '192.168.1.1');
    expect(scan.verdict, 'caution');

    final finding = await db.select(db.wifiFindings).getSingle();
    expect(finding.detail, 'Resolver returned an unexpected address.');
    expect(finding.advice, 'Use a trusted resolver.');
    // Postgres holds this as `text[]` and SQLite as a JSON string, so it
    // crosses a type boundary in both directions.
    expect(finding.matchedIds, '["DNS-HIJACK","OPEN-RESOLVER"]');
  });

  test('the backup payload carries every column in the schema', () async {
    await seed();

    final snapshot = await sync.readLocal();

    // Derived from the schema rather than hand-listed, so adding a column to
    // `tables.dart` and forgetting it in `_readLocal` fails here instead of
    // silently dropping that field from every future backup.
    //
    // `user_id` is the one legitimate difference: it doesn't exist locally and
    // is attached at upload time.
    const localOnly = {'profiles', 'subapp_settings'};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (localOnly.contains(name)) continue;

      final rows = snapshot[name];
      expect(rows, isNotNull, reason: '$name is missing from the backup');
      expect(rows, isNotEmpty, reason: '$name was seeded but came back empty');

      final backedUp = rows!.first.keys.toSet();
      final expected = table.$columns.map((c) => c.name).toSet();
      expect(
        expected.difference(backedUp),
        isEmpty,
        reason: '$name has columns missing from the backup payload',
      );
    }
  });

  test('the backup payload carries user_id on no row', () async {
    await seed();

    final snapshot = await sync.readLocal();

    // `user_id` is attached during upload, not stored locally. If it leaked
    // into the payload here it would be a stale value from another account.
    for (final rows in snapshot.values) {
      for (final row in rows) {
        expect(row.containsKey('user_id'), isFalse);
      }
    }
  });

  test('restoring twice is idempotent', () async {
    await seed();
    final snapshot = await sync.readLocal();

    await sync.writeLocal(snapshot);
    await sync.writeLocal(snapshot);

    // Ids come from the backup, so a restore that failed to clear first would
    // collide on the primary key rather than silently duplicate.
    expect(await db.select(db.groceryProducts).get(), hasLength(1));
    expect(await db.select(db.wifiFindings).get(), hasLength(1));
  });

  test('an empty backup clears local data rather than failing', () async {
    await seed();

    expect(await sync.writeLocal(const {}), 0);
    expect(await db.select(db.groceryProducts).get(), isEmpty);
    expect(await db.select(db.wifiScans).get(), isEmpty);
  });

  test('the restored graph keeps its foreign keys intact', () async {
    await seed();
    await sync.writeLocal(await sync.readLocal());

    await (db.delete(db.groceryLists)..where((t) => t.id.equals('list-1'))).go();

    // Cascades still fire, so parents were re-linked and not merely re-inserted
    // as detached rows.
    expect(await db.select(db.groceryListItems).get(), isEmpty);
    expect(await db.select(db.groceryListReminders).get(), isEmpty);
    // Price history is `on delete set null` — spend must survive the trip.
    final entries = await db.select(db.groceryPriceEntries).get();
    expect(entries, hasLength(1));
    expect(entries.single.listItemId, isNull);
  });
}
