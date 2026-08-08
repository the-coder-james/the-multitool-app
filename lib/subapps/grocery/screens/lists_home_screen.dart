import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/currency.dart';
import '../data/grocery_list.dart';
import '../data/grocery_list_reminder.dart';
import '../data/grocery_repository.dart';
import '../theme/grocery_widgets.dart';
import 'reminder_dialog.dart';

/// Active + upcoming + history lists; create list (name, store, date). See
/// docs/sub-apps/GROCERY_TRACKER.md's Screens table.
class ListsHomeScreen extends ConsumerWidget {
  const ListsHomeScreen({super.key});

  Future<void> _newList(
    BuildContext context,
    WidgetRef ref,
    List<GroceryList> existingLists,
  ) async {
    // Creating a list never auto-activates it (status defaults to
    // 'planned'), so unlike starting a trip, there's no "already shopping"
    // block here — many lists may sit as planned concurrently.
    if (existingLists.isEmpty) {
      await _createList(context, ref);
      return;
    }

    final choice = await showCupertinoModalPopup<_NewListChoice>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('New list'),
        message: const Text('Start from scratch, or reuse a previous list?'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.pop(context, _NewListChoice.fresh),
            child: const Text('Create new'),
          ),
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.pop(context, _NewListChoice.reuse),
            child: const Text('Use previous'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );

    if (!context.mounted) return;
    if (choice == _NewListChoice.fresh) {
      await _createList(context, ref);
    } else if (choice == _NewListChoice.reuse) {
      await _reuseList(context, ref, existingLists);
    }
  }

  Future<void> _createList(BuildContext context, WidgetRef ref) async {
    final result = await showCupertinoDialog<(String, String, DateTime)>(
      context: context,
      builder: (context) => const _NewListDialog(),
    );
    if (result == null || result.$1.isEmpty) return;

    // createList sets its reminder automatically (see GroceryRepository).
    await ref.read(groceryRepositoryProvider).createList(
          name: result.$1,
          store: result.$2.isEmpty ? null : result.$2,
          listDate: result.$3,
        );
    ref.invalidate(groceryListsProvider);
  }

  Future<void> _reuseList(
    BuildContext context,
    WidgetRef ref,
    List<GroceryList> existingLists,
  ) async {
    final source = await showCupertinoDialog<GroceryList>(
      context: context,
      builder: (context) => _PickListDialog(lists: existingLists),
    );
    if (source == null) return;

    // Duplicating is two writes (the list, then its items) and only the
    // second is atomic, so a failure here is user-visible: an empty list
    // appears with no explanation. Surfacing it beats the previous silence,
    // where the exception escaped an un-awaited gap and the framework ate it.
    try {
      await ref.read(groceryRepositoryProvider).duplicateList(source.id);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not copy that list. Try again.')),
      );
      return;
    }
    ref.invalidate(groceryListsProvider);
  }

  Future<void> _startShopping(
    BuildContext context,
    WidgetRef ref,
    GroceryList list,
    List<GroceryList> existingLists,
  ) async {
    final active = GroceryRepository.currentActiveList(existingLists);
    if (active != null) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Already shopping'),
          content: Text(
            'You already have an active shopping list: "${active.name}". '
            'Finish it before starting another.',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              isDefaultAction: true,
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    await ref.read(groceryRepositoryProvider).startShopping(list.id);
    ref.invalidate(groceryListsProvider);
  }

  Future<void> _deleteList(
    BuildContext context,
    WidgetRef ref,
    GroceryList list,
  ) async {
    await ref.read(groceryRepositoryProvider).deleteList(list.id);
    ref.invalidate(groceryListsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(groceryListsProvider);

    return Scaffold(
      // No explicit `leading`: this is the shell's branch root, so GlassAppBar
      // supplies the shared nav-menu hamburger (Home + every sub-app). It used
      // to hand-roll a BackButton here, which only this sub-app had.
      appBar: const GlassAppBar(title: Text('Grocery Tracker')),
      floatingActionButton: FloatingActionButton(
        // Explicit tag: the grocery tabs are a StatefulShellRoute.indexedStack,
        // so every branch's screen stays alive in the tree at once. Two FABs
        // with the default tag then collide when a Hero transition walks the
        // subtree ("multiple heroes share the same tag").
        heroTag: 'grocery-lists-fab',
        onPressed: () => _newList(context, ref, lists.value ?? []),
        child: const Icon(CupertinoIcons.add),
      ),
      body: lists.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) => Center(child: Text('Failed to load lists: $error')),
        data: (lists) {
          final current = GroceryRepository.currentActiveList(lists);
          final planned = lists.where((l) => l.isPlanned).toList();
          final history = lists.where((l) => l.isDone).toList();

          return Column(
            children: [
              // Fixed at the top (not scrolling with the list), same
              // treatment as the list-detail running total.
              if (current != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: _ActiveListBanner(list: current),
                ),
              Expanded(
                child: lists.isEmpty
                    ? const Center(
                        child: Text('No lists yet — tap + to start one.'),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        children: [
                          if (planned.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Upcoming',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            GroceryListSection(
                              margin: EdgeInsets.zero,
                              children: [
                                for (final list in planned)
                                  _PlannedListTile(
                                    list: list,
                                    onStartShopping: () =>
                                        _startShopping(context, ref, list, lists),
                                    onDelete: () => _deleteList(context, ref, list),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 24),
                          ],
                          if (history.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'History',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            GroceryListSection(
                              margin: EdgeInsets.zero,
                              children: [
                                for (final list in history)
                                  _ListTile(
                                    list: list,
                                    onDelete: () => _deleteList(context, ref, list),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

enum _NewListChoice { fresh, reuse }

/// Confirms before deleting a whole list — it cascades to the list's items
/// and price history (FK `on delete cascade`), so it's not undoable. Shared
/// by both [_PlannedListTile] and [_ListTile]'s `Dismissible.confirmDismiss`.
Future<bool> _confirmDeleteList(BuildContext context, GroceryList list) async {
  final confirmed = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Delete list?'),
      content: Text(
        '"${list.name}" and all its items will be permanently deleted.',
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, true),
          isDestructiveAction: true,
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class _ActiveListBanner extends ConsumerWidget {
  const _ActiveListBanner({required this.list});

  final GroceryList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(groceryListItemsProvider(list.id));
    final currencyCode = ref.watch(groceryCurrencyProvider);
    final total = items.value?.fold<double>(0, (sum, i) => sum + i.subtotal);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: CupertinoButton(
        onPressed: () => context.push('/apps/grocery/lists/${list.id}'),
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.zero,
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                CupertinoIcons.cart_fill,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Shopping now: ${list.name}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                    ),
                    Text(
                      formatListDateTime(list.listDate),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                    ),
                  ],
                ),
              ),
              if (total != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    formatCurrency(total, currencyCode),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              Icon(
                CupertinoIcons.chevron_right,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewListDialog extends StatefulWidget {
  const _NewListDialog();

  @override
  State<_NewListDialog> createState() => _NewListDialogState();
}

class _NewListDialogState extends State<_NewListDialog> {
  final _nameController = TextEditingController();
  final _storeController = TextEditingController();
  var _date = DateTime.now();

  @override
  void dispose() {
    _nameController.dispose();
    _storeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await GroceryDatePickerSheet.show(
      context,
      mode: GroceryDatePickerMode.date,
      initial: _date,
      minimumDate: DateTime.now().subtract(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await GroceryDatePickerSheet.show(
      context,
      mode: GroceryDatePickerMode.time,
      initial: _date,
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        _date.year,
        _date.month,
        _date.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  void _submit() => Navigator.pop(
        context,
        (_nameController.text.trim(), _storeController.text.trim(), _date),
      );

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('New list'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          GroceryTextField(
            label: 'Name',
            controller: _nameController,
            autofocus: true,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          GroceryTextField(
            label: 'Store (optional)',
            controller: _storeController,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 4),
          GroceryDialogRow(
            label: 'Date',
            value: DateFormat.yMMMd().format(_date),
            onTap: _pickDate,
          ),
          GroceryDialogRow(
            label: 'Time',
            value: TimeOfDay.fromDateTime(_date).format(context),
            onTap: _pickTime,
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          onPressed: _submit,
          isDefaultAction: true,
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _PickListDialog extends StatelessWidget {
  const _PickListDialog({required this.lists});

  final List<GroceryList> lists;

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Use a previous list'),
      content: SizedBox(
        width: double.maxFinite,
        height: 300,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final list in lists)
              GroceryListRow(
                title: Text(list.name),
                subtitle: Text(formatListDateTime(list.listDate)),
                onTap: () => Navigator.pop(context, list),
              ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _ListTile extends StatelessWidget {
  const _ListTile({required this.list, required this.onDelete});

  final GroceryList list;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(list.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDeleteList(context, list),
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: CupertinoColors.destructiveRed,
        child: const Icon(CupertinoIcons.delete, color: CupertinoColors.white),
      ),
      child: GroceryListRow(
        title: Text(list.name),
        subtitle: Text(
          '${list.store ?? 'No store set'} · '
          '${formatListDateTime(list.listDate)}',
        ),
        trailing: list.isDone
            ? const Icon(CupertinoIcons.check_mark_circled)
            : null,
        onTap: () => context.push('/apps/grocery/lists/${list.id}'),
      ),
    );
  }
}

/// A planned (not-yet-started) list — offers "Start shopping" and a
/// reminder toggle alongside the usual tap-to-open-detail behavior. A list
/// gets a reminder automatically at creation time (its own planned
/// date/time, no repeat); the switch here reflects and controls whether
/// that reminder still exists, without reopening a picker on every tap.
class _PlannedListTile extends ConsumerWidget {
  const _PlannedListTile({
    required this.list,
    required this.onStartShopping,
    required this.onDelete,
  });

  final GroceryList list;
  final VoidCallback onStartShopping;
  final VoidCallback onDelete;

  Future<void> _toggleReminder(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
    List<GroceryListReminder> existing,
  ) async {
    final repo = ref.read(groceryRepositoryProvider);
    if (!enabled) {
      for (final reminder in existing) {
        await repo.removeReminder(reminder);
      }
      ref.invalidate(groceryListRemindersProvider(list.id));
      return;
    }

    final timezone = ref.read(groceryTimezoneProvider);
    final reminder = await repo.addReminder(
      listId: list.id,
      listName: list.name,
      triggerAt: list.listDate,
      timezoneName: timezone,
      repeat: null,
    );
    if (!context.mounted) return;
    if (reminder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_reminderFailureMessage(list.listDate))),
      );
      return;
    }
    ref.invalidate(groceryListRemindersProvider(list.id));
  }

  Future<void> _customize(
    BuildContext context,
    WidgetRef ref,
    List<GroceryListReminder> existing,
  ) async {
    final result = await showCupertinoDialog<(DateTime, ReminderRepeat?)>(
      context: context,
      builder: (context) => ReminderDialog(initialDateTime: list.listDate),
    );
    if (result == null) return;

    final repo = ref.read(groceryRepositoryProvider);
    for (final reminder in existing) {
      await repo.removeReminder(reminder);
    }
    final timezone = ref.read(groceryTimezoneProvider);
    final reminder = await repo.addReminder(
      listId: list.id,
      listName: list.name,
      triggerAt: result.$1,
      timezoneName: timezone,
      repeat: result.$2,
    );
    if (!context.mounted) return;
    if (reminder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_reminderFailureMessage(result.$1))),
      );
    }
    ref.invalidate(groceryListRemindersProvider(list.id));
  }

  String _reminderFailureMessage(DateTime triggerAt) =>
      triggerAt.isAfter(DateTime.now())
          ? 'Notification permission denied.'
          : 'That time has already passed — pick a future time.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders =
        ref.watch(groceryListRemindersProvider(list.id)).value ?? const [];
    final hasReminder = reminders.isNotEmpty;

    return Dismissible(
      key: ValueKey(list.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDeleteList(context, list),
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: CupertinoColors.destructiveRed,
        child: const Icon(CupertinoIcons.delete, color: CupertinoColors.white),
      ),
      child: GroceryListRow(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 14, 14),
        title: Text(list.name),
        subtitle: Text(
          '${list.store ?? 'No store set'} · '
          '${formatListDateTime(list.listDate)}',
        ),
        onTap: () => context.push('/apps/grocery/lists/${list.id}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasReminder) ...[
              GroceryIconButton(
                icon: CupertinoIcons.pencil,
                onPressed: () => _customize(context, ref, reminders),
              ),
              const SizedBox(width: 4),
            ],
            CupertinoSwitch(
              value: hasReminder,
              onChanged: (value) =>
                  _toggleReminder(context, ref, value, reminders),
            ),
            const SizedBox(width: 12),
            GroceryButton.tonal(
              onPressed: onStartShopping,
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
  }
}
