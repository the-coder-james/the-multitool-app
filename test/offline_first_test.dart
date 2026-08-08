import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// Drift's generated row classes share names with the hand-written models this
// file asserts against; hidden so the model names win.
import 'package:the_multitool/core/db/app_database.dart'
    hide
        GroceryCategory,
        GroceryList,
        GroceryListItem,
        GroceryListReminder,
        GroceryPriceEntry,
        GroceryProduct;
import 'package:the_multitool/core/profile/profile_repository.dart';
import 'package:the_multitool/core/supabase/supabase_providers.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_list_reminder.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_notification_service.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_price_entry.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_repository.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_settings.dart';
import 'package:the_multitool/subapps/wifi/data/wifi_assessment.dart';
import 'package:the_multitool/subapps/wifi/data/wifi_repository.dart';

/// The core offline-first guarantee: every repository works with **no Supabase
/// at all**.
///
/// `Supabase.initialize` is never called here, so `supabaseReady` stays false
/// and `supabaseClientProvider` yields null. Any code path that still reached
/// for a client — or for `auth.currentUser!.id`, as three repositories used to
/// — throws in this file rather than on a user's device in airplane mode.
/// Stands in for the real notification service, which reaches for an iOS
/// platform binding that does not exist under `flutter test`.
///
/// Unrelated to the storage migration: `createList` schedules a reminder, so
/// without this every list-creating test fails inside the plugin rather than on
/// anything this file is asserting.
class _StubNotifications implements GroceryNotificationService {
  @override
  Future<bool> isInFuture(DateTime triggerAt, String timezoneName) async =>
      true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule({
    required int notificationId,
    required String listName,
    required DateTime triggerAt,
    required String timezoneName,
    ReminderRepeat? repeat,
  }) async {}

  @override
  Future<void> cancel(int notificationId) async {}

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        groceryRepositoryProvider.overrideWith(
          (ref) => GroceryRepository(db, null, _StubNotifications()),
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    db.close();
  });

  test('no Supabase client exists when it was never initialized', () {
    expect(supabaseReady, isFalse);
    expect(container.read(supabaseClientProvider), isNull);
    expect(container.read(currentSessionProvider), isNull);
    expect(
      container.read(syncEnabledProvider),
      isFalse,
      reason: 'sync is off, but the app must still work',
    );
  });

  test('the profile is readable and writable with no account', () async {
    final repo = container.read(profileRepositoryProvider);

    // Previously this went through `auth.currentUser!.id`, which throws
    // outright when signed out — the profile screen was unreachable offline.
    expect(await repo.fetch(), isNotNull);

    await repo.updateDisplayName('Paps');
    expect((await repo.fetch())?['display_name'], 'Paps');

    await repo.updateSetting('theme', 'dark');
    expect((await repo.fetch())?['settings'], {'theme': 'dark'});
  });

  test('settings survive a second write without dropping the first', () async {
    final repo = container.read(profileRepositoryProvider);

    await repo.updateSetting('theme', 'dark');
    await repo.updateSetting('currency', 'PHP');

    // Read-modify-write: the second setting must merge, not replace.
    expect(
      (await repo.fetch())?['settings'],
      {'theme': 'dark', 'currency': 'PHP'},
    );
  });

  group('grocery works end to end offline', () {
    late GroceryRepository repo;

    setUp(() => repo = container.read(groceryRepositoryProvider));

    test('a full shopping trip, from catalog to analytics', () async {
      final productId = await repo.createCatalogProduct(
        name: 'Milk',
        barcode: '4800000000017',
      );
      final list = await repo.createList(
        name: 'Weekly',
        store: 'Puregold',
        listDate: DateTime.now().add(const Duration(days: 1)),
      );

      await repo.addItem(
        listId: list.id,
        productId: productId,
        quantity: 2,
        price: 85,
      );

      final items = await repo.fetchItems(list.id);
      expect(items, hasLength(1));
      expect(items.single.product.name, 'Milk',
          reason: 'the joined product must come back with the item');
      expect(items.single.subtotal, 170);

      // Adding a priced item writes the ledger row Analytics reads.
      final purchases = await repo.fetchAnalyticsPurchases();
      expect(purchases, hasLength(1));
      expect(purchases.single.productName, 'Milk');
      expect(
        purchases.single.store,
        'Puregold',
        reason: 'store is joined through list_item_id, two levels out',
      );
    });

    test('the catalog carries each product last known price', () async {
      final productId = await repo.createCatalogProduct(name: 'Rice');
      final list = await repo.createList(
        name: 'Weekly',
        listDate: DateTime.now(),
      );
      await repo.addItem(listId: list.id, productId: productId, price: 60);
      await repo.addItem(listId: list.id, productId: productId, price: 65);

      final catalog = await repo.fetchCatalog();
      expect(catalog, hasLength(1));
      final (product, lastPrice) = catalog.single;
      expect(product.name, 'Rice');
      // Two entries exist; the newest must win, not an arbitrary one. These
      // land in the same second, which is the case a MAX(observed_at) GROUP BY
      // gets wrong — timestamps are stored as Unix seconds, so they tie.
      expect(lastPrice?.price, 65);
    });

    test('a same-second price correction wins over the earlier one', () async {
      final productId = await repo.createCatalogProduct(name: 'Sugar');
      final at = DateTime(2026, 8, 8, 10, 30);

      // Identical timestamps, written in order: the later row is the
      // correction and must be what the catalog shows.
      for (final price in [999.0, 45.0]) {
        await db.into(db.groceryPriceEntries).insert(
              GroceryPriceEntriesCompanion.insert(
                productId: productId,
                price: price,
                observedAt: Value(at),
              ),
            );
      }

      final (_, lastPrice) = (await repo.fetchCatalog()).single;
      expect(
        lastPrice?.price,
        45,
        reason: 'ties must break on insert order, not arbitrarily',
      );
    });

    test('a product with no price history has a null last price', () async {
      await repo.createCatalogProduct(name: 'Salt');

      final (product, lastPrice) = (await repo.fetchCatalog()).single;
      expect(product.name, 'Salt');
      expect(lastPrice, isNull);
    });

    test('rescanning a barcode updates rather than duplicating', () async {
      final first = await repo.upsertScannedProduct(
        barcode: '4800000000017',
        name: 'Milk',
        offSynced: true,
      );
      final second = await repo.upsertScannedProduct(
        barcode: '4800000000017',
        name: 'Milk 1L',
        offSynced: true,
      );

      // A fresh client-side id would never collide on the primary key, so a
      // naive upsert would insert a second row for the same barcode.
      expect(second, first);
      final catalog = await repo.fetchCatalog();
      expect(catalog, hasLength(1));
      expect(catalog.single.$1.name, 'Milk 1L');
    });

    test('a 12-digit scan finds a product stored as GTIN-13', () async {
      await repo.createCatalogProduct(name: 'Milk', barcode: '036000291452');

      // Normalisation happens on write, so the lookup must normalise too.
      final found = await repo.findProductByBarcode('036000291452');
      expect(found?.name, 'Milk');
    });

    test('shelf checks are excluded from spend', () async {
      final productId = await repo.createCatalogProduct(name: 'Cheese');
      await db.into(db.groceryPriceEntries).insert(
            GroceryPriceEntriesCompanion.insert(
              productId: productId,
              price: 300,
              source: const Value(GroceryPriceEntry.sourceShelfCheck),
            ),
          );

      // A high shelf price must not read as an overpayment that never happened.
      expect(await repo.fetchAnalyticsPurchases(), isEmpty);
    });

    test('price history survives deleting the list that produced it', () async {
      final productId = await repo.createCatalogProduct(name: 'Bread');
      final list = await repo.createList(
        name: 'Weekly',
        listDate: DateTime.now(),
      );
      await repo.addItem(listId: list.id, productId: productId, price: 55);

      await repo.deleteList(list.id);

      // Items cascade away, but spend history must not: the entry survives
      // with its store link detached.
      final (_, entries) = await repo.fetchProductDetail(productId);
      expect(entries, hasLength(1));
      expect(entries.single.price, 55);
      expect(entries.single.store, isNull);
    });

    test('duplicating a list copies items unpriced and unchecked', () async {
      final productId = await repo.createCatalogProduct(name: 'Eggs');
      final source = await repo.createList(
        name: 'Weekly',
        store: 'SM',
        listDate: DateTime.now(),
      );
      await repo.addItem(
        listId: source.id,
        productId: productId,
        quantity: 3,
        price: 12,
      );

      final copy = await repo.duplicateList(source.id);
      final items = await repo.fetchItems(copy.id);

      expect(copy.name, 'Weekly');
      expect(copy.store, 'SM');
      expect(items, hasLength(1));
      expect(items.single.quantity, 3, reason: 'quantity carries over');
      // A restock, not a re-run of the same trip.
      expect(items.single.price, isNull);
      expect(items.single.checked, isFalse);
    });

    test('deleting a category leaves its products intact', () async {
      final category = await repo.createCategory('Dairy');
      final productId = await repo.createCatalogProduct(name: 'Butter');
      await repo.updateProductCategory(
        productId: productId,
        categoryId: category.id,
      );

      await repo.deleteCategory(category.id);

      final (product, _) = await repo.fetchProductDetail(productId);
      expect(product.name, 'Butter');
      expect(product.categoryId, isNull);
    });

    test('editing a name without a photo keeps the existing photo', () async {
      final productId = await repo.createCatalogProduct(
        name: 'Juice',
        imageUrl: 'file:///photos/juice.jpg',
      );

      await repo.updateProduct(productId: productId, name: 'Orange Juice');

      // `Value(null)` here would clear the photo; the edit dialog passes null
      // for "not editing the photo", which is a different thing.
      final (product, _) = await repo.fetchProductDetail(productId);
      expect(product.name, 'Orange Juice');
      expect(product.imageUrl, 'file:///photos/juice.jpg');
    });

    test('settings round-trip and default before anything is saved', () async {
      expect(
        (await repo.fetchSettings()).currencyCode,
        GrocerySettings.defaultCurrencyCode,
      );

      await repo.updateSettings(
        GrocerySettings.defaults.copyWith(currencyCode: 'USD'),
      );
      expect((await repo.fetchSettings()).currencyCode, 'USD');

      // Upsert, not insert: saving twice must not fail on the existing row.
      await repo.updateSettings(
        GrocerySettings.defaults.copyWith(currencyCode: 'PHP'),
      );
      expect((await repo.fetchSettings()).currencyCode, 'PHP');
    });
  });

  group('wifi works end to end offline', () {
    late WifiRepository repo;

    setUp(() => repo = container.read(wifiRepositoryProvider));

    test('an assessment saves and reloads with its findings', () async {
      final scanId = await repo.saveAssessment(
        Assessment(
          gatewayIp: '192.168.1.1',
          findings: [
            const Finding(
              probe: Probe.encryption,
              severity: Severity.critical,
              status: FindingStatus.fail,
              title: 'Open network',
              matchedIds: ['OPEN-NET'],
            ),
            const Finding(
              probe: Probe.dns,
              severity: Severity.low,
              status: FindingStatus.pass,
              title: 'DNS looks fine',
            ),
          ],
        ),
      );

      final loaded = await repo.fetchScan(scanId);
      expect(loaded.findings, hasLength(2));
      expect(loaded.gatewayIp, '192.168.1.1');
      // Sorted by real severity, not alphabetically by the stored text —
      // 'critical' sorts before 'low' as a string, which would be luck.
      expect(loaded.findings.first.severity, Severity.critical);
      expect(loaded.findings.first.matchedIds, ['OPEN-NET']);
      expect(loaded.verdict, Verdict.unsafe);
    });

    test('history trusts the stored verdict, never recomputing safe', () async {
      await repo.saveAssessment(
        const Assessment(
          findings: [
            Finding(
              probe: Probe.encryption,
              severity: Severity.high,
              status: FindingStatus.fail,
              title: 'Open network',
            ),
          ],
        ),
      );

      // History skips the findings join, so a scan loaded without findings
      // must report what was stored — recomputing from nothing would call
      // every past scan "Safe", the most dangerous direction to be wrong in.
      final history = await repo.fetchHistory();
      expect(history, hasLength(1));
      expect(history.single.findings, isEmpty);
      expect(history.single.verdict, Verdict.unsafe);
    });

    test('clearing history removes scans and their findings', () async {
      await repo.saveAssessment(
        const Assessment(
          findings: [
            Finding(
              probe: Probe.dns,
              severity: Severity.info,
              status: FindingStatus.pass,
              title: 'Fine',
            ),
          ],
        ),
      );

      await repo.clearHistory();

      expect(await repo.fetchHistory(), isEmpty);
      // Findings must go too: an SSID/BSSID trail is effectively location data.
      expect(await db.select(db.wifiFindings).get(), isEmpty);
    });
  });
}
