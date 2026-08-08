import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/e2e_flags.dart';
import '../data/grocery_repository.dart';
import '../data/grocery_settings.dart';
import '../theme/grocery_widgets.dart';

/// A curated list, not the full IANA tz database — this is a single-user
/// personal app, not a scheduling tool. Add more here if needed.
const _timezones = [
  'Asia/Manila',
  'Asia/Singapore',
  'Asia/Tokyo',
  'Asia/Hong_Kong',
  'Asia/Dubai',
  'Australia/Sydney',
  'Europe/London',
  'Europe/Paris',
  'America/New_York',
  'America/Chicago',
  'America/Denver',
  'America/Los_Angeles',
  'UTC',
];

/// Common currencies + PHP first since it's the default (docs pending
/// feature request). Symbol drives display formatting throughout the
/// sub-app; more can be added as needed.
const _currencies = {
  'PHP': '₱ Philippine Peso',
  'USD': '\$ US Dollar',
  'EUR': '€ Euro',
  'GBP': '£ British Pound',
  'JPY': '¥ Japanese Yen',
  'SGD': 'S\$ Singapore Dollar',
  'AUD': 'A\$ Australian Dollar',
};

/// Grocery Tracker settings: timezone, currency, and Camera/Notifications
/// permission status. Reached from the lists-home app bar's settings icon
/// (`ListsHomeScreen`).
class GrocerySettingsScreen extends ConsumerStatefulWidget {
  const GrocerySettingsScreen({super.key});

  @override
  ConsumerState<GrocerySettingsScreen> createState() =>
      _GrocerySettingsScreenState();
}

class _GrocerySettingsScreenState extends ConsumerState<GrocerySettingsScreen>
    with WidgetsBindingObserver {
  PermissionStatus? _cameraStatus;
  PermissionStatus? _notificationStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The only way to change either permission is the iOS Settings app —
    // re-check when the user comes back so the row reflects what they did.
    if (state == AppLifecycleState.resumed) _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    final camera = await Permission.camera.status;
    final notification = await Permission.notification.status;
    if (!mounted) return;
    setState(() {
      _cameraStatus = camera;
      _notificationStatus = notification;
    });
  }

  Future<void> _requestOrOpenSettings(Permission permission) async {
    if (skipPermissionPromptsForE2e) return;
    final status = await permission.status;
    if (status.isPermanentlyDenied || status.isDenied) {
      // iOS never re-prompts after an explicit Allow/Don't Allow — the only
      // way to change it is the Settings app. `request()` still handles the
      // "never asked yet" case, so try it first.
      if (status.isDenied) {
        final requested = await permission.request();
        if (requested != status) {
          await _refreshPermissions();
          return;
        }
      }
      await openAppSettings();
    }
  }

  Future<void> _update(
    GrocerySettings current,
    GrocerySettings Function(GrocerySettings) transform,
  ) async {
    final next = transform(current);
    await ref.read(groceryRepositoryProvider).updateSettings(next);
    ref.invalidate(grocerySettingsProvider);
  }

  Future<void> _pickTimezone(GrocerySettings settings) async {
    final value = await GroceryActionSheetPicker.show<String>(
      context,
      title: 'Timezone',
      items: _timezones,
      labelOf: (tz) => tz,
      current: settings.timezone,
    );
    if (value == null) return;
    await _update(settings, (s) => s.copyWith(timezone: value));
  }

  Future<void> _pickCurrency(GrocerySettings settings) async {
    final value = await GroceryActionSheetPicker.show<String>(
      context,
      title: 'Currency',
      items: _currencies.keys.toList(),
      labelOf: (code) => _currencies[code]!,
      current: settings.currencyCode,
    );
    if (value == null) return;
    await _update(settings, (s) => s.copyWith(currencyCode: value));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(grocerySettingsProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Grocery Tracker Settings')),
      body: settings.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) =>
            Center(child: Text('Failed to load settings: $error')),
        data: (settings) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            GroceryListSection(
              header: const Text('Timezone'),
              children: [
                GroceryListRow(
                  title: Text(settings.timezone),
                  trailing: const Icon(CupertinoIcons.chevron_forward),
                  onTap: () => _pickTimezone(settings),
                ),
              ],
            ),
            GroceryListSection(
              header: const Text('Currency'),
              children: [
                GroceryListRow(
                  title: Text(_currencies[settings.currencyCode]!),
                  trailing: const Icon(CupertinoIcons.chevron_forward),
                  onTap: () => _pickCurrency(settings),
                ),
              ],
            ),
            GroceryListSection(
              header: const Text('Permissions'),
              children: [
                _PermissionRow(
                  icon: CupertinoIcons.camera,
                  label: 'Camera',
                  hint: 'Used to scan barcodes and take item photos.',
                  status: _cameraStatus,
                  onTap: () => _requestOrOpenSettings(Permission.camera),
                ),
                _PermissionRow(
                  icon: CupertinoIcons.bell,
                  label: 'Notifications',
                  hint: 'Used for shopping list reminders.',
                  status: _notificationStatus,
                  onTap: () => _requestOrOpenSettings(Permission.notification),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.status,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String hint;
  final PermissionStatus? status;
  final VoidCallback onTap;

  String get _statusLabel => switch (status) {
        null => 'Checking…',
        PermissionStatus.granted => 'Allowed',
        PermissionStatus.limited => 'Limited',
        PermissionStatus.provisional => 'Allowed',
        PermissionStatus.permanentlyDenied => 'Denied — open Settings',
        PermissionStatus.restricted => 'Restricted',
        PermissionStatus.denied => 'Not allowed',
      };

  bool get _isGranted =>
      status == PermissionStatus.granted ||
      status == PermissionStatus.limited ||
      status == PermissionStatus.provisional;

  @override
  Widget build(BuildContext context) {
    return GroceryListRow(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(hint),
      trailing: _isGranted
          ? const Icon(CupertinoIcons.check_mark_circled_solid,
              color: CupertinoColors.activeGreen)
          : Text(_statusLabel, style: const TextStyle(fontSize: 13)),
      onTap: _isGranted ? null : onTap,
    );
  }
}
