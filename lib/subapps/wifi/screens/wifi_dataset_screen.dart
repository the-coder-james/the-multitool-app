import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/vulnerability_dataset.dart';
import '../data/wifi_assessment.dart';
import '../data/wifi_repository.dart';
import '../theme/wifi_widgets.dart';

/// Everything currently in the vulnerability dataset, grouped by the three
/// dimensions it matches on — docs/sub-apps/WIFI_SECURITY_CHECKER.md §6.
///
/// Reached by tapping the Entries row in Settings. The point is
/// accountability: the checker's verdicts come from this list, so "13 entries"
/// should be inspectable rather than a number the user has to take on trust.
/// Each rule shows what triggers it, how severe it is, and the advice it would
/// give — the same text a finding would carry.
///
/// Vendor rules carry a caveat the other two don't: they are Tier B only (they
/// need a BSSID, which needs an entitlement this build lacks) *and*
/// approximate even then, so the screen says so rather than letting them look
/// like active checks.
class WifiDatasetScreen extends ConsumerWidget {
  const WifiDatasetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataset = ref.watch(wifiDatasetProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Vulnerability Data')),
      body: dataset.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (e, _) => WifiEmptyState(
          icon: CupertinoIcons.exclamationmark_circle,
          title: 'Could not load the dataset',
          message: '$e',
        ),
        data: (data) => _DatasetBody(dataset: data),
      ),
    );
  }
}

class _DatasetBody extends StatelessWidget {
  const _DatasetBody({required this.dataset});

  final VulnerabilityDataset dataset;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(
        top: 12,
        bottom: wifiScrollBottomPadding,
      ),
      children: [
        WifiListSection(
          header: const Text('SOURCE'),
          children: [
            WifiListRow(
              title: const Text('Version'),
              trailing: Text(dataset.version),
            ),
            WifiListRow(
              title: const Text('Total entries'),
              trailing: Text('${dataset.entryCount}'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (dataset.protocols.isNotEmpty) ...[
          WifiListSection(
            header: Text('NETWORK ENCRYPTION (${dataset.protocols.length})'),
            footer: const Text(
              'Matched against the network\'s security type. Needs an Apple entitlement this build does not have, so these do not currently run.',
            ),
            children: [
              for (final rule in dataset.protocols)
                _RuleTile(
                  id: rule.id,
                  title: rule.title,
                  detail: rule.detail,
                  advice: rule.advice,
                  severity: rule.severity,
                  trigger: 'security type: ${rule.securityType.name}',
                  active: false,
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        if (dataset.services.isNotEmpty) ...[
          WifiListSection(
            header: Text('ROUTER SERVICES (${dataset.services.length})'),
            footer: const Text(
              'Matched against ports found open on your router. These run on every check.',
            ),
            children: [
              for (final rule in dataset.services)
                _RuleTile(
                  id: rule.id,
                  title: rule.title,
                  detail: rule.detail,
                  advice: rule.advice,
                  severity: rule.severity,
                  trigger: 'port ${rule.port}',
                  active: true,
                ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        if (dataset.vendors.isNotEmpty)
          WifiListSection(
            header: Text('ACCESS POINT VENDORS (${dataset.vendors.length})'),
            footer: const Text(
              'Matched by the access point\'s hardware prefix, which this build cannot read. Advisory by product family even when available — never a verdict on your specific router.',
            ),
            children: [
              for (final vendor in dataset.vendors)
                _VendorTile(vendor: vendor),
            ],
          ),
      ],
    );
  }
}

/// One rule: what triggers it, how bad it is, and what it would advise.
class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.id,
    required this.title,
    required this.detail,
    required this.advice,
    required this.severity,
    required this.trigger,
    required this.active,
  });

  final String id;
  final String title;
  final String detail;
  final String advice;
  final Severity severity;
  final String trigger;

  /// False when the rule cannot fire in this build (entitlement-gated), which
  /// the tile dims rather than hides — a rule you cannot run is still worth
  /// knowing the app carries.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: active
                        ? CupertinoColors.label.resolveFrom(context)
                        : CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              WifiSeverityBadge(severity: severity, brightness: brightness),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 8),
          _AdviceLine(advice: advice),
          const SizedBox(height: 8),
          Text(
            '$id · $trigger',
            style: TextStyle(
              fontSize: 11,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _VendorTile extends StatelessWidget {
  const _VendorTile({required this.vendor});

  final VendorRule vendor;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vendor.vendor,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Hardware prefix ${vendor.oui}',
            style: TextStyle(
              fontSize: 11,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
          ),
          for (final issue in vendor.issues) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    issue.title,
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          CupertinoColors.secondaryLabel.resolveFrom(context),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                WifiSeverityBadge(
                  severity: issue.severity,
                  brightness: brightness,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              issue.detail,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 8),
            _AdviceLine(advice: issue.advice),
          ],
        ],
      ),
    );
  }
}

class _AdviceLine extends StatelessWidget {
  const _AdviceLine({required this.advice});

  final String advice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: CupertinoColors.tertiarySystemGroupedBackground
            .resolveFrom(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            CupertinoIcons.lightbulb,
            size: 14,
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              advice,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
