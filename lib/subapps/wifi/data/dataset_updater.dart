import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'vulnerability_dataset.dart';

/// Outcome of a dataset update check, so the UI can say what actually
/// happened rather than just spinning and stopping.
enum DatasetUpdateStatus {
  /// A newer dataset was downloaded and cached.
  updated,

  /// The remote dataset is the same version (or older) than what we have.
  upToDate,

  /// Could not reach the server, or the payload was unusable.
  failed,
}

class DatasetUpdateResult {
  const DatasetUpdateResult(this.status, {this.version, this.entryCount, this.message});

  final DatasetUpdateStatus status;
  final String? version;
  final int? entryCount;

  /// Human-readable reason, set on [DatasetUpdateStatus.failed].
  final String? message;
}

/// Fetches newer vulnerability datasets from Supabase Storage and caches them
/// on disk — docs/sub-apps/WIFI_SECURITY_CHECKER.md §6.
///
/// Exists because the dataset ships as a **bundled asset**, and changing a
/// bundled asset breaks Shorebird patching (`UnpatchableChangeException`,
/// CLAUDE.md). Without a remote source, adding one vulnerability entry would
/// require a full `make ipa` and a re-sideload. Security data changes on its
/// own schedule, so it should not be welded to the app release cycle.
///
/// Precedence is: **cached download > bundled asset**. The bundled copy is the
/// floor, never the ceiling — it guarantees the checker works on a fresh
/// install with no network, which matters because the network under
/// assessment may be the broken thing.
class DatasetUpdater {
  DatasetUpdater(this._client, {Future<Directory> Function()? cacheDirectory})
      : _cacheDirectory = cacheDirectory ?? getApplicationSupportDirectory;

  /// Null when no backend is configured. Updating is then unavailable, but the
  /// checker itself still works: [loadEffective] falls back to the bundled
  /// dataset, which is exactly the "fresh install, no network" path that
  /// already had to work.
  final SupabaseClient? _client;
  final Future<Directory> Function() _cacheDirectory;

  static const bucket = 'wifi-dataset';
  static const objectPath = 'vulns.json';
  static const cacheFileName = 'wifi_vulns_cache.json';

  /// The dataset the app should use: whichever of the cached download and the
  /// bundled asset is **newer**.
  ///
  /// Not simply "cache wins". A new app release can ship a bundled dataset
  /// newer than whatever was last downloaded, and an unconditional cache
  /// preference would shadow it forever — the user would install an update
  /// containing new rules and silently keep running the old ones. Comparing
  /// versions means the freshest data wins regardless of how it arrived.
  ///
  /// A corrupt or unparseable cache falls through to the bundle rather than
  /// throwing: a half-written file must not brick the checker.
  Future<VulnerabilityDataset> loadEffective() async {
    final bundled = await VulnerabilityDataset.load();
    final cached = await _readCache();
    if (cached == null) return bundled;
    return isNewer(cached.version, bundled.version) ? cached : bundled;
  }

  /// Downloads the remote dataset and caches it if it is newer than what we
  /// currently use.
  ///
  /// "Newer" is a plain string comparison on the `version` field, which works
  /// because versions are ISO dates (`2026-08-01`). That is a deliberate
  /// constraint on the format, not an accident — see [isNewer].
  Future<DatasetUpdateResult> checkForUpdate() async {
    final VulnerabilityDataset current;
    try {
      current = await loadEffective();
    } on Object catch (e) {
      return DatasetUpdateResult(
        DatasetUpdateStatus.failed,
        message: 'Could not read the current dataset ($e).',
      );
    }

    final client = _client;
    if (client == null) {
      return DatasetUpdateResult(
        DatasetUpdateStatus.failed,
        version: current.version,
        message: 'Dataset updates need a backend, which is not configured.',
      );
    }

    final Uint8ListLike bytes;
    try {
      bytes = await client.storage.from(bucket).download(objectPath);
    } on Object catch (e) {
      return DatasetUpdateResult(
        DatasetUpdateStatus.failed,
        version: current.version,
        message: _friendlyError(e),
      );
    }

    final VulnerabilityDataset remote;
    try {
      remote = VulnerabilityDataset.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
      );
    } on Object {
      // A malformed remote payload must never replace a working local one.
      return const DatasetUpdateResult(
        DatasetUpdateStatus.failed,
        message: 'The downloaded dataset could not be read.',
      );
    }

    if (!isNewer(remote.version, current.version)) {
      return DatasetUpdateResult(
        DatasetUpdateStatus.upToDate,
        version: current.version,
        entryCount: current.entryCount,
      );
    }

    try {
      await _writeCache(utf8.decode(bytes));
    } on Object catch (e) {
      return DatasetUpdateResult(
        DatasetUpdateStatus.failed,
        message: 'Downloaded, but could not be saved ($e).',
      );
    }

    return DatasetUpdateResult(
      DatasetUpdateStatus.updated,
      version: remote.version,
      entryCount: remote.entryCount,
    );
  }

  /// Whether [remote] should replace [current].
  ///
  /// Simple lexicographic comparison, which is correct **only** because
  /// versions are zero-padded ISO dates. Enforced rather than assumed: a
  /// version that isn't `YYYY-MM-DD` is treated as not-newer, so a malformed
  /// upload can never downgrade a working dataset.
  static bool isNewer(String remote, String current) {
    if (!_isIsoDate(remote)) return false;
    if (!_isIsoDate(current)) return true;
    return remote.compareTo(current) > 0;
  }

  static final _isoDate = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static bool _isIsoDate(String value) => _isoDate.hasMatch(value);

  /// Deletes the cached dataset, reverting to the bundled asset.
  Future<void> clearCache() async {
    final file = await _cacheFile();
    if (file.existsSync()) await file.delete();
  }

  Future<File> _cacheFile() async {
    final dir = await _cacheDirectory();
    return File('${dir.path}/$cacheFileName');
  }

  Future<VulnerabilityDataset?> _readCache() async {
    try {
      final file = await _cacheFile();
      if (!file.existsSync()) return null;
      return VulnerabilityDataset.fromJson(
        jsonDecode(await file.readAsString()) as Map<String, dynamic>,
      );
    } on Object {
      // Corrupt or half-written cache: fall back to the bundle.
      return null;
    }
  }

  Future<void> _writeCache(String contents) async {
    final file = await _cacheFile();
    await file.parent.create(recursive: true);
    // Write to a temp file then rename, so an interrupted write cannot leave a
    // truncated cache that shadows the good bundled copy.
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(file.path);
  }

  static String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('not_found') || text.contains('404')) {
      return 'No dataset has been published yet.';
    }
    return 'Could not reach the update server.';
  }
}

/// `download()` returns `Uint8List`; aliased so this file needs no extra import
/// purely for the type annotation.
typedef Uint8ListLike = List<int>;
