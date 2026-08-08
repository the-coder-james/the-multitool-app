import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'e2e_flags.dart';
import 'grocery_list_reminder.dart';

/// Schedules/cancels the local iOS notifications backing
/// [GroceryListReminder] rows. Lazily initializes the plugin + IANA timezone
/// database on first use — self-contained to the Grocery sub-app rather than
/// wired into shell-level `main.dart`, since no other sub-app needs
/// notifications yet.
class GroceryNotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  var _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    // DarwinInitializationSettings' own defaults (requestAlertPermission /
    // requestSoundPermission / requestBadgePermission = true) trigger the OS
    // permission prompt as a side effect of `initialize()` itself, entirely
    // independent of `requestPermission()` below — so the e2e skip flag has
    // to disable these too, or the prompt fires on the very first call to
    // any method here (e.g. `isInFuture`, reached before `requestPermission`
    // ever runs).
    await _plugin.initialize(
      settings: InitializationSettings(
        iOS: DarwinInitializationSettings(
          requestAlertPermission: !skipPermissionPromptsForE2e,
          requestSoundPermission: !skipPermissionPromptsForE2e,
          requestBadgePermission: !skipPermissionPromptsForE2e,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: !skipPermissionPromptsForE2e,
          requestSoundPermission: !skipPermissionPromptsForE2e,
          requestBadgePermission: !skipPermissionPromptsForE2e,
        ),
        android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  /// Prompts for notification permission (iOS/macOS) — call before
  /// scheduling the first reminder. Returns whether permission was granted.
  Future<bool> requestPermission() async {
    if (skipPermissionPromptsForE2e) return false;
    await _ensureInitialized();
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final granted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return granted ?? true; // non-iOS platforms: assume granted
  }

  /// Reinterprets [triggerAt]'s raw year/month/day/hour/minute (the user's
  /// intended wall-clock time — see [GroceryRepository.addReminder]'s doc
  /// comment for why [triggerAt] itself can't be trusted as UTC) as a time
  /// in [timezoneName]. Falls back to UTC if the name isn't a recognized
  /// IANA zone, rather than silently misfiring in an unintended zone.
  Future<tz.TZDateTime> _resolve(DateTime triggerAt, String timezoneName) async {
    await _ensureInitialized();
    final location = tz.timeZoneDatabase.locations.containsKey(timezoneName)
        ? tz.getLocation(timezoneName)
        : tz.UTC;
    return tz.TZDateTime(
      location,
      triggerAt.year,
      triggerAt.month,
      triggerAt.day,
      triggerAt.hour,
      triggerAt.minute,
    );
  }

  /// Whether [triggerAt], interpreted in [timezoneName], is still ahead of
  /// now — used to skip scheduling a reminder that's already past-due
  /// (`zonedSchedule` throws on a past date).
  Future<bool> isInFuture(DateTime triggerAt, String timezoneName) async {
    final resolved = await _resolve(triggerAt, timezoneName);
    return resolved.isAfter(tz.TZDateTime.now(resolved.location));
  }

  /// Schedules a local notification for a list reminder. [notificationId]
  /// must be stable per reminder (stored alongside the reminder row) so it
  /// can later be cancelled/rescheduled. [timezoneName] is the user's
  /// configured Grocery Tracker timezone (`GrocerySettings.timezone`).
  Future<void> schedule({
    required int notificationId,
    required String listName,
    required DateTime triggerAt,
    required String timezoneName,
    ReminderRepeat? repeat,
  }) async {
    final scheduledDate = await _resolve(triggerAt, timezoneName);
    await _plugin.zonedSchedule(
      id: notificationId,
      title: 'Upcoming shopping list',
      body: listName,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'grocery_reminders',
          'Grocery list reminders',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: _matchComponents(repeat),
    );
  }

  Future<void> cancel(int notificationId) async {
    await _ensureInitialized();
    await _plugin.cancel(id: notificationId);
  }

  DateTimeComponents? _matchComponents(ReminderRepeat? repeat) =>
      switch (repeat) {
        null => null,
        ReminderRepeat.daily => DateTimeComponents.time,
        ReminderRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
        ReminderRepeat.monthly => DateTimeComponents.dayOfMonthAndTime,
        ReminderRepeat.yearly => DateTimeComponents.dateAndTime,
      };
}

final groceryNotificationServiceProvider =
    Provider<GroceryNotificationService>((ref) => GroceryNotificationService());
