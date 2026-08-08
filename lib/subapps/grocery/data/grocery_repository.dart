import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

// Drift derives row-class names from the table names, so `app_database.dart`
// exports a `GroceryProduct`/`GroceryList`/`GroceryCategory` of its own that
// collides with the hand-written models below. They are hidden here rather
// than prefixed: this file deals in the *models*, and the generated rows only
// ever appear as the receiver of a `.toRowMap()` extension call, which needs
// no name in scope.
import '../../../core/db/app_database.dart'
    hide
        GroceryCategory,
        GroceryList,
        GroceryListItem,
        GroceryListReminder,
        GroceryPriceEntry,
        GroceryProduct;
import '../../../core/db/row_extensions.dart';
import '../../../core/db/row_mapping.dart';
import '../../../core/db/tables.dart';
import 'barcode.dart';
import 'grocery_analytics.dart';
import 'grocery_category.dart';
import 'grocery_list.dart';
import 'grocery_list_item.dart';
import 'grocery_list_reminder.dart';
import 'grocery_notification_service.dart';
import 'grocery_price_entry.dart';
import 'grocery_product.dart';
import 'grocery_settings.dart';
import 'open_food_facts_client.dart';
import 'open_prices_client.dart';

/// Outcome of resolving a barcode through catalog → public databases.
///
/// Exactly one of [product] / [offHit] is set on a hit; both null means the
/// barcode is genuinely unknown and the user enters details by hand.
class BarcodeResolution {
  BarcodeResolution({
    required this.barcode,
    this.product,
    this.offHit,
    this.rateLimited = false,
  });

  final String barcode;

  /// Already in the user's catalog — the authoritative answer, and the only
  /// one that carries their own edits and photo.
  final GroceryProduct? product;

  /// Found in the Open Food Facts family. [OffProduct.imageUrl] is a plain
  /// hotlink; it's stored as-is rather than re-uploaded.
  final OffProduct? offHit;

  /// The lookup was throttled rather than answered, so "not found" here does
  /// not mean the databases lack the product.
  final bool rateLimited;

  bool get isKnownProduct => product != null;
  bool get hasOffHit => offHit != null;
  bool get isMiss => product == null && offHit == null;
}

/// `grocery_lists`/`grocery_list_items`/`grocery_price_entries` CRUD
/// (docs/DATA_MODEL.md), backed by the on-device store.
///
/// Every method here reads and writes locally and never awaits the network, so
/// the whole sub-app works with no account and no connection. The two genuinely
/// remote calls — Open Food Facts and Open Prices — are third-party product
/// lookups, not user data: both already degrade to a miss on failure, which the
/// UI handles as manual entry.
///
/// Queries return `Map<String, dynamic>` rows in PostgREST shape rather than
/// drift row objects, so the model classes' `fromRow` factories and every
/// screen are unchanged by the move off Supabase — see
/// `lib/core/db/row_extensions.dart`.
class GroceryRepository {
  GroceryRepository(
    this._db, [
    OpenFoodFactsClient? offClient,
    GroceryNotificationService? notifications,
    OpenPricesClient? pricesClient,
  ])  : _off = offClient ?? OpenFoodFactsClient(),
        _notifications = notifications ?? GroceryNotificationService(),
        _prices = pricesClient ?? OpenPricesClient();

  final AppDatabase _db;
  final OpenFoodFactsClient _off;
  final GroceryNotificationService _notifications;
  final OpenPricesClient _prices;

  /// Crowd-sourced market prices for a barcode, in [currency]. Null on a miss
  /// or any failure — supplementary data that must never break a screen.
  Future<MarketPriceSummary?> lookupMarketPrices({
    required String barcode,
    required String currency,
  }) =>
      _prices.lookup(barcode: barcode, currency: currency);

  /// A barcode seen before — our own permanent cache, never re-fetched from
  /// OFF (docs/sub-apps/GROCERY_TRACKER.md).
  /// Matching is on the **normalised** code: the catalog stores GTIN-13, so a
  /// 12-digit UPC-A scan still finds the row a 13-digit EAN-13 scan created.
  /// Rows written before normalisation existed may still hold the un-padded
  /// form, so both are checked.
  Future<GroceryProduct?> findProductByBarcode(String barcode) async {
    final normalized = normalizeBarcode(barcode);

    final row = await (_db.select(_db.groceryProducts)
          ..where((t) => t.barcode.equals(normalized)))
        .getSingleOrNull();
    if (row != null) return GroceryProduct.fromRow(row.toRowMap());

    // Legacy rows: saved before barcodes were normalised, so a GTIN-13 lookup
    // misses a product stored under its raw 12-digit form.
    if (normalized == barcode) return null;
    final legacy = await (_db.select(_db.groceryProducts)
          ..where((t) => t.barcode.equals(barcode)))
        .getSingleOrNull();
    return legacy == null ? null : GroceryProduct.fromRow(legacy.toRowMap());
  }

  /// Looks up an unknown barcode on Open Food Facts. Null on a miss — the
  /// caller falls back to a blank confirm sheet with the barcode attached.
  Future<OffProduct?> lookupOff(String barcode) => _off.lookup(barcode);

  /// Resolves a barcode — scanned or typed — through the full chain:
  ///
  ///   1. your own catalog (`grocery_products`), the authoritative answer;
  ///   2. the Open Food Facts family, if the catalog doesn't know it;
  ///   3. neither, in which case the caller opens a blank confirm sheet with
  ///      the barcode attached so the next scan of it is a catalog hit.
  ///
  /// Centralised here because three screens need identical behaviour, and the
  /// order matters: hitting the network for a product already in the catalog
  /// would be slower and could overwrite the user's own edits with OFF data.
  ///
  /// Throttling is folded into a miss ([BarcodeResolution.rateLimited] says
  /// which) so a burst of scans degrades to manual entry instead of failing.
  /// The returned [BarcodeResolution.barcode] is normalised, so whatever the
  /// caller eventually saves is stored in canonical form.
  Future<BarcodeResolution> resolveBarcode(String barcode) async {
    final normalized = normalizeBarcode(barcode);

    final known = await findProductByBarcode(normalized);
    if (known != null) {
      return BarcodeResolution(barcode: normalized, product: known);
    }

    // A non-GTIN payload (an arbitrary QR code, an alphanumeric store code)
    // can still be a legitimate catalog key, so it is looked up locally above
    // and returned as a miss here — but it must never reach the network,
    // where it would be interpolated into a request path. Manual entry is
    // already the expected outcome for a miss, so behaviour is unchanged.
    if (!isLookupableBarcode(normalized)) {
      return BarcodeResolution(barcode: normalized);
    }

    try {
      return BarcodeResolution(
        barcode: normalized,
        offHit: await _off.lookup(normalized),
      );
    } on OffRateLimited {
      return BarcodeResolution(barcode: normalized, rateLimited: true);
    }
  }

  /// Writes a scanned product into `grocery_products` as a permanent cache
  /// keyed by barcode, so this barcode is never re-fetched. Called once the
  /// user confirms the (possibly edited) OFF hit, or enters details manually
  /// for an OFF miss — [offSynced] distinguishes the two.
  Future<String> upsertScannedProduct({
    required String barcode,
    required String name,
    String? brand,
    String? imageUrl,
    required bool offSynced,
  }) async {
    // Store the canonical form: the unique index is an exact string match, so
    // an un-normalised write would create a second row for a product already
    // held under its GTIN-13.
    final normalized = normalizeBarcode(barcode);

    return _db.transaction(() async {
      // Read-then-write rather than drift's `insertOnConflictUpdate`, which
      // keys on the primary key (`id`) — the conflict to resolve here is on
      // `barcode`, and a fresh client-side id would never collide, so every
      // rescan would insert a duplicate instead of updating.
      final existing = await (_db.select(_db.groceryProducts)
            ..where((t) => t.barcode.equals(normalized)))
          .getSingleOrNull();

      if (existing != null) {
        await (_db.update(_db.groceryProducts)
              ..where((t) => t.id.equals(existing.id)))
            .write(
          GroceryProductsCompanion(
            name: Value(name),
            brand: Value(brand),
            imageUrl: Value(imageUrl),
            offSynced: Value(offSynced),
          ),
        );
        return existing.id;
      }

      final id = newId();
      await _db.into(_db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              id: Value(id),
              barcode: Value(normalized),
              name: name,
              brand: Value(brand),
              imageUrl: Value(imageUrl),
              offSynced: Value(offSynced),
            ),
          );
      return id;
    });
  }

  /// Adds an already-resolved [productId] (from a scan+confirm, catalog
  /// pick, or manual creation) to a list. [price] is required by every UI
  /// call site (confirm sheet, edit-item dialog both validate it) but
  /// stays nullable here at the data layer; writes a `purchase`
  /// price-entry row alongside the item whenever a price is set.
  Future<void> addItem({
    required String listId,
    required String productId,
    double quantity = 1,
    double? price,
  }) async {
    final itemId = newId();

    // One transaction: the item and the ledger row it produces must both land
    // or neither, so a priced item can never exist without its price entry
    // (which would silently under-report spend in Analytics).
    await _db.transaction(() async {
      await _db.into(_db.groceryListItems).insert(
            GroceryListItemsCompanion.insert(
              id: Value(itemId),
              listId: listId,
              productId: productId,
              quantity: Value(quantity),
              price: Value(price),
            ),
          );

      if (price != null) {
        await _db.into(_db.groceryPriceEntries).insert(
              GroceryPriceEntriesCompanion.insert(
                productId: productId,
                price: price,
                source: const Value(GroceryPriceEntry.sourcePurchase),
                listItemId: Value(itemId),
              ),
            );
      }
    });
  }

  /// One list by id — the detail screen's own header (name + planned
  /// date/time), which previously only loaded that list's items.
  Future<GroceryList> fetchList(String listId) async {
    final row = await (_db.select(_db.groceryLists)
          ..where((t) => t.id.equals(listId)))
        .getSingle();
    return GroceryList.fromRow(row.toRowMap());
  }

  Future<List<GroceryList>> fetchLists() async {
    final rows = await (_db.select(_db.groceryLists)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    return [for (final row in rows) GroceryList.fromRow(row.toRowMap())];
  }

  /// The one list currently being shopped, if any (`status = 'active'`).
  /// Only one may exist at a time (enforced in the UI before starting
  /// another, not here).
  static GroceryList? currentActiveList(List<GroceryList> lists) {
    for (final list in lists) {
      if (list.isActive) return list;
    }
    return null;
  }

  /// Explicitly starts shopping a planned list — the only way a list
  /// becomes 'active' (creating a list never auto-activates it, even if
  /// `list_date` is today). Caller must ensure no other list is active first.
  Future<void> startShopping(String listId) async {
    await (_db.update(_db.groceryLists)..where((t) => t.id.equals(listId)))
        .write(const GroceryListsCompanion(status: Value('active')));
  }

  /// Reverts an active list back to planned (e.g. "pause" a trip) without
  /// finishing it.
  Future<void> stopShopping(String listId) async {
    await (_db.update(_db.groceryLists)..where((t) => t.id.equals(listId)))
        .write(const GroceryListsCompanion(status: Value('planned')));
  }

  /// Every list gets a reminder automatically, at its own planned
  /// date/time with no repeat — toggleable off from the Upcoming tile. A
  /// denied notification permission (`addReminder` returns null) doesn't
  /// fail list creation itself.
  Future<GroceryList> createList({
    required String name,
    String? store,
    required DateTime listDate,
  }) async {
    final id = newId();
    await _db.into(_db.groceryLists).insert(
          GroceryListsCompanion.insert(
            id: Value(id),
            name: name,
            store: Value(store),
            listDate: listDate,
          ),
        );
    final row = await (_db.select(_db.groceryLists)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    final list = GroceryList.fromRow(row.toRowMap());
    final settings = await fetchSettings();
    await addReminder(
      listId: list.id,
      listName: list.name,
      triggerAt: list.listDate,
      timezoneName: settings.timezone,
      repeat: null,
    );
    return list;
  }

  /// "Use a list from before": creates a new list (today's date) copying
  /// [sourceListId]'s name/store, then duplicates its items with quantity
  /// carried over but unchecked and unpriced — a restock, not a re-run of the
  /// same trip.
  Future<GroceryList> duplicateList(String sourceListId) async {
    final source = await (_db.select(_db.groceryLists)
          ..where((t) => t.id.equals(sourceListId)))
        .getSingle();
    final sourceItems = await (_db.select(_db.groceryListItems)
          ..where((t) => t.listId.equals(sourceListId)))
        .get();

    final newList = await createList(
      name: source.name,
      store: source.store,
      listDate: DateTime.now(),
    );

    // One batch, not one write per item — the same reasoning that replaced 40
    // sequential network calls with a single atomic insert. Items are copied
    // with quantity carried over but unchecked and unpriced: this is a
    // restock, not a re-run of the same trip.
    if (sourceItems.isNotEmpty) {
      await _db.batch((batch) {
        for (final item in sourceItems) {
          batch.insert(
            _db.groceryListItems,
            GroceryListItemsCompanion.insert(
              listId: newList.id,
              productId: item.productId,
              quantity: Value(item.quantity),
            ),
          );
        }
      });
    }
    return newList;
  }

  Future<void> finishTrip(String listId) async {
    await (_db.update(_db.groceryLists)..where((t) => t.id.equals(listId)))
        .write(
      GroceryListsCompanion(
        status: const Value('done'),
        shoppedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Items and reminders go with the list via `on delete cascade`; the price
  /// entries its items produced survive, detached (`on delete set null`), so
  /// deleting a trip never erases spend history.
  Future<void> deleteList(String listId) async {
    await (_db.delete(_db.groceryLists)..where((t) => t.id.equals(listId)))
        .go();
  }

  Future<List<GroceryListReminder>> fetchReminders(String listId) async {
    final rows = await (_db.select(_db.groceryListReminders)
          ..where((t) => t.listId.equals(listId))
          ..orderBy([(t) => OrderingTerm.asc(t.triggerAt)]))
        .get();
    return [
      for (final row in rows) GroceryListReminder.fromRow(row.toRowMap()),
    ];
  }

  /// Requests notification permission, schedules the local notification, and
  /// writes the durable row — in that order, so a denied/failed schedule
  /// never leaves an orphaned DB row. Silently skips (returns null) if
  /// [triggerAt] isn't in the future — `zonedSchedule` throws on a past
  /// date, and a list created for "now" or a past date/time (e.g. the
  /// default in the new-list dialog, or a restock) has nothing meaningful
  /// to remind about.
  ///
  /// [triggerAt]'s year/month/day/hour/minute are the user's intended
  /// wall-clock time — they round-trip through a `timestamptz` column via a
  /// timezone-less ISO string (Postgres/PostgREST normalize it to a UTC
  /// instant, mislabeling those same clock numbers as UTC), so both the
  /// past-due check and the actual scheduling below must reinterpret those
  /// raw components against the *configured* Grocery Tracker timezone
  /// (`GrocerySettings.timezone`) rather than trust `triggerAt`'s own
  /// UTC tag or the device's ambient timezone.
  Future<GroceryListReminder?> addReminder({
    required String listId,
    required String listName,
    required DateTime triggerAt,
    required String timezoneName,
    ReminderRepeat? repeat,
  }) async {
    if (!await _notifications.isInFuture(triggerAt, timezoneName)) {
      return null;
    }

    final granted = await _notifications.requestPermission();
    if (!granted) return null;

    final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(
          1 << 31,
        );
    await _notifications.schedule(
      notificationId: notificationId,
      listName: listName,
      triggerAt: triggerAt,
      timezoneName: timezoneName,
      repeat: repeat,
    );

    final id = newId();
    await _db.into(_db.groceryListReminders).insert(
          GroceryListRemindersCompanion.insert(
            id: Value(id),
            listId: listId,
            triggerAt: triggerAt,
            repeat: Value(repeat?.name),
            notificationId: notificationId,
          ),
        );
    final row = await (_db.select(_db.groceryListReminders)
          ..where((t) => t.id.equals(id)))
        .getSingle();
    return GroceryListReminder.fromRow(row.toRowMap());
  }

  Future<void> removeReminder(GroceryListReminder reminder) async {
    await _notifications.cancel(reminder.notificationId);
    await (_db.delete(_db.groceryListReminders)
          ..where((t) => t.id.equals(reminder.id)))
        .go();
  }

  /// A list's items, each carrying its joined catalog product — the shape
  /// `GroceryListItem.fromRow` reads (PostgREST's `*, grocery_products(*)`).
  Future<List<GroceryListItem>> fetchItems(String listId) async {
    final query = _db.select(_db.groceryListItems).join([
      innerJoin(
        _db.groceryProducts,
        _db.groceryProducts.id.equalsExp(_db.groceryListItems.productId),
      ),
    ])
      ..where(_db.groceryListItems.listId.equals(listId))
      ..orderBy([OrderingTerm.asc(_db.groceryListItems.createdAt)]);

    final rows = await query.get();
    return [
      for (final row in rows)
        GroceryListItem.fromRow(
          row
              .readTable(_db.groceryListItems)
              .withProduct(row.readTable(_db.groceryProducts)),
        ),
    ];
  }

  /// Resolves a barcode-less manual entry (produce, damaged barcode, etc. —
  /// the "enter details manually" button on the scanner screen) to a catalog
  /// product: reuses a barcode-less entry with the same name if one exists,
  /// otherwise creates one.
  Future<String> createManualProduct({
    required String name,
    String? brand,
    String? imageUrl,
  }) async {
    return _db.transaction(() async {
      final existing = await (_db.select(_db.groceryProducts)
            ..where((t) => t.barcode.isNull() & t.name.equals(name)))
          .get();
      // `maybeSingle` would throw if two barcode-less rows ever shared a name;
      // nothing enforces that they can't, so take the first rather than fail a
      // scan over it.
      if (existing.isNotEmpty) return existing.first.id;

      final id = newId();
      await _db.into(_db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              id: Value(id),
              name: name,
              brand: Value(brand),
              imageUrl: Value(imageUrl),
            ),
          );
      return id;
    });
  }

  /// Creates a catalog product directly, with no list involved — the Catalog
  /// screen's own "add product" action. [barcode] is null when the user
  /// ticked "No barcode" on the confirm sheet.
  ///
  /// Deduplicates the same way the list paths do, so adding a product that
  /// already exists selects it rather than creating a near-duplicate: by
  /// barcode when there is one (matching `unique (user_id, barcode)`), by
  /// name among barcode-less rows when there isn't.
  ///
  /// [imageUrl] carries an Open Food Facts image straight through as a
  /// hotlink — those URLs are stable and CC-BY-SA, so there's nothing to
  /// upload. A user-taken photo overwrites it later via [uploadProductImage].
  Future<String> createCatalogProduct({
    required String name,
    String? brand,
    String? barcode,
    String? imageUrl,
    bool offSynced = false,
  }) async {
    if (barcode == null) {
      return createManualProduct(name: name, brand: brand, imageUrl: imageUrl);
    }

    final normalized = normalizeBarcode(barcode);

    return _db.transaction(() async {
      final existing = await findProductByBarcode(normalized);
      if (existing != null) return existing.id;

      final id = newId();
      await _db.into(_db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              id: Value(id),
              name: name,
              brand: Value(brand),
              barcode: Value(normalized),
              imageUrl: Value(imageUrl),
              offSynced: Value(offSynced),
            ),
          );
      return id;
    });
  }

  Future<void> setChecked(String itemId, bool checked) async {
    await (_db.update(_db.groceryListItems)..where((t) => t.id.equals(itemId)))
        .write(GroceryListItemsCompanion(checked: Value(checked)));
  }

  Future<void> removeItem(String itemId) async {
    await (_db.delete(_db.groceryListItems)..where((t) => t.id.equals(itemId)))
        .go();
  }

  /// Updates an item's quantity/price and, when a price is set, writes a
  /// `purchase` price-entry row — the ledger that powers history/comparison
  /// (docs/DATA_MODEL.md).
  Future<void> updateItem({
    required String itemId,
    required String productId,
    required double quantity,
    double? price,
  }) async {
    await _db.transaction(() async {
      await (_db.update(_db.groceryListItems)
            ..where((t) => t.id.equals(itemId)))
          .write(
        GroceryListItemsCompanion(
          quantity: Value(quantity),
          price: Value(price),
        ),
      );

      if (price != null) {
        await _db.into(_db.groceryPriceEntries).insert(
              GroceryPriceEntriesCompanion.insert(
                productId: productId,
                price: price,
                source: const Value(GroceryPriceEntry.sourcePurchase),
                listItemId: Value(itemId),
              ),
            );
      }
    });
  }

  /// The full catalog (docs/sub-apps/GROCERY_TRACKER.md's Catalog screen),
  /// name-sorted. Products carry no fixed price column — price varies by
  /// store/time by design — so each entry is paired with its last-known
  /// price, the most recent `grocery_price_entries` row for that product.
  /// Scaling note: this is unpaginated by design for a single-user catalog.
  /// The embedded price history is capped rather than unbounded — the query
  /// used to pull *every* price entry for *every* product and then keep only
  /// the newest of each, so payload grew with total shopping history rather
  /// than with catalog size. The cap makes it grow with the catalog only.
  ///
  /// If the catalog itself ever gets large, the next step is `.range()` with
  /// infinite scroll plus moving last-price selection into a view or lateral
  /// join; that is a bigger change than this one and is not warranted yet.
  Future<List<(GroceryProduct, GroceryPriceEntry?)>> fetchCatalog() async {
    final products = await (_db.select(_db.groceryProducts)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();

    // One query for the whole ledger rather than a per-product lookup, then a
    // single pass in Dart to keep the newest entry per product. Payload stays
    // proportional to the catalog, not to total shopping history — the
    // property the capped PostgREST embed had.
    //
    // Deliberately *not* `MAX(observed_at)` with a GROUP BY. `observed_at` is
    // stored as Unix **seconds**, so two prices recorded in the same second —
    // correcting a mistyped price, for instance — tie exactly, and SQLite's
    // bare-column rule leaves which row's `price` comes back unspecified. The
    // catalog then shows an arbitrary one of the two as "last known price".
    //
    // Ordering by `rowid` as the tiebreak makes it deterministic: rowid is
    // monotonic per insert, so among equal timestamps the last-written entry
    // wins, which is what "last known price" means.
    final entries = _db.groceryPriceEntries;
    final ledger = await (_db.select(entries)
          ..orderBy([
            (t) => OrderingTerm.asc(t.observedAt),
            (t) => OrderingTerm.asc(t.rowId),
          ]))
        .get();

    final lastPrices = <String, GroceryPriceEntry>{};
    for (final entry in ledger) {
      // Ascending order means each later row overwrites the earlier one, so
      // the final value per product is the newest.
      lastPrices[entry.productId] = GroceryPriceEntry(
        id: entry.id,
        price: entry.price,
        source: entry.source,
        observedAt: entry.observedAt,
      );
    }

    return [
      for (final product in products)
        (GroceryProduct.fromRow(product.toRowMap()), lastPrices[product.id]),
    ];
  }

  /// A product plus its full price history, oldest first (chart-ready) —
  /// docs/sub-apps/GROCERY_TRACKER.md's product detail screen.
  Future<(GroceryProduct, List<GroceryPriceEntry>)> fetchProductDetail(
    String productId,
  ) async {
    final productRow = await (_db.select(_db.groceryProducts)
          ..where((t) => t.id.equals(productId)))
        .getSingle();

    // Join out to the store the same way fetchAnalyticsPurchases does, so
    // product detail can break the price history down per store. Both joins
    // are LEFT: a shelf-check entry has no list item, and a purchase whose
    // item was deleted has a null `list_item_id` — inner joins would drop
    // exactly the history this screen exists to show.
    final query = _db.select(_db.groceryPriceEntries).join([
      leftOuterJoin(
        _db.groceryListItems,
        _db.groceryListItems.id
            .equalsExp(_db.groceryPriceEntries.listItemId),
      ),
      leftOuterJoin(
        _db.groceryLists,
        _db.groceryLists.id.equalsExp(_db.groceryListItems.listId),
      ),
    ])
      ..where(_db.groceryPriceEntries.productId.equals(productId))
      ..orderBy([OrderingTerm.asc(_db.groceryPriceEntries.observedAt)]);

    final entries = [
      for (final row in await query.get())
        GroceryPriceEntry.fromRow(
          row
              .readTable(_db.groceryPriceEntries)
              .withStore(row.readTableOrNull(_db.groceryLists)?.store),
        ),
    ];
    return (GroceryProduct.fromRow(productRow.toRowMap()), entries);
  }

  /// Every purchase (`source = 'purchase'`) flattened for the Analytics
  /// screen, joined out to the product's name and the store it was bought
  /// at — `grocery_price_entries.store` is never populated (see
  /// docs/sub-apps/GROCERY_TRACKER.md's Analytics section), so store comes
  /// from `grocery_lists.store` via `list_item_id`. Shelf-check entries
  /// (`source = 'shelf_check'`) are excluded — they're not real spend.
  Future<List<GroceryPurchase>> fetchAnalyticsPurchases() async {
    final query = _db.select(_db.groceryPriceEntries).join([
      leftOuterJoin(
        _db.groceryProducts,
        _db.groceryProducts.id.equalsExp(_db.groceryPriceEntries.productId),
      ),
      leftOuterJoin(
        _db.groceryListItems,
        _db.groceryListItems.id
            .equalsExp(_db.groceryPriceEntries.listItemId),
      ),
      leftOuterJoin(
        _db.groceryLists,
        _db.groceryLists.id.equalsExp(_db.groceryListItems.listId),
      ),
    ])
      ..where(
        _db.groceryPriceEntries.source
            .equals(GroceryPriceEntry.sourcePurchase),
      )
      ..orderBy([OrderingTerm.asc(_db.groceryPriceEntries.observedAt)]);

    return [
      for (final row in await query.get())
        GroceryPurchase(
          productName:
              row.readTableOrNull(_db.groceryProducts)?.name ??
                  'Unknown product',
          price: row.readTable(_db.groceryPriceEntries).price,
          store: row.readTableOrNull(_db.groceryLists)?.store,
          observedAt: row.readTable(_db.groceryPriceEntries).observedAt,
        ),
    ];
  }

  /// Stores a user-taken/picked photo on the device and returns a `file://`
  /// URL for it.
  ///
  /// Previously this uploaded to a private Supabase bucket and handed back a
  /// year-long signed URL. Offline that fails twice over: there is no bucket to
  /// reach, and a signed URL expires — the catalog would start showing broken
  /// images for photos the user still has. A local file has neither problem.
  ///
  /// The photo is copied into the app's documents directory (not referenced in
  /// place): `image_picker` returns a path in a temporary cache the OS is free
  /// to purge, so keeping only that path loses the photo at an unpredictable
  /// later date. Written to a temporary file first and then renamed, so an
  /// interrupted write can't leave a truncated image where a valid one was.
  Future<String> uploadProductImage({
    required String productId,
    required File file,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final photoDir = Directory('${dir.path}/grocery-photos');
    if (!photoDir.existsSync()) await photoDir.create(recursive: true);

    final destination = File('${photoDir.path}/$productId.jpg');
    final staging = File('${destination.path}.tmp');
    await file.copy(staging.path);
    await staging.rename(destination.path);

    // A cache-busting query keeps Flutter's image cache from serving the
    // previous photo: the path is stable per product, so replacing a photo
    // would otherwise redisplay the old bytes until the app restarted.
    final version = DateTime.now().millisecondsSinceEpoch;
    return '${destination.uri}?v=$version';
  }

  /// Updates a product's editable catalog fields (name, and optionally a
  /// freshly-uploaded photo's URL) — used by the list-detail edit dialog so
  /// "all fields are still editable" covers the product itself, not just
  /// the per-trip quantity/price.
  Future<void> updateProduct({
    required String productId,
    required String name,
    String? imageUrl,
  }) async {
    await (_db.update(_db.groceryProducts)
          ..where((t) => t.id.equals(productId)))
        .write(
      GroceryProductsCompanion(
        name: Value(name),
        // Absent rather than `Value(null)` when no new photo was taken: an
        // explicit null would clear the existing image instead of leaving it
        // alone, which is the difference between "not editing the photo" and
        // "removing the photo".
        imageUrl: imageUrl == null ? const Value.absent() : Value(imageUrl),
      ),
    );
  }

  /// Assigns/clears a product's category — Product Detail screen's category
  /// picker. Separate from [updateProduct] since it's an independent action
  /// (not part of the list-detail edit dialog's name/photo fields).
  Future<void> updateProductCategory({
    required String productId,
    required String? categoryId,
  }) async {
    await (_db.update(_db.groceryProducts)
          ..where((t) => t.id.equals(productId)))
        .write(GroceryProductsCompanion(categoryId: Value(categoryId)));
  }

  Future<List<GroceryCategory>> fetchCategories() async {
    final rows = await (_db.select(_db.groceryCategories)
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
    return [for (final row in rows) GroceryCategory.fromRow(row.toRowMap())];
  }

  Future<GroceryCategory> createCategory(String name) async {
    final id = newId();
    await _db.into(_db.groceryCategories).insert(
          GroceryCategoriesCompanion.insert(id: Value(id), name: name),
        );
    return GroceryCategory(id: id, name: name);
  }

  Future<void> renameCategory(String categoryId, String name) async {
    await (_db.update(_db.groceryCategories)
          ..where((t) => t.id.equals(categoryId)))
        .write(GroceryCategoriesCompanion(name: Value(name)));
  }

  /// Deleting a category leaves its products uncategorized
  /// (`category_id` set null — the FK's `on delete set null`), never
  /// deletes the products themselves.
  Future<void> deleteCategory(String categoryId) async {
    await (_db.delete(_db.groceryCategories)
          ..where((t) => t.id.equals(categoryId)))
        .go();
  }

  static const _subappId = 'grocery';

  Future<GrocerySettings> fetchSettings() async {
    final row = await (_db.select(_db.subappSettings)
          ..where((t) => t.subappId.equals(_subappId)))
        .getSingleOrNull();
    if (row == null) return GrocerySettings.defaults;

    final settings = decodeJsonMap(row.settings);
    return settings.isEmpty
        ? GrocerySettings.defaults
        : GrocerySettings.fromJson(settings);
  }

  /// Upserts since a sub-app's settings row may not exist yet — nothing
  /// creates one per sub-app ahead of time (docs/DATA_MODEL.md). Keyed on
  /// `subapp_id` alone now that the user dimension is gone.
  Future<void> updateSettings(GrocerySettings settings) async {
    await _db.into(_db.subappSettings).insertOnConflictUpdate(
          SubappSettingsCompanion.insert(
            subappId: _subappId,
            settings: Value(encodeJsonMap(settings.toJson())),
          ),
        );
  }
}

final groceryRepositoryProvider = Provider<GroceryRepository>(
  (ref) => GroceryRepository(ref.watch(appDatabaseProvider)),
);

final groceryListsProvider =
    FutureProvider.autoDispose<List<GroceryList>>((ref) {
  return ref.watch(groceryRepositoryProvider).fetchLists();
});

final groceryListItemsProvider = FutureProvider.autoDispose
    .family<List<GroceryListItem>, String>((ref, listId) {
  return ref.watch(groceryRepositoryProvider).fetchItems(listId);
});

final groceryListProvider =
    FutureProvider.autoDispose.family<GroceryList, String>((ref, listId) {
  return ref.watch(groceryRepositoryProvider).fetchList(listId);
});

final grocerySettingsProvider =
    FutureProvider.autoDispose<GrocerySettings>((ref) {
  return ref.watch(groceryRepositoryProvider).fetchSettings();
});

/// Currency code for display, falling back while settings load or fail.
///
/// Derived rather than repeated: the same `.value?.currencyCode ?? default`
/// expression was written out in five screens, so the fallback policy lived in
/// five places and changing it meant finding all of them.
final groceryCurrencyProvider = Provider.autoDispose<String>(
  (ref) =>
      ref.watch(grocerySettingsProvider).value?.currencyCode ??
      GrocerySettings.defaultCurrencyCode,
);

/// Timezone for scheduling reminders — see [groceryCurrencyProvider].
final groceryTimezoneProvider = Provider.autoDispose<String>(
  (ref) =>
      ref.watch(grocerySettingsProvider).value?.timezone ??
      GrocerySettings.defaultTimezone,
);

final groceryCatalogProvider =
    FutureProvider.autoDispose<List<(GroceryProduct, GroceryPriceEntry?)>>(
        (ref) {
  return ref.watch(groceryRepositoryProvider).fetchCatalog();
});

final groceryProductDetailProvider = FutureProvider.autoDispose
    .family<(GroceryProduct, List<GroceryPriceEntry>), String>(
        (ref, productId) {
  return ref.watch(groceryRepositoryProvider).fetchProductDetail(productId);
});

/// Crowd-sourced market prices for a product, keyed by `barcode|currency`.
///
/// Separate from `groceryProductDetailProvider` on purpose: it's a slow
/// third-party call with near-zero hit rate in PH (21 PHP prices existed
/// database-wide as of 2026-07), so it must never delay or fail the screen's
/// own data. Resolves to null on a miss, which the UI renders as nothing.
final groceryMarketPriceProvider = FutureProvider.autoDispose
    .family<MarketPriceSummary?, ({String barcode, String currency})>(
        (ref, key) {
  return ref.watch(groceryRepositoryProvider).lookupMarketPrices(
        barcode: key.barcode,
        currency: key.currency,
      );
});

final groceryCategoriesProvider =
    FutureProvider.autoDispose<List<GroceryCategory>>((ref) {
  return ref.watch(groceryRepositoryProvider).fetchCategories();
});

final groceryListRemindersProvider = FutureProvider.autoDispose
    .family<List<GroceryListReminder>, String>((ref, listId) {
  return ref.watch(groceryRepositoryProvider).fetchReminders(listId);
});

final groceryAnalyticsProvider =
    FutureProvider.autoDispose<GroceryAnalytics>((ref) async {
  final purchases =
      await ref.watch(groceryRepositoryProvider).fetchAnalyticsPurchases();
  return GroceryAnalytics(purchases);
});

// ---------------------------------------------------------------------------
// Invalidation after a write.
//
// These live next to the providers they name, keyed by *what was written*
// rather than by which screen wrote it. The screen-local helper this replaces
// was correct for its own four call sites but invisible to the other screens
// performing the same class of write, so each of those invalidated only the
// providers it happened to think of — the catalog kept a deleted category's id,
// a product detail kept a stale photo.
//
// Every provider here is `autoDispose`, so a stale cache survives until the
// screen watching it is disposed: in practice until the app is killed.
//
// Invalidating a family without arguments invalidates every parameter
// combination, which is what these need — a write to one product can affect a
// list keyed by a different id.
// ---------------------------------------------------------------------------

/// Call after creating, editing, or deleting a **product**, uploading its
/// photo, or writing a **price entry**.
///
/// [listId] additionally refreshes one list's items. Pass it when the write
/// came from a list-detail screen; omit it elsewhere — every other caller
/// reaches products without a list in scope.
void invalidateAfterProductWrite(WidgetRef ref, {String? listId}) {
  ref.invalidate(groceryCatalogProvider);
  ref.invalidate(groceryProductDetailProvider);
  ref.invalidate(groceryAnalyticsProvider);
  // GroceryListItem embeds a full GroceryProduct (grocery_list_item.dart:19),
  // so an open list shows the pre-write product until this is refreshed.
  if (listId != null) {
    ref.invalidate(groceryListItemsProvider(listId));
  } else {
    ref.invalidate(groceryListItemsProvider);
  }
}

/// Call after creating, renaming, or deleting a **category**.
///
/// Deleting one is not confined to `grocery_categories`: the FK's
/// `on delete set null` nulls `grocery_products.category_id` server-side (see
/// [GroceryRepository.deleteCategory]), so every provider carrying a product
/// row is stale too. Missing that left the Catalog filtering on a category id
/// that no longer existed — an empty list the user could not un-filter,
/// because the picker only renders while categories are non-empty.
void invalidateAfterCategoryWrite(WidgetRef ref) {
  ref.invalidate(groceryCategoriesProvider);
  invalidateAfterProductWrite(ref);
}

/// Call after a **restore**, which rewrites every table at once.
///
/// Broader than the write-scoped helpers above by necessity: a restore is not a
/// write to one entity, so there is no narrower set to invalidate. Listed
/// explicitly rather than invalidating `appDatabaseProvider` — that would
/// dispose the provider and *close the database connection* out from under any
/// screen still reading it.
void invalidateAfterRestore(WidgetRef ref) {
  ref.invalidate(groceryListsProvider);
  ref.invalidate(groceryListProvider);
  ref.invalidate(groceryListItemsProvider);
  ref.invalidate(groceryListRemindersProvider);
  ref.invalidate(grocerySettingsProvider);
  invalidateAfterCategoryWrite(ref);
}
