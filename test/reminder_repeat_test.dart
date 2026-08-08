import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_list_reminder.dart';

void main() {
  group('ReminderRepeat.fromDb', () {
    test('round-trips every known cadence', () {
      for (final repeat in ReminderRepeat.values) {
        expect(ReminderRepeat.fromDb(repeat.name), repeat);
      }
    });

    test('null means "does not repeat"', () {
      expect(ReminderRepeat.fromDb(null), isNull);
    });

    test('an unknown value degrades to null instead of throwing', () {
      // The regression this guards: firstWhere with no orElse threw
      // "Bad state: No element", and the throw surfaced inside
      // fetchReminders where the provider's `.value ?? const []` swallowed
      // it — so the toggle silently read "off" for a list that had a
      // reminder. `repeat` is plain text with no CHECK constraint, so a
      // value from a newer schema or a manual fix is reachable.
      expect(ReminderRepeat.fromDb('biweekly'), isNull);
      expect(ReminderRepeat.fromDb(''), isNull);
      expect(ReminderRepeat.fromDb('DAILY'), isNull); // case-sensitive
    });
  });
}
