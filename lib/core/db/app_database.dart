import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// The on-device store. Every sub-app reads and writes here first; Supabase is
/// opt-in sync layered on top, never in the read path (docs/ARCHITECTURE.md).
///
/// Schema mirrors `supabase/migrations/` — see `tables.dart` for the three
/// deliberate differences (no `user_id`, client-side ids, `DateTime` columns).
///
/// ⚠️ Generated row classes collide by name with the hand-written models:
/// drift derives `GroceryProduct`/`GroceryList`/`GroceryCategory` from the
/// table names, and `lib/subapps/grocery/data/` already defines all three.
/// Nothing outside this directory should import the generated classes — the
/// repositories return `Map<String, dynamic>` rows (see `row_mapping.dart`) and
/// build the hand-written models from them, so the two never meet in one
/// import scope. Prefer `db.select(db.groceryProducts)` + `.toRowMap()` over
/// passing a generated `GroceryProduct` around.
@DriftDatabase(
  tables: [
    GroceryProducts,
    GroceryCategories,
    GroceryLists,
    GroceryListItems,
    GroceryPriceEntries,
    GroceryListReminders,
    WifiScans,
    WifiFindings,
    Profiles,
    SubappSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For tests: an isolated in-memory database, so a test never touches the
  /// real file and cases can't leak into each other.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          // Off by default in SQLite, unlike Postgres. Without this the
          // `onDelete` actions declared in tables.dart are silently inert:
          // deleting a list would orphan its items instead of cascading, and
          // deleting a list item would orphan the price entries that
          // `on delete set null` is supposed to preserve-but-detach.
          await customStatement('PRAGMA foreign_keys = ON');

          if (details.wasCreated) {
            // The shell reads this row on every launch; creating it up front
            // means no screen has to special-case its absence.
            await into(profiles).insert(
              ProfilesCompanion.insert(id: localProfileId),
            );
          }
        },
      );
}

/// Opens the database file in the app's documents directory.
///
/// Documents rather than a cache/temp directory on purpose: this is the user's
/// own data and the only copy of it when sync is off, so it must not be
/// evictable by the OS under storage pressure.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/multitool.sqlite');

    // Surfaces as a normal Dart exception rather than a hard crash inside the
    // native layer, which is otherwise very hard to diagnose from a device.
    sqlite3.tempDirectory = (await getTemporaryDirectory()).path;

    return NativeDatabase.createInBackground(file);
  });
}

/// The app-wide database handle.
///
/// Deliberately not `autoDispose`: the connection is opened once and shared for
/// the process lifetime. Disposing it between screens would close the file
/// mid-flight for anything still reading.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
