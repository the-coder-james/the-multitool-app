import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/open_prices_client.dart';

void main() {
  group('describeObservationAge', () {
    test('the 28-day case that used to read as current', () {
      // The regression this guards: `age.inDays ~/ 30` put everything under a
      // month in the "this month" bucket, so a price observed on 2 July and
      // viewed on 30 July described itself as current.
      expect(describeObservationAge(const Duration(days: 28)), '4 weeks ago');
      expect(describeObservationAge(const Duration(days: 29)), '4 weeks ago');
    });

    test('recent observations degrade by day', () {
      expect(describeObservationAge(Duration.zero), 'today');
      expect(describeObservationAge(const Duration(hours: 23)), 'today');
      expect(describeObservationAge(const Duration(days: 1)), 'yesterday');
      expect(describeObservationAge(const Duration(days: 3)), '3 days ago');
      expect(describeObservationAge(const Duration(days: 6)), '6 days ago');
    });

    test('then by week', () {
      expect(describeObservationAge(const Duration(days: 7)), 'last week');
      expect(describeObservationAge(const Duration(days: 13)), 'last week');
      expect(describeObservationAge(const Duration(days: 14)), '2 weeks ago');
    });

    test('then by month', () {
      expect(describeObservationAge(const Duration(days: 31)), 'last month');
      expect(describeObservationAge(const Duration(days: 90)), '3 months ago');
    });

    test('23 months is not "1 year ago"', () {
      // Truncating with ~/ 12 reported 23 months as a single year, losing
      // almost a year of staleness at the boundary.
      expect(describeObservationAge(const Duration(days: 700)), 'about 2 years ago');
    });

    test('years read as approximate', () {
      expect(
        describeObservationAge(const Duration(days: 365)),
        'about a year ago',
      );
      expect(
        describeObservationAge(const Duration(days: 1100)),
        'about 3 years ago',
      );
    });

    test('a negative age never renders', () {
      // Device clock behind the server's — better than "-3 days ago".
      expect(describeObservationAge(const Duration(days: -3)), 'just now');
    });

    test('every bucket boundary produces a non-empty label', () {
      for (var d = 0; d <= 800; d++) {
        final label = describeObservationAge(Duration(days: d));
        expect(label, isNotEmpty, reason: 'day $d produced an empty label');
        expect(label, isNot(contains('-')), reason: 'day $d rendered negative');
      }
    });
  });
}
