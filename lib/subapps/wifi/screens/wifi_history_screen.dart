import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/wifi_assessment.dart';
import '../data/wifi_repository.dart';
import '../theme/wifi_theme.dart';
import '../theme/wifi_widgets.dart';

/// Past assessments, newest first.
///
/// Rows show "Unidentified network" rather than a blank name: under Tier A
/// the SSID is always null (no `wifi-info` entitlement), so a missing name is
/// the expected state, not a data error.
class WifiHistoryScreen extends ConsumerWidget {
  const WifiHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(wifiHistoryProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('History')),
      body: history.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (e, _) => WifiEmptyState(
          icon: CupertinoIcons.exclamationmark_circle,
          title: 'Could not load history',
          message: '$e',
        ),
        data: (scans) {
          if (scans.isEmpty) {
            return const WifiEmptyState(
              icon: CupertinoIcons.clock,
              title: 'No checks yet',
              message:
                  'Run a security check and its result will be saved here so you can compare over time.',
            );
          }

          return RefreshIndicator.adaptive(
            onRefresh: () async => ref.invalidate(wifiHistoryProvider),
            child: ListView(
              padding: const EdgeInsets.only(
                top: 12,
                bottom: wifiScrollBottomPadding,
              ),
              children: [
                WifiListSection(
                  children: [
                    for (final scan in scans)
                      _HistoryRow(
                        scan: scan,
                        onTap: () =>
                            context.go('/apps/wifi/history/scans/${scan.id}'),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.scan, required this.onTap});

  final Assessment scan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    final verdict = scan.verdict;
    final color = WifiTheme.verdictColor(verdict, brightness);
    final created = scan.createdAt;

    return WifiListRow(
      leading: Icon(WifiTheme.verdictIcon(verdict), color: color),
      // Without an SSID (Tier A), the router address is the only thing that
      // distinguishes one scan from another — every row would otherwise read
      // "Unidentified network" and be impossible to tell apart. So when there
      // is no network name, the gateway IP becomes the title rather than a
      // detail buried below it.
      title: Text(
        scan.ssid ?? scan.gatewayIp ?? 'Unidentified network',
        style: TextStyle(
          color: CupertinoColors.label.resolveFrom(context),
          fontFeatures: scan.ssid == null
              ? const [FontFeature.tabularFigures()]
              : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            created == null
                ? WifiTheme.verdictLabel(verdict)
                : '${WifiTheme.verdictLabel(verdict)} · ${DateFormat.yMMMd().add_jm().format(created)}',
          ),
          // Shown as a second line only when the title is already the SSID,
          // so the address never appears twice in the same row.
          if (scan.ssid != null && scan.gatewayIp != null)
            Text(
              'Router ${scan.gatewayIp}',
              style: TextStyle(
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ),
        ],
      ),
      trailing: const CupertinoListTileChevron(),
      onTap: onTap,
    );
  }
}
