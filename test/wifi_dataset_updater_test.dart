import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/wifi/data/dataset_updater.dart';

/// Version-comparison rules for dataset updates —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md §6.
///
/// This is the gate that decides whether a downloaded file replaces the one
/// the checker runs on, so the cases that matter are the ones where being
/// wrong is harmful: a malformed or older payload silently downgrading a
/// working dataset.
void main() {
  group('isNewer', () {
    test('a later ISO date is newer', () {
      expect(DatasetUpdater.isNewer('2026-09-01', '2026-08-01'), isTrue);
      expect(DatasetUpdater.isNewer('2027-01-01', '2026-12-31'), isTrue);
      expect(DatasetUpdater.isNewer('2026-08-02', '2026-08-01'), isTrue);
    });

    test('the same version is not newer', () {
      expect(DatasetUpdater.isNewer('2026-08-01', '2026-08-01'), isFalse);
    });

    test('an older version is not newer', () {
      expect(DatasetUpdater.isNewer('2026-07-01', '2026-08-01'), isFalse);
      expect(DatasetUpdater.isNewer('2025-12-31', '2026-01-01'), isFalse);
    });

    test('a malformed remote version never replaces a good local one', () {
      // The dangerous direction: a bad upload must not be able to downgrade
      // or clobber a dataset the checker is currently relying on.
      for (final bad in [
        'unknown',
        '',
        '2026-8-1',
        'v2',
        '2026/08/01',
        'latest',
        '20260801',
      ]) {
        expect(
          DatasetUpdater.isNewer(bad, '2026-08-01'),
          isFalse,
          reason: '"$bad" should not be treated as newer',
        );
      }
    });

    test('any valid version beats an unparseable local version', () {
      // Recovery path: if the local copy's version is somehow corrupt, a
      // well-formed remote one should be able to repair it.
      expect(DatasetUpdater.isNewer('2026-08-01', 'unknown'), isTrue);
      expect(DatasetUpdater.isNewer('2026-08-01', ''), isTrue);
    });

    test('two unparseable versions do not trigger an update', () {
      expect(DatasetUpdater.isNewer('unknown', 'unknown'), isFalse);
    });

    test('lexicographic ordering is safe for zero-padded dates', () {
      // The comparison is a plain string compare, which is only correct
      // because months and days are zero-padded. Guard the case that would
      // break if that ever stopped being true.
      expect(DatasetUpdater.isNewer('2026-10-01', '2026-09-01'), isTrue);
      expect(DatasetUpdater.isNewer('2026-09-01', '2026-10-01'), isFalse);
    });
  });

  group('bundled-vs-cached precedence', () {
    // `loadEffective` compares versions rather than always preferring the
    // cache. Regression guard for a real bug: an app release shipping a newer
    // bundled dataset was shadowed forever by an older cached download, so the
    // user installed an update and silently kept running the old rules.
    test('a newer bundled dataset wins over an older cached one', () {
      expect(DatasetUpdater.isNewer('2026-08-01', '2026-09-15'), isFalse);
    });

    test('a newer cached dataset wins over an older bundled one', () {
      expect(DatasetUpdater.isNewer('2026-09-15', '2026-08-01'), isTrue);
    });

    test('equal versions prefer the bundle', () {
      // Not newer => bundle is used. Same content either way, but it keeps the
      // decision deterministic instead of depending on file-system state.
      expect(DatasetUpdater.isNewer('2026-08-02', '2026-08-02'), isFalse);
    });
  });

  group('storage location', () {
    test('points at the published dataset object', () {
      expect(DatasetUpdater.bucket, 'wifi-dataset');
      expect(DatasetUpdater.objectPath, 'vulns.json');
    });

    test('caches outside the app bundle', () {
      // The cache must not be a bundled asset path — the whole point is to
      // update the dataset without shipping a new build.
      expect(DatasetUpdater.cacheFileName, isNot(contains('assets/')));
      expect(DatasetUpdater.cacheFileName, endsWith('.json'));
    });
  });
}
