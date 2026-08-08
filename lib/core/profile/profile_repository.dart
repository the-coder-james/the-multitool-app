import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/app_database.dart';
import '../db/row_extensions.dart';
import '../db/row_mapping.dart';
import '../db/tables.dart';

/// The local profile row — display name and app-wide preferences.
///
/// Offline-first: this is a single row keyed by [localProfileId], created when
/// the database is first opened, and it exists whether or not anyone has ever
/// signed in. Sync (when enabled) mirrors it to the `profiles` table; it is
/// never read from there.
class ProfileRepository {
  ProfileRepository(this._db);

  final AppDatabase _db;

  /// Always non-null in practice — the row is created in `beforeOpen`. Kept
  /// nullable to match the previous signature, which the profile screen's
  /// `FutureProvider<Map<String, dynamic>?>` still expects.
  Future<Map<String, dynamic>?> fetch() async {
    final row = await (_db.select(_db.profiles)
          ..where((t) => t.id.equals(localProfileId)))
        .getSingleOrNull();
    return row?.toRowMap();
  }

  Future<void> updateDisplayName(String name) async {
    await (_db.update(_db.profiles)
          ..where((t) => t.id.equals(localProfileId)))
        .write(ProfilesCompanion(displayName: Value(name)));
  }

  /// Read-modify-write on the `settings` blob.
  ///
  /// Wrapped in a transaction, unlike the Supabase version: there the round
  /// trip made a lost update unlikely, but locally two rapid setting toggles
  /// can interleave read-read-write-write and silently drop the first.
  Future<void> updateSetting(String key, Object? value) async {
    await _db.transaction(() async {
      final row = await (_db.select(_db.profiles)
            ..where((t) => t.id.equals(localProfileId)))
          .getSingleOrNull();

      final settings = decodeJsonMap(row?.settings)..[key] = value;

      await (_db.update(_db.profiles)
            ..where((t) => t.id.equals(localProfileId)))
          .write(ProfilesCompanion(settings: Value(encodeJsonMap(settings))));
    });
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(appDatabaseProvider)),
);

/// The profile row. No longer gated on a session: the profile exists locally,
/// so this resolves the same whether or not sync is enabled.
final profileProvider = FutureProvider<Map<String, dynamic>?>(
  (ref) => ref.watch(profileRepositoryProvider).fetch(),
);
