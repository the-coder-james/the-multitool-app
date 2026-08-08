import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/time_bucket.dart';

void main() {
  group('TimeBucket.truncate', () {
    final time = DateTime(2026, 7, 28, 15, 42, 10);

    test('day keeps the date, drops the time', () {
      expect(TimeBucket.day.truncate(time), DateTime(2026, 7, 28));
    });

    test('month collapses to first-of-month', () {
      expect(TimeBucket.month.truncate(time), DateTime(2026, 7));
    });

    test('year collapses to first-of-year', () {
      expect(TimeBucket.year.truncate(time), DateTime(2026));
    });
  });

  group('bucketSeries', () {
    test('groups same-day purchases into one point', () {
      final points = bucketSeries([
        (DateTime(2026, 7, 28, 9), 10.0),
        (DateTime(2026, 7, 28, 18), 15.0),
        (DateTime(2026, 7, 29, 9), 4.0),
      ], TimeBucket.day);

      expect(points, hasLength(2));
      expect(points.first.total, 25.0);
      expect(points.first.count, 2);
      expect(points.first.average, 12.5);
      expect(points.last.total, 4.0);
    });

    test('same data regroups by month and by year', () {
      final values = [
        (DateTime(2025, 1, 5), 10.0),
        (DateTime(2025, 6, 5), 20.0),
        (DateTime(2026, 1, 5), 30.0),
      ];

      expect(bucketSeries(values, TimeBucket.month), hasLength(3));

      final yearly = bucketSeries(values, TimeBucket.year);
      expect(yearly, hasLength(2));
      expect(yearly.first.total, 30.0); // 2025: 10 + 20
      expect(yearly.last.total, 30.0); // 2026: 30
    });

    test('returns points oldest first regardless of input order', () {
      final points = bucketSeries([
        (DateTime(2026, 3, 1), 3.0),
        (DateTime(2026, 1, 1), 1.0),
        (DateTime(2026, 2, 1), 2.0),
      ], TimeBucket.month);

      expect(
        points.map((p) => p.bucket),
        [DateTime(2026), DateTime(2026, 2), DateTime(2026, 3)],
      );
    });

    test('average is the mean, not the sum — price trends must not stack', () {
      final points = bucketSeries([
        (DateTime(2026, 7, 1), 50.0),
        (DateTime(2026, 7, 15), 60.0),
      ], TimeBucket.month);

      expect(points.single.average, 55.0);
      expect(points.single.total, 110.0);
    });

    test('empty input yields no points', () {
      expect(bucketSeries(const [], TimeBucket.month), isEmpty);
    });

    test('coarsening never drops data — every value stays counted', () {
      final values = [
        for (var i = 1; i <= 28; i++) (DateTime(2026, 2, i), 1.0),
      ];

      for (final bucket in TimeBucket.values) {
        final points = bucketSeries(values, bucket);
        expect(
          points.fold<int>(0, (sum, p) => sum + p.count),
          28,
          reason: 'bucket $bucket lost rows',
        );
        expect(points.fold<double>(0, (sum, p) => sum + p.total), 28.0);
      }
    });
  });
}
