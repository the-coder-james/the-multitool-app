/// An iOS-Reminders-style notification rule attached to a list
/// (`grocery_list_reminders`, docs/DATA_MODEL.md) — an absolute trigger time
/// plus an optional repeat rule. The durable record backing an actual
/// `flutter_local_notifications` local notification, so reminders survive
/// app restarts and can be rescheduled.
class GroceryListReminder {
  GroceryListReminder({
    required this.id,
    required this.listId,
    required this.triggerAt,
    required this.repeat,
    required this.notificationId,
  });

  factory GroceryListReminder.fromRow(Map<String, dynamic> row) =>
      GroceryListReminder(
        id: row['id'] as String,
        listId: row['list_id'] as String,
        triggerAt: DateTime.parse(row['trigger_at'] as String),
        repeat: ReminderRepeat.fromDb(row['repeat'] as String?),
        notificationId: row['notification_id'] as int,
      );

  final String id;
  final String listId;
  final DateTime triggerAt;
  final ReminderRepeat? repeat;
  final int notificationId;
}

enum ReminderRepeat {
  daily,
  weekly,
  monthly,
  yearly;

  /// Null for "does not repeat" **and** for any value this build does not
  /// recognise.
  ///
  /// `repeat` is plain `text` with no CHECK constraint, so a value written
  /// outside this build is possible: a manual fix, a migration adding a new
  /// cadence, or a device running older Dart than the schema. `firstWhere`
  /// with no `orElse` threw `Bad state: No element` on those, and the throw
  /// surfaced from inside `fetchReminders` — where the provider's `.value ??
  /// const []` swallowed it, so the toggle silently read "off" for a list
  /// that *does* have a reminder.
  ///
  /// Degrading to null shows the reminder as one-shot rather than hiding it.
  static ReminderRepeat? fromDb(String? value) {
    if (value == null) return null;
    for (final repeat in ReminderRepeat.values) {
      if (repeat.name == value) return repeat;
    }
    return null;
  }

  String get label => switch (this) {
        ReminderRepeat.daily => 'Daily',
        ReminderRepeat.weekly => 'Weekly',
        ReminderRepeat.monthly => 'Monthly',
        ReminderRepeat.yearly => 'Yearly',
      };
}
