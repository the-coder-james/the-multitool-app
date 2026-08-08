import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import '../data/grocery_list_reminder.dart';
import '../theme/grocery_widgets.dart';

/// Distinguishes "picked Never (null repeat)" from "dismissed the sheet
/// without choosing" — both would otherwise collapse to a null pop result.
class _RepeatChoice {
  const _RepeatChoice(this.value);
  final ReminderRepeat? value;
}

/// iOS-Reminders-style custom reminder: pick a date+time and an optional
/// repeat rule. Returns null on cancel.
class ReminderDialog extends StatefulWidget {
  const ReminderDialog({super.key, required this.initialDateTime});

  /// Prefills the picker — typically the list's planned date at 9 AM.
  final DateTime initialDateTime;

  @override
  State<ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<ReminderDialog> {
  late var _dateTime = widget.initialDateTime;
  ReminderRepeat? _repeat;

  Future<void> _pickDate() async {
    final picked = await GroceryDatePickerSheet.show(
      context,
      mode: GroceryDatePickerMode.date,
      initial: _dateTime,
      minimumDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _dateTime.hour,
        _dateTime.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await GroceryDatePickerSheet.show(
      context,
      mode: GroceryDatePickerMode.time,
      initial: _dateTime,
    );
    if (picked == null) return;
    setState(() {
      _dateTime = DateTime(
        _dateTime.year,
        _dateTime.month,
        _dateTime.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickRepeat() async {
    final options = <ReminderRepeat?>[null, ...ReminderRepeat.values];
    final picked = await showCupertinoModalPopup<_RepeatChoice>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Repeat'),
        actions: [
          for (final option in options)
            CupertinoActionSheetAction(
              onPressed: () =>
                  Navigator.pop(context, _RepeatChoice(option)),
              isDefaultAction: option == _repeat,
              child: Text(option?.label ?? 'Never'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (picked == null) return;
    setState(() => _repeat = picked.value);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Remind me'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          GroceryDialogRow(
            label: 'Date',
            value:
                '${_dateTime.year}-${_dateTime.month.toString().padLeft(2, '0')}-'
                '${_dateTime.day.toString().padLeft(2, '0')}',
            onTap: _pickDate,
          ),
          GroceryDialogRow(
            label: 'Time',
            value: TimeOfDay.fromDateTime(_dateTime).format(context),
            onTap: _pickTime,
          ),
          GroceryDialogRow(
            label: 'Repeat',
            value: _repeat?.label ?? 'Never',
            onTap: _pickRepeat,
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, (_dateTime, _repeat)),
          isDefaultAction: true,
          child: const Text('Set reminder'),
        ),
      ],
    );
  }
}
