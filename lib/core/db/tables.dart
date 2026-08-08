/// The local schema, mirroring `supabase/migrations/` table for table so the
/// two stay recognisably the same model (docs/DATA_MODEL.md).
///
/// Three deliberate differences from the Postgres definitions:
///
/// 1. **No `user_id` column, and no RLS.** Both existed to scope rows to the
///    signed-in user on a shared server. A local database file belongs to one
///    person by construction, so the column would be a constant and the
///    policies have nothing to enforce. Sync re-attaches the id on the way out
///    rather than storing it on every row.
/// 2. **Text ids, generated client-side.** Postgres filled these with
///    `gen_random_uuid()`; there is no server in the write path now, so
///    [newId] supplies a v4 UUID at insert time. They stay UUIDs rather than
///    autoincrement integers so ids minted on two devices can never collide
///    when sync merges them.
/// 3. **`DateTime` columns instead of `timestamptz`.** Drift stores these as
///    Unix seconds. The repositories convert to ISO-8601 strings at the query
///    boundary, because the model classes' `fromRow` factories parse strings —
///    see `lib/core/db/row_mapping.dart`.
library;

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// A fresh row id. Replaces Postgres' `gen_random_uuid()` default.
String newId() => _uuid.v4();

/// `grocery_products` — one row per distinct catalog item.
///
/// The `unique (user_id, barcode)` constraint from migration 0002 becomes a
/// plain unique index on `barcode` alone: with the user dimension gone, that
/// is the same constraint. It stays nullable-unique, so the many barcode-less
/// manual entries (produce, damaged labels) don't collide with each other —
/// SQLite treats NULLs as distinct in a unique index, matching Postgres.
class GroceryProducts extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get barcode => text().nullable().unique()();
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  BoolColumn get offSynced => boolean().withDefault(const Constant(false))();
  TextColumn get categoryId =>
      text().nullable().references(GroceryCategories, #id,
          onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `grocery_categories` — user-named product groupings.
class GroceryCategories extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get name => text().unique()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `grocery_lists` — one shopping trip.
class GroceryLists extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get name => text()();
  TextColumn get store => text().nullable()();

  /// 'planned' | 'active' | 'done'. Migration 0005 made 'planned' the default
  /// and retired 0002's unused 'shopping'.
  TextColumn get status => text().withDefault(const Constant('planned'))();

  /// The user-chosen planned date **and time** (widened from `date` by
  /// migration 0006).
  DateTimeColumn get listDate => dateTime()();
  DateTimeColumn get shoppedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `grocery_list_items` — a product on a list, with the quantity and price for
/// this trip.
class GroceryListItems extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get listId =>
      text().references(GroceryLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get productId => text().references(GroceryProducts, #id)();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  RealColumn get price => real().nullable()();
  BoolColumn get checked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `grocery_price_entries` — the price ledger, source of truth for history and
/// comparison (docs/DATA_MODEL.md).
///
/// No `store` column: migration 0008 dropped it because nothing ever wrote it.
/// Store is reached by joining out through [listItemId] to the list, which is
/// what `fetchAnalyticsPurchases` does.
class GroceryPriceEntries extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get productId =>
      text().references(GroceryProducts, #id, onDelete: KeyAction.cascade)();
  RealColumn get price => real()();

  /// 'purchase' | 'shelf_check'. Left unconstrained, like the Postgres column,
  /// so an unrecognised value degrades rather than throwing —
  /// `GroceryPriceEntry.isPurchase` treats anything non-purchase as non-spend.
  TextColumn get source => text().withDefault(const Constant('purchase'))();

  /// `on delete set null`: deleting a list item must not erase the price
  /// history it produced, only the path back to its store.
  TextColumn get listItemId => text()
      .nullable()
      .references(GroceryListItems, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get observedAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `grocery_list_reminders` — the durable record behind a scheduled iOS local
/// notification, so reminders survive an app restart.
class GroceryListReminders extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get listId =>
      text().references(GroceryLists, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get triggerAt => dateTime()();

  /// null | 'daily' | 'weekly' | 'monthly' | 'yearly'. Unconstrained for the
  /// same reason as [GroceryPriceEntries.source]; `ReminderRepeat.fromDb`
  /// degrades an unknown value to "does not repeat".
  TextColumn get repeat => text().nullable()();

  /// The id handed to flutter_local_notifications.
  IntColumn get notificationId => integer()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `wifi_scans` — one assessment run.
///
/// `ssid`/`bssid`/`securityType`/`vendor` are nullable by design, not
/// oversight: reading them needs Apple's `wifi-info` entitlement, which a free
/// personal team cannot provision (docs/sub-apps/WIFI_SECURITY_CHECKER.md's
/// Tier A/B split). `gatewayIp` needs no entitlement and is plain text here
/// rather than Postgres' `inet`.
class WifiScans extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get ssid => text().nullable()();
  TextColumn get bssid => text().nullable()();
  TextColumn get securityType => text().nullable()();
  TextColumn get vendor => text().nullable()();
  TextColumn get gatewayIp => text().nullable()();

  /// 'safe' | 'caution' | 'unsafe'.
  TextColumn get verdict => text()();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `wifi_findings` — one probe's result within a scan. Rows rather than a JSON
/// blob on the scan so "how has this network trended" stays a plain query.
class WifiFindings extends Table {
  TextColumn get id => text().clientDefault(newId)();
  TextColumn get scanId =>
      text().references(WifiScans, #id, onDelete: KeyAction.cascade)();
  TextColumn get probe => text()();
  TextColumn get severity => text()();

  /// 'pass' | 'fail' | 'unknown' — `unknown` means the probe errored or timed
  /// out, kept distinct from `pass` so a degraded check never reads as a clean
  /// bill of health.
  TextColumn get status => text()();
  TextColumn get title => text()();
  TextColumn get detail => text().nullable()();
  TextColumn get advice => text().nullable()();

  /// Postgres held this as `text[]`; SQLite has no array type, so the matched
  /// dataset ids are stored as a JSON array string and converted at the query
  /// boundary (`row_mapping.dart`).
  TextColumn get matchedIds => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// `profiles` — app-wide preferences.
///
/// Kept as a table with a fixed single row (id [localProfileId]) rather than
/// collapsed into key-value prefs, so the shape still matches the Postgres
/// table sync will push to. `displayName` is now just a local nickname; it is
/// no longer mirrored from an auth user.
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();

  /// Free-form app preferences, JSON-encoded (Postgres `jsonb`).
  TextColumn get settings => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime().clientDefault(DateTime.now)();

  @override
  Set<Column> get primaryKey => {id};
}

/// The single [Profiles] row's id. Postgres keyed this by `auth.users.id`;
/// offline there is no auth user, and one device holds exactly one profile.
const localProfileId = 'local';

/// `subapp_settings` — per-sub-app preferences, keyed by sub-app id alone now
/// that the user dimension is gone.
class SubappSettings extends Table {
  TextColumn get subappId => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// JSON-encoded settings blob (Postgres `jsonb`).
  TextColumn get settings => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {subappId};
}
