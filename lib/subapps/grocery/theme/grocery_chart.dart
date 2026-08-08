import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/time_bucket.dart';

/// Day/Month/Year segmented control driving a chart's grouping. Shared by
/// Analytics and product price history so the two read identically.
class TimeBucketToggle extends StatelessWidget {
  const TimeBucketToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TimeBucket value;
  final ValueChanged<TimeBucket> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<TimeBucket>(
        groupValue: value,
        children: {
          for (final bucket in TimeBucket.values)
            bucket: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(bucket.label),
            ),
        },
        onValueChanged: (bucket) {
          if (bucket != null) onChanged(bucket);
        },
      ),
    );
  }
}

/// A bucketed series as bars (spend) or a line (price history).
///
/// Both variants share axis/tooltip handling so the day/month/year toggle
/// behaves the same in Analytics and on a product — only the shape and which
/// aggregate they read ([BucketedPoint.total] vs `.average`) differ.
class BucketedChart extends StatelessWidget {
  const BucketedChart.bars({
    super.key,
    required this.points,
    required this.bucket,
    required this.currencyFormatter,
  }) : _line = false;

  const BucketedChart.line({
    super.key,
    required this.points,
    required this.bucket,
    required this.currencyFormatter,
  }) : _line = true;

  final List<BucketedPoint> points;
  final TimeBucket bucket;

  /// Formats a value for tooltips — passed in so this widget stays unaware of
  /// the user's currency setting.
  final String Function(double) currencyFormatter;

  final bool _line;

  /// Line charts show the mean price in a bucket; summing repeated
  /// observations of one product's price would be meaningless.
  double _valueOf(BucketedPoint point) => _line ? point.average : point.total;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const Center(child: Text('Not enough data to chart.'));
    }

    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    // A single point has no bar/line to compare against; fl_chart also can't
    // derive a sensible axis interval from one value.
    if (points.length == 1) {
      final only = points.single;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              currencyFormatter(_valueOf(only)),
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              bucket.formatFull(only.bucket),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    final titles = FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: const AxisTitles(
        sideTitles: SideTitles(showTitles: true, reservedSize: 44),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          // With many buckets (a year of days) every label would overlap, so
          // thin them to a readable number while always keeping the ends.
          interval: 1,
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (index < 0 || index >= points.length) {
              return const SizedBox.shrink();
            }
            final step = (points.length / 6).ceil();
            if (points.length > 6 &&
                index % step != 0 &&
                index != points.length - 1) {
              return const SizedBox.shrink();
            }
            return SideTitleWidget(
              meta: meta,
              child: Text(
                bucket.formatAxis(points[index].bucket),
                style: const TextStyle(fontSize: 11),
              ),
            );
          },
        ),
      ),
    );

    if (_line) {
      return LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), _valueOf(points[i])),
              ],
              isCurved: false,
              color: primary,
              barWidth: 2,
              dotData: const FlDotData(show: true),
            ),
          ],
          titlesData: titles,
          gridData: const FlGridData(show: true),
          borderData: FlBorderData(show: false),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  LineTooltipItem(
                    '${bucket.formatFull(points[spot.x.toInt()].bucket)}\n'
                    '${currencyFormatter(spot.y)}',
                    TextStyle(color: theme.colorScheme.onInverseSurface),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: _valueOf(points[i]),
                  color: primary,
                  width: 16,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ],
        titlesData: titles,
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              '${bucket.formatFull(points[group.x].bucket)}\n'
              '${currencyFormatter(rod.toY)}',
              TextStyle(color: theme.colorScheme.onInverseSurface),
            ),
          ),
        ),
      ),
    );
  }
}
