import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import '../../core/env.dart';
import '../../core/profile/profile_repository.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../core/sync/sync_service.dart';
import '../../subapps/grocery/data/grocery_repository.dart';
import '../../subapps/wifi/data/wifi_repository.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/glass_surface.dart';
import '../../core/updater/app_updater.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _displayName = TextEditingController();
  var _nameLoaded = false;
  var _checkingUpdate = false;
  var _syncing = false;

  Future<void> _backup() async {
    setState(() => _syncing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await ref.read(syncServiceProvider).backup();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  /// Restore replaces everything on this device, so it asks first — the local
  /// store is the source of truth, and this is the one action that discards it.
  Future<void> _restore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore from backup?'),
        content: const Text(
          'This replaces all data on this device with your last backup. '
          'Anything saved here since then is lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _syncing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await ref.read(syncServiceProvider).restore();
      if (!mounted) return;
      // Every provider is autoDispose over the local DB, which this just
      // rewrote wholesale — without invalidating, screens keep rendering the
      // pre-restore data until the app is killed.
      if (result.isOk) {
        invalidateAfterRestore(ref);
        ref.invalidate(profileProvider);
        ref.invalidate(wifiHistoryProvider);
      }
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _checkForUpdates() async {
    final updater = ref.read(shorebirdUpdaterProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (!updater.isAvailable) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Updates only work in release (Sideloadly) builds.'),
        ),
      );
      return;
    }
    setState(() => _checkingUpdate = true);
    try {
      final status = await updater.checkForUpdate();
      if (!mounted) return;
      switch (status) {
        case UpdateStatus.upToDate:
          messenger.showSnackBar(
            const SnackBar(content: Text("You're on the latest version.")),
          );
        case UpdateStatus.restartRequired:
          await showRestartDialog(context);
        case UpdateStatus.outdated:
          final downloaded = await downloadUpdateWithDialog(context, updater);
          if (downloaded && mounted) await showRestartDialog(context);
        case UpdateStatus.unavailable:
          messenger.showSnackBar(
            const SnackBar(content: Text('Updater unavailable in this build.')),
          );
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _saveDisplayName() async {
    final name = _displayName.text.trim();
    await ref.read(profileRepositoryProvider).updateDisplayName(name);
    ref.invalidate(profileProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Display name saved')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final themeMode = ref.watch(themeModeProvider);
    final client = ref.watch(supabaseClientProvider);
    final email = client?.auth.currentUser?.email;
    final syncEnabled = ref.watch(syncEnabledProvider);

    // Seed the text field once from the loaded profile.
    if (!_nameLoaded && profile.hasValue) {
      _displayName.text = (profile.value?['display_name'] as String?) ?? '';
      _nameLoaded = true;
    }

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Sync status, not an identity. The app holds its data locally and
          // works signed-out, so an account is something the user opts into to
          // back that data up — not a precondition for using anything here.
          ListTile(
            leading: Icon(
              syncEnabled ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            ),
            title: Text(syncEnabled ? 'Sync on' : 'Sync off'),
            subtitle: Text(
              syncEnabled
                  ? 'Backing up to $email'
                  : 'Your data is saved on this device only.',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _displayName,
            decoration: InputDecoration(
              labelText: 'Display name',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.check),
                tooltip: 'Save',
                onPressed: _saveDisplayName,
              ),
            ),
            onSubmitted: (_) => _saveDisplayName(),
          ),
          const SizedBox(height: 24),
          Text('Theme', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('System'),
                icon: Icon(Icons.brightness_auto),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) =>
                ref.read(themeModeProvider.notifier).set(selection.first),
          ),
          const SizedBox(height: 24),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final info = snapshot.data;
              final patch = ref.watch(currentPatchProvider).value;
              return ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('App'),
                subtitle: Text(
                  info == null
                      ? '…'
                      : '${info.appName} ${info.version}+${info.buildNumber}'
                          ' (patch ${patch?.number ?? '—'})\n'
                          'Backend: ${Env.supabaseUrl}',
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          // Label-only: icons not in the release build's tree-shaken font
          // can't arrive via OTA patch.
          OutlinedButton(
            onPressed: _checkingUpdate ? null : _checkForUpdates,
            child: _checkingUpdate
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Checking…'),
                    ],
                  )
                : const Text('Check for updates'),
          ),
          // Backup and restore are explicit actions, not background sync:
          // there is no per-row change tracking to merge concurrent edits
          // with, so each direction is a deliberate replace the user chooses.
          if (syncEnabled) ...[
            const SizedBox(height: 24),
            Text(
              'Backup',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('Back up'),
                    onPressed: _syncing ? null : _backup,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore'),
                    onPressed: _syncing ? null : _restore,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),
          // Signing out stops sync; it never removes local data, so the app
          // keeps working exactly as before with everything still present.
          if (syncEnabled)
            OutlinedButton.icon(
              icon: const Icon(Icons.logout),
              label: const Text('Turn off sync'),
              onPressed: () => client?.auth.signOut(),
            )
          else if (client != null)
            OutlinedButton.icon(
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Enable sync'),
              onPressed: () => context.push('/login'),
            ),
        ],
      ),
    );
  }
}
