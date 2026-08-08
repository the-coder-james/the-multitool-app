import 'package:intl/intl.dart';

/// How a time series is grouped before charting — the day/month/year toggle
/// shared by Analytics' spend chart and a product's price history.
///
/// This changes *granularity*, not the visible window: every data point is
/// always included, just grouped more or less coarsely. Picking `year` on a
/// six-month history yields a single bucket rather than an empty chart.
enum TimeBucket {
  day('Day'),
  month('Month'),
  year('Year');

  const TimeBucket(this.label);

  /// Segmented-control label.
  final String label;

  /// Truncates [time] to the start of its bucket, so values landing in the
  /// same bucket compare equal and group together.
  DateTime truncate(DateTime time) => switch (this) {
        TimeBucket.day => DateTime(time.year, time.month, time.day),
        TimeBucket.month => DateTime(time.year, time.month),
        TimeBucket.year => DateTime(time.year),
      };

  /// Axis label for a bucket start. Deliberately terse — these render in a
  /// ~11px axis tick where a full date would overlap its neighbours.
  String formatAxis(DateTime time) => switch (this) {
        TimeBucket.day => DateFormat.Md().format(time),
        TimeBucket.month => DateFormat.MMM().format(time),
        TimeBucket.year => DateFormat.y().format(time),
      };

  /// Full label for tooltips and list rows, where there is room to be
  /// unambiguous about which day/month/year a point refers to.
  String formatFull(DateTime time) => switch (this) {
        TimeBucket.day => DateFormat.yMMMd().format(time),
        TimeBucket.month => DateFormat.yMMM().format(time),
        TimeBucket.year => DateFormat.y().format(time),
      };
}

/// One aggregated point in a bucketed series.
class BucketedPoint {
  BucketedPoint({
    required this.bucket,
    required this.total,
    required this.average,
    required this.count,
  });

  /// Start of the bucket (already truncated).
  final DateTime bucket;

  /// Sum of the values falling in this bucket — what spend charts show.
  final double total;

  /// Mean of those values — what price-history charts show, since summing
  /// several observations of the same price is meaningless.
  final double average;

  final int count;
}

/// Groups [values] into [bucket]-sized buckets, oldest first.
///
/// Kept as a free function over `(DateTime, double)` pairs so both callers can
/// use it without a shared row type — purchases and price entries have
/// nothing else in common.
List<BucketedPoint> bucketSeries(
  Iterable<(DateTime, double)> values,
  TimeBucket bucket,
) {
  final totals = <DateTime, (double sum, int count)>{};
  for (final (time, value) in values) {
    final key = bucket.truncate(time);
    final existing = totals[key] ?? (0.0, 0);
    totals[key] = (existing.$1 + value, existing.$2 + 1);
  }

  final points = [
    for (final entry in totals.entries)
      BucketedPoint(
        bucket: entry.key,
        total: entry.value.$1,
        average: entry.value.$1 / entry.value.$2,
        count: entry.value.$2,
      ),
  ]..sort((a, b) => a.bucket.compareTo(b.bucket));

  return points;
}
