import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/dataset_updater.dart';
import '../data/wifi_repository.dart';
import '../theme/wifi_widgets.dart';

/// Wi-Fi Checker settings: dataset version, scan-history management, and the
/// plain-language statement of what this build can and cannot see.
class WifiSettingsScreen extends ConsumerStatefulWidget {
  const WifiSettingsScreen({super.key});

  @override
  ConsumerState<WifiSettingsScreen> createState() => _WifiSettingsScreenState();
}

class _WifiSettingsScreenState extends ConsumerState<WifiSettingsScreen> {
  bool _clearing = false;
  bool _checkingUpdate = false;

  /// Result of the most recent update check, shown inline under the button.
  /// Inline rather than a dialog: the outcome is one short sentence, and a
  /// modal for "you're up to date" is more ceremony than the news deserves.
  DatasetUpdateResult? _updateResult;

  Future<void> _checkForUpdate() async {
    setState(() {
      _checkingUpdate = true;
      _updateResult = null;
    });
    try {
      final result =
          await ref.read(wifiDatasetUpdaterProvider).checkForUpdate();
      if (!mounted) return;

      // Only invalidate on a real change — a no-op refetch would drop the
      // parsed dataset every time the user taps the button.
      if (result.status == DatasetUpdateStatus.updated) {
        ref.invalidate(wifiDatasetProvider);
      }
      setState(() => _updateResult = result);
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  String _updateMessage(DatasetUpdateResult result) => switch (result.status) {
        DatasetUpdateStatus.updated =>
          'Updated to ${result.version}${result.entryCount == null ? '' : ' (${result.entryCount} entries)'}.',
        DatasetUpdateStatus.upToDate => 'You have the latest dataset.',
        DatasetUpdateStatus.failed =>
          result.message ?? 'Could not check for updates.',
      };

  Future<void> _clearHistory() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Clear scan history?'),
        content: const Text(
          'This permanently deletes every saved check and its findings. This cannot be undone.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _clearing = true);
    try {
      await ref.read(wifiRepositoryProvider).clearHistory();
      ref.invalidate(wifiHistoryProvider);
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dataset = ref.watch(wifiDatasetProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.only(
          top: 12,
          bottom: wifiScrollBottomPadding,
        ),
        children: [
          WifiListSection(
            header: const Text('VULNERABILITY DATA'),
            footer: const Text(
              'Checks run entirely on-device, so they work even when the network is unusable. Updates are downloaded when you ask for them — a copy always ships with the app, so checks keep working if an update never arrives.',
            ),
            children: [
              WifiListRow(
                title: const Text('Dataset version'),
                trailing: Text(
                  dataset.when(
                    loading: () => 'Loading…',
                    error: (_, _) => 'Unavailable',
                    data: (d) => d.version,
                  ),
                ),
              ),
              WifiListRow(
                title: const Text('Entries'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dataset.when(
                        loading: () => '—',
                        error: (_, _) => '—',
                        data: (d) => '${d.entryCount}',
                      ),
                      style: TextStyle(
                        color:
                            CupertinoColors.secondaryLabel.resolveFrom(context),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const CupertinoListTileChevron(),
                  ],
                ),
                // Only tappable once the dataset has actually loaded — pushing
                // into a list that is still resolving would just show a
                // spinner the user cannot act on.
                onTap: dataset.hasValue
                    ? () => context.go('/apps/wifi/settings/dataset')
                    : null,
              ),
              Column(
                children: [
                  WifiListRow(
                    title: Text(
                      'Check for updates',
                      style: TextStyle(
                        color: _checkingUpdate
                            ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                            : CupertinoTheme.of(context).primaryColor,
                      ),
                    ),
                    trailing: _checkingUpdate
                        ? const CupertinoActivityIndicator()
                        : const Icon(CupertinoIcons.arrow_down_circle, size: 20),
                    onTap: _checkingUpdate ? null : _checkForUpdate,
                  ),
                  if (_updateResult case final result?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            result.status == DatasetUpdateStatus.failed
                                ? CupertinoIcons.exclamationmark_circle
                                : CupertinoIcons.checkmark_circle,
                            size: 15,
                            color: result.status == DatasetUpdateStatus.failed
                                ? CupertinoColors.systemOrange
                                    .resolveFrom(context)
                                : CupertinoColors.systemGreen
                                    .resolveFrom(context),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _updateMessage(result),
                              style: TextStyle(
                                fontSize: 13,
                                color: CupertinoColors.secondaryLabel
                                    .resolveFrom(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          WifiListSection(
            header: const Text('PRIVACY'),
            footer: const Text(
              'Scan results are stored in your own account and are never shared. Network names and addresses can reveal where you have been, so clearing history removes that trail.',
            ),
            children: [
              WifiListRow(
                title: Text(
                  'Clear scan history',
                  style: TextStyle(
                    color: _clearing
                        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                        : CupertinoColors.destructiveRed.resolveFrom(context),
                  ),
                ),
                trailing: _clearing
                    ? const CupertinoActivityIndicator()
                    : const Icon(CupertinoIcons.trash, size: 20),
                onTap: _clearing ? null : _clearHistory,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _CapabilitySection(),
        ],
      ),
    );
  }
}

/// States plainly what this build can see, and why it cannot see more.
///
/// Spec §9 requires these limits in the UI: a security tool that lets the
/// user assume it checked more than it did is worse than no tool.
class _CapabilitySection extends StatelessWidget {
  const _CapabilitySection();

  @override
  Widget build(BuildContext context) {
    return WifiListSection(
      header: const Text('WHAT THIS BUILD CAN SEE'),
      footer: const Text(
        'Reading the network name and its encryption type requires an Apple entitlement that is only available with a paid developer account. Everything else works without it.',
      ),
      children: const [
        WifiListRow(
          leading: Icon(CupertinoIcons.checkmark_circle, size: 20),
          title: Text('Router address and your own IP'),
          subtitle: Text('Used to check what the router exposes.'),
        ),
        WifiListRow(
          leading: Icon(CupertinoIcons.checkmark_circle, size: 20),
          title: Text('How the network handles your traffic'),
          subtitle: Text('DNS, HTTPS validation, and interception checks.'),
        ),
        WifiListRow(
          leading: Icon(CupertinoIcons.xmark_circle, size: 20),
          title: Text('Network name and encryption type'),
          subtitle: Text('Needs an entitlement this build does not have.'),
        ),
        WifiListRow(
          leading: Icon(CupertinoIcons.xmark_circle, size: 20),
          title: Text('Nearby networks you are not connected to'),
          subtitle: Text('iOS provides no way for any app to list these.'),
        ),
      ],
    );
  }
}
