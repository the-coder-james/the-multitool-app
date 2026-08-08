import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Sync must be *optional*: with no backend configured, every entry point has
/// to report unavailability rather than throw. A crash here would be a crash on
/// a device that has simply never signed in — the default state of an
/// offline-first app.
void main() {
  late AppDatabase db;
  late SyncService sync;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Null client: exactly what `supabaseClientProvider` yields when
    // `Supabase.initialize` was never called.
    sync = SyncService(db, null);
  });

  tearDown(() => db.close());

  test('backup reports unavailable instead of throwing', () async {
    final result = await sync.backup();

    expect(result.status, SyncStatus.unavailable);
    expect(result.isOk, isFalse);
  });

  test('restore reports unavailable instead of throwing', () async {
    final result = await sync.restore();

    expect(result.status, SyncStatus.unavailable);
    expect(result.isOk, isFalse);
  });

  test('an unavailable restore leaves local data untouched', () async {
    await db.into(db.groceryProducts).insert(
          GroceryProductsCompanion.insert(name: 'Milk'),
        );

    await sync.restore();

    // Restore is destructive by design; it must not get as far as the delete
    // when there is no backup to replace the data with.
    final products = await db.select(db.groceryProducts).get();
    expect(products, hasLength(1));
    expect(products.single.name, 'Milk');
  });

  test('the sync provider builds without a backend', () {
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    // Reading this used to be enough to throw, because the provider reached
    // for `Supabase.instance` eagerly.
    expect(container.read(syncServiceProvider), isA<SyncService>());
  });
}
