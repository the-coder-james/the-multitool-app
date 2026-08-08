import 'package:intl/intl.dart';

/// `listDate`'s date + time, e.g. "Jul 26, 2026, 9:00 AM" — the display
/// format everywhere a list's planned date is shown, now that it carries a
/// time-of-day (migration 0006), not just a day.
String formatListDateTime(DateTime dateTime) =>
    DateFormat.yMMMd().add_jm().format(dateTime.toLocal());

/// A shopping trip, per `grocery_lists` (docs/DATA_MODEL.md).
class GroceryList {
  GroceryList({
    required this.id,
    required this.name,
    required this.store,
    required this.status,
    required this.listDate,
    required this.shoppedAt,
    required this.createdAt,
  });

  factory GroceryList.fromRow(Map<String, dynamic> row) => GroceryList(
        id: row['id'] as String,
        name: row['name'] as String,
        store: row['store'] as String?,
        status: row['status'] as String,
        listDate: DateTime.parse(row['list_date'] as String),
        shoppedAt: row['shopped_at'] == null
            ? null
            : DateTime.parse(row['shopped_at'] as String),
        createdAt: DateTime.parse(row['created_at'] as String),
      );

  final String id;
  final String name;
  final String? store;
  final String status; // 'planned' | 'active' | 'done'
  final DateTime listDate;
  final DateTime? shoppedAt;
  final DateTime createdAt;

  bool get isDone => status == 'done';

  /// The one list currently being shopped — set explicitly via "Start
  /// shopping", not inferred from date. Only one list may be active at a
  /// time (enforced by the app, see [GroceryRepository.currentActiveList]).
  bool get isActive => status == 'active';

  /// Created but not yet started — sits in the Upcoming section regardless
  /// of how close `listDate` is; becomes active only when the user starts it.
  bool get isPlanned => status == 'planned';
}
