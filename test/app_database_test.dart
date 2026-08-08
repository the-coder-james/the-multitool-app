// Narrowed to `Value`: drift also exports a SQL `isNull` builder that collides
// with the matcher of the same name, and these tests want the matcher.
import 'package:drift/drift.dart' show Value;
// Also re-exports sqlite3's `SqliteException`, which the constraint tests
// assert on.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/core/db/app_database.dart';
import 'package:the_multitool/core/db/row_extensions.dart';
import 'package:the_multitool/core/db/tables.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_list.dart' as model;
import 'package:the_multitool/subapps/grocery/data/grocery_list_item.dart'
    as model;
import 'package:the_multitool/subapps/grocery/data/grocery_price_entry.dart'
    as model;
import 'package:the_multitool/subapps/grocery/data/grocery_product.dart'
    as model;

/// Schema-level tests for the offline store.
///
/// The point of these is the *contract between layers*, not drift itself:
/// every screen still parses rows through the hand-written `fromRow`
/// factories, so a row map that drifts out of PostgREST shape breaks the UI
/// with a cast error at runtime rather than a compile error here.
void main() {
  late AppDatabase db;

  setUp(() {
    // In-memory, so cases can't leak into each other or touch the real file.
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('creates the single local profile row on first open', () async {
    final profiles = await db.select(db.profiles).get();

    expect(profiles, hasLength(1));
    expect(profiles.single.id, localProfileId);
  });

  test('generated ids are unique per row', () async {
    await db.into(db.groceryCategories).insert(
          GroceryCategoriesCompanion.insert(name: 'Produce'),
        );
    await db.into(db.groceryCategories).insert(
          GroceryCategoriesCompanion.insert(name: 'Dairy'),
        );

    final rows = await db.select(db.groceryCategories).get();
    expect(rows.map((r) => r.id).toSet(), hasLength(2));
  });

  test('barcode is unique, but many barcode-less products coexist', () async {
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(
            name: 'Milk',
            barcode: const Value('4800000000017'),
          ),
        );

    // A second row with the same barcode must be rejected — this is the
    // `unique (user_id, barcode)` constraint from migration 0002, minus the
    // user dimension.
    await expectLater(
      db.into(db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              name: 'Milk duplicate',
              barcode: const Value('4800000000017'),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // Manual entries (produce, damaged labels) have no barcode and must not
    // collide with each other: SQLite treats NULLs as distinct, like Postgres.
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(name: 'Bananas'),
        );
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(name: 'Tomatoes'),
        );

    expect(await db.select(db.groceryProducts).get(), hasLength(3));
  });

  test('deleting a list cascades to its items', () async {
    final productId = newId();
    final listId = newId();
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(id: Value(productId), name: 'Rice'),
        );
    await db.into(db.groceryLists).insert(
          GroceryListsCompanion.insert(
            id: Value(listId),
            name: 'Weekly',
            listDate: DateTime(2026, 8, 8),
          ),
        );
    await db.into(db.groceryListItems).insert(
          GroceryListItemsCompanion.insert(
            listId: listId,
            productId: productId,
          ),
        );

    await (db.delete(db.groceryLists)..where((t) => t.id.equals(listId))).go();

    // Fails without `PRAGMA foreign_keys = ON`, which SQLite leaves off by
    // default — the whole reason app_database.dart sets it in `beforeOpen`.
    expect(await db.select(db.groceryListItems).get(), isEmpty);
  });

  test('deleting a list item keeps its price entry but detaches it', () async {
    final productId = newId();
    final listId = newId();
    final itemId = newId();
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(id: Value(productId), name: 'Eggs'),
        );
    await db.into(db.groceryLists).insert(
          GroceryListsCompanion.insert(
            id: Value(listId),
            name: 'Weekly',
            listDate: DateTime(2026, 8, 8),
          ),
        );
    await db.into(db.groceryListItems).insert(
          GroceryListItemsCompanion.insert(
            id: Value(itemId),
            listId: listId,
            productId: productId,
          ),
        );
    await db.into(db.groceryPriceEntries).insert(
          GroceryPriceEntriesCompanion.insert(
            productId: productId,
            price: 85,
            listItemId: Value(itemId),
          ),
        );

    await (db.delete(db.groceryListItems)..where((t) => t.id.equals(itemId)))
        .go();

    // `on delete set null`, not cascade: spend history must survive the item
    // that produced it, losing only the path back to the store.
    final entries = await db.select(db.groceryPriceEntries).get();
    expect(entries, hasLength(1));
    expect(entries.single.listItemId, isNull);
    expect(entries.single.price, 85);
  });

  test('deleting a category leaves its products uncategorized', () async {
    final categoryId = newId();
    await db.into(db.groceryCategories).insert(
          GroceryCategoriesCompanion.insert(
            id: Value(categoryId),
            name: 'Dairy',
          ),
        );
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(
            name: 'Cheese',
            categoryId: Value(categoryId),
          ),
        );

    await (db.delete(db.groceryCategories)
          ..where((t) => t.id.equals(categoryId)))
        .go();

    final products = await db.select(db.groceryProducts).get();
    expect(products, hasLength(1), reason: 'the product must not be deleted');
    expect(products.single.categoryId, isNull);
  });

  group('row maps stay in PostgREST shape', () {
    test('a product row parses back into the model', () async {
      await db.into(db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              name: 'Milk',
              barcode: const Value('4800000000017'),
              brand: const Value('Alaska'),
              imageUrl: const Value('https://example.test/milk.jpg'),
              offSynced: const Value(true),
            ),
          );

      final row = (await db.select(db.groceryProducts).getSingle()).toRowMap();
      final product = model.GroceryProduct.fromRow(row);

      expect(product.name, 'Milk');
      expect(product.brand, 'Alaska');
      expect(product.barcode, '4800000000017');
      expect(product.imageUrl, 'https://example.test/milk.jpg');
      expect(product.offSynced, isTrue);
    });

    test('a list row parses, including the nullable shopped_at', () async {
      await db.into(db.groceryLists).insert(
            GroceryListsCompanion.insert(
              name: 'Weekly',
              store: const Value('SM'),
              listDate: DateTime(2026, 8, 8, 9, 30),
            ),
          );

      final row = (await db.select(db.groceryLists).getSingle()).toRowMap();
      final list = model.GroceryList.fromRow(row);

      expect(list.name, 'Weekly');
      expect(list.store, 'SM');
      expect(list.isPlanned, isTrue, reason: 'status defaults to planned');
      expect(list.listDate.toLocal(), DateTime(2026, 8, 8, 9, 30));
      // A null timestamp must stay null rather than becoming the string
      // "null", which `DateTime.parse` would throw on.
      expect(list.shoppedAt, isNull);
    });

    test('an item row carries its joined product', () async {
      final productId = newId();
      final listId = newId();
      await db.into(db.groceryProducts).insert(
            GroceryProductsCompanion.insert(
              id: Value(productId),
              name: 'Bread',
            ),
          );
      await db.into(db.groceryLists).insert(
            GroceryListsCompanion.insert(
              id: Value(listId),
              name: 'Weekly',
              listDate: DateTime(2026, 8, 8),
            ),
          );
      await db.into(db.groceryListItems).insert(
            GroceryListItemsCompanion.insert(
              listId: listId,
              productId: productId,
              quantity: const Value(2),
              price: const Value(55.5),
            ),
          );

      final item = await db.select(db.groceryListItems).getSingle();
      final product = await db.select(db.groceryProducts).getSingle();
      final parsed = model.GroceryListItem.fromRow(item.withProduct(product));

      expect(parsed.product.name, 'Bread');
      expect(parsed.quantity, 2);
      expect(parsed.price, 55.5);
      expect(parsed.subtotal, 111);
    });

    test('a price entry reads its store through the nested join', () async {
      final productId = newId();
      final itemId = newId();
      final listId = newId();
      await db.into(db.groceryProducts).insert(
            GroceryProductsCompanion.insert(id: Value(productId), name: 'Rice'),
          );
      await db.into(db.groceryLists).insert(
            GroceryListsCompanion.insert(
              id: Value(listId),
              name: 'Weekly',
              store: const Value('Puregold'),
              listDate: DateTime(2026, 8, 8),
            ),
          );
      await db.into(db.groceryListItems).insert(
            GroceryListItemsCompanion.insert(
              id: Value(itemId),
              listId: listId,
              productId: productId,
            ),
          );
      await db.into(db.groceryPriceEntries).insert(
            GroceryPriceEntriesCompanion.insert(
              productId: productId,
              price: 62,
              listItemId: Value(itemId),
            ),
          );

      final entry = await db.select(db.groceryPriceEntries).getSingle();
      final parsed =
          model.GroceryPriceEntry.fromRow(entry.withStore('Puregold'));

      expect(parsed.price, 62);
      expect(parsed.store, 'Puregold');
      expect(parsed.isPurchase, isTrue, reason: 'source defaults to purchase');
    });

    test('a detached price entry reads a null store', () async {
      final productId = newId();
      await db.into(db.groceryProducts).insert(
            GroceryProductsCompanion.insert(id: Value(productId), name: 'Rice'),
          );
      await db.into(db.groceryPriceEntries).insert(
            GroceryPriceEntriesCompanion.insert(
              productId: productId,
              price: 60,
              source: const Value(model.GroceryPriceEntry.sourceShelfCheck),
            ),
          );

      final entry = await db.select(db.groceryPriceEntries).getSingle();
      final parsed = model.GroceryPriceEntry.fromRow(entry.withStore(null));

      expect(parsed.store, isNull);
      expect(
        parsed.isPurchase,
        isFalse,
        reason: 'a shelf check is not spend and must not count as such',
      );
    });

    test('wifi matched_ids round-trips as a real list', () async {
      final scanId = newId();
      await db.into(db.wifiScans).insert(
            WifiScansCompanion.insert(id: Value(scanId), verdict: 'caution'),
          );
      await db.into(db.wifiFindings).insert(
            WifiFindingsCompanion.insert(
              scanId: scanId,
              probe: 'encryption',
              severity: 'high',
              status: 'fail',
              title: 'Open network',
              matchedIds: const Value('["OPEN-NET","WPS-PIXIE"]'),
            ),
          );

      final row = (await db.select(db.wifiFindings).getSingle()).toRowMap();

      // Postgres handed back a `text[]`; the model must not start seeing a
      // JSON string where it expects a list.
      expect(row['matched_ids'], ['OPEN-NET', 'WPS-PIXIE']);
    });

    test('profile settings decode to a map, not a string', () async {
      await (db.update(db.profiles)..where((t) => t.id.equals(localProfileId)))
          .write(const ProfilesCompanion(settings: Value('{"theme":"dark"}')));

      final row = (await db.select(db.profiles).getSingle()).toRowMap();

      expect(row['settings'], {'theme': 'dark'});
    });

    test('malformed settings degrade to empty rather than throwing', () async {
      await (db.update(db.profiles)..where((t) => t.id.equals(localProfileId)))
          .write(const ProfilesCompanion(settings: Value('not json')));

      // Settings are read by a provider the UI renders with `?? default`, so a
      // corrupt blob must read as "no preferences", never break the screen.
      final row = (await db.select(db.profiles).getSingle()).toRowMap();

      expect(row['settings'], isEmpty);
    });
  });
}
