import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// `WifiScan`/`WifiFinding` are drift's generated row classes; this file deals
// in the `Assessment`/`Finding` models and only ever calls `.toRowMap()` on a
// row, so the generated names need not be in scope.
import '../../../core/db/app_database.dart' hide WifiFinding, WifiScan;
import '../../../core/db/row_extensions.dart';
import '../../../core/db/row_mapping.dart';
import '../../../core/db/tables.dart';
import '../../../core/supabase/supabase_providers.dart';
import 'dataset_updater.dart';
import 'vulnerability_dataset.dart';
import 'wifi_assessment.dart';
import 'wifi_network_info.dart';
import 'wifi_probe_service.dart';

/// Persistence for Wi-Fi scans and their findings —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md §5.
class WifiRepository {
  WifiRepository(this._db);

  final AppDatabase _db;

  /// Saves an assessment and its findings, returning the stored scan id.
  ///
  /// Scan and findings go in one transaction: a failure partway through used
  /// to be impossible to observe because PostgREST inserted the findings list
  /// atomically, but two separate local writes are not atomic on their own. A
  /// scan row without its findings would recompute its verdict from an empty
  /// list and report "Safe" — the most dangerous direction to be wrong in
  /// (docs/sub-apps/WIFI_SECURITY_CHECKER.md §9).
  Future<String> saveAssessment(Assessment assessment) async {
    final scanId = newId();

    await _db.transaction(() async {
      final scan = assessment.toInsert();
      await _db.into(_db.wifiScans).insert(
            WifiScansCompanion.insert(
              id: Value(scanId),
              ssid: Value(scan['ssid'] as String?),
              bssid: Value(scan['bssid'] as String?),
              securityType: Value(scan['security_type'] as String?),
              vendor: Value(scan['vendor'] as String?),
              gatewayIp: Value(scan['gateway_ip'] as String?),
              verdict: scan['verdict'] as String,
            ),
          );

      if (assessment.findings.isEmpty) return;

      await _db.batch((batch) {
        for (final finding in assessment.findings) {
          final row = finding.toInsert(scanId);
          batch.insert(
            _db.wifiFindings,
            WifiFindingsCompanion.insert(
              scanId: scanId,
              probe: row['probe'] as String,
              severity: row['severity'] as String,
              status: row['status'] as String,
              title: row['title'] as String,
              detail: Value(row['detail'] as String?),
              advice: Value(row['advice'] as String?),
              // Postgres took a `text[]` directly; SQLite has no array type,
              // so the ids are stored as a JSON string (tables.dart).
              matchedIds: Value(
                encodeStringList((row['matched_ids'] as List).cast<String>()),
              ),
            ),
          );
        }
      });
    });

    return scanId;
  }

  /// Past scans, newest first, without their findings — the history list only
  /// needs the verdict and timestamp, so it avoids the join.
  Future<List<Assessment>> fetchHistory({int limit = 50}) async {
    final rows = await (_db.select(_db.wifiScans)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();

    return [
      for (final row in rows) Assessment.fromMap(row.toRowMap()),
    ];
  }

  /// One scan with its findings, for the detail view.
  Future<Assessment> fetchScan(String scanId) async {
    final row = await (_db.select(_db.wifiScans)
          ..where((t) => t.id.equals(scanId)))
        .getSingle();

    final findingRows = await (_db.select(_db.wifiFindings)
          ..where((t) => t.scanId.equals(scanId)))
        .get();

    final findings = [
      for (final f in findingRows) Finding.fromMap(f.toRowMap()),
    ]..sort((a, b) => b.severity.index.compareTo(a.severity.index));

    // Sorted in Dart rather than SQL: `severity` is stored as text, so
    // `ORDER BY severity DESC` would order it alphabetically
    // (medium > low > info > high > critical) instead of by actual severity.
    // The Postgres query had the same latent flaw; the enum's own ordering is
    // the only correct one.
    return Assessment.fromMap(row.toRowMap(), findings: findings);
  }

  /// Deletes all scan history.
  ///
  /// Offered because an SSID/BSSID pair is effectively a location trail (spec
  /// §5). `wifi_findings` goes with it via `on delete cascade`.
  Future<void> clearHistory() async {
    await _db.delete(_db.wifiScans).go();
  }
}

final wifiRepositoryProvider = Provider<WifiRepository>(
  (ref) => WifiRepository(ref.watch(appDatabaseProvider)),
);

final wifiNetworkInfoProvider = Provider<WifiNetworkInfo>(
  (ref) => WifiNetworkInfo(),
);

/// Dataset updates are the one genuinely remote piece of this sub-app: they
/// fetch public advisory data, not user data. The client is null when no
/// backend is configured, in which case updating reports as unavailable and
/// the bundled dataset stays in effect.
final wifiDatasetUpdaterProvider = Provider<DatasetUpdater>(
  (ref) => DatasetUpdater(ref.watch(supabaseClientProvider)),
);

/// The dataset in effect: a previously downloaded copy when one is cached,
/// otherwise the bundled asset.
///
/// Not `autoDispose` — every probe run reads it, and re-reading the file on
/// each scan buys nothing. Invalidate it explicitly after an update so the
/// new rules take effect without an app restart.
final wifiDatasetProvider = FutureProvider<VulnerabilityDataset>(
  (ref) => ref.watch(wifiDatasetUpdaterProvider).loadEffective(),
);

/// Current interface facts (device IP, gateway, mask). Null fields are
/// expected on the Simulator.
final wifiInterfaceProvider = FutureProvider.autoDispose<WifiInterfaceInfo>(
  (ref) => ref.watch(wifiNetworkInfoProvider).read(),
);

final wifiHistoryProvider = FutureProvider.autoDispose<List<Assessment>>(
  (ref) => ref.watch(wifiRepositoryProvider).fetchHistory(),
);

final wifiScanProvider =
    FutureProvider.autoDispose.family<Assessment, String>((ref, scanId) {
  return ref.watch(wifiRepositoryProvider).fetchScan(scanId);
});

/// Runs a full assessment and persists it.
///
/// Returns the saved scan id so the caller can navigate straight to its
/// detail view.
///
/// Invalidates [wifiHistoryProvider] here, in the same path that writes —
/// the Grocery sub-app shipped a bug where Catalog and Analytics showed stale
/// (usually empty) data until an app restart, because every provider is
/// `autoDispose` but nothing invalidated them after a write.
Future<String> runAssessment(
  WidgetRef ref, {
  void Function(Probe probe)? onProbeComplete,
}) async {
  final dataset = await ref.read(wifiDatasetProvider.future);
  final interface = await ref.read(wifiNetworkInfoProvider).read();
  final probes = WifiProbeService(dataset: dataset);

  final findings = await probes.runAll(
    gatewayIp: interface.gatewayIp,
    onProbeComplete: onProbeComplete,
  );

  final assessment = Assessment(
    findings: findings,
    gatewayIp: interface.gatewayIp,
  );

  final scanId = await ref.read(wifiRepositoryProvider).saveAssessment(
        assessment,
      );

  ref.invalidate(wifiHistoryProvider);
  return scanId;
}
