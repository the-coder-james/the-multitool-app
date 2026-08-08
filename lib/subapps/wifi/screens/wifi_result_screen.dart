import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/wifi_assessment.dart';
import '../data/wifi_repository.dart';
import '../theme/wifi_theme.dart';
import '../theme/wifi_widgets.dart';

/// A single assessment's verdict and findings.
///
/// Findings are grouped failures-first: someone opening this screen wants the
/// problems, not a chronological probe log. Passing and inconclusive checks
/// still appear below, because hiding them would make it impossible to tell a
/// clean run from a run where half the probes never completed.
class WifiResultScreen extends ConsumerWidget {
  const WifiResultScreen({super.key, required this.scanId});

  final String scanId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(wifiScanProvider(scanId));

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Result')),
      body: scan.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (e, _) => WifiEmptyState(
          icon: CupertinoIcons.exclamationmark_circle,
          title: 'Could not load this result',
          message: '$e',
        ),
        data: (assessment) => _ResultBody(assessment: assessment),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  const _ResultBody({required this.assessment});

  final Assessment assessment;

  @override
  Widget build(BuildContext context) {
    final failures =
        assessment.findings
            .where((f) => f.status == FindingStatus.fail)
            .toList()
          ..sort((a, b) => b.severity.index.compareTo(a.severity.index));
    final passes = assessment.findings
        .where((f) => f.status == FindingStatus.pass)
        .toList();
    final unknowns = assessment.findings
        .where((f) => f.status == FindingStatus.unknown)
        .toList();

    return ListView(
      // Clears the floating nav bar — without it the technical-details
      // accordion expands into space hidden behind the bar and cannot be
      // scrolled into view. See `wifiScrollBottomPadding`.
      padding: const EdgeInsets.only(
        top: 16,
        bottom: wifiScrollBottomPadding,
      ),
      children: [
        _VerdictHeader(assessment: assessment),
        const SizedBox(height: 24),
        if (failures.isNotEmpty) ...[
          WifiListSection(
            header: Text('ISSUES FOUND (${failures.length})'),
            children: [for (final f in failures) _FindingTile(finding: f)],
          ),
          const SizedBox(height: 24),
        ],
        if (unknowns.isNotEmpty) ...[
          WifiListSection(
            header: const Text('COULD NOT BE CHECKED'),
            footer: const Text(
              'These checks did not complete. That is not evidence of a problem, but it is not a clean result either.',
            ),
            children: [for (final f in unknowns) _FindingTile(finding: f)],
          ),
          const SizedBox(height: 24),
        ],
        if (passes.isNotEmpty)
          WifiListSection(
            header: const Text('PASSED'),
            children: [for (final f in passes) _FindingTile(finding: f)],
          ),
        const SizedBox(height: 24),
        _TechnicalDetails(assessment: assessment),
      ],
    );
  }
}

class _VerdictHeader extends StatelessWidget {
  const _VerdictHeader({required this.assessment});

  final Assessment assessment;

  @override
  Widget build(BuildContext context) {
    final brightness =
        CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    final verdict = assessment.verdict;
    final color = WifiTheme.verdictColor(verdict, brightness);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassSurface(
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
        child: Column(
          children: [
            Icon(WifiTheme.verdictIcon(verdict), size: 56, color: color),
            const SizedBox(height: 12),
            Text(
              WifiTheme.verdictLabel(verdict),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              assessment.isInconclusive
                  ? 'None of the checks could complete, so this network could not be assessed.'
                  : WifiTheme.verdictSummary(verdict),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
            // Severity tally, so "how bad and how much" is readable without
            // scrolling the findings. Only counts probes that actually failed
            // — passes and inconclusive checks are not problems to tally.
            if (_severityCounts(assessment) case final counts
                when counts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in counts.entries)
                    _SeverityCount(
                      severity: entry.key,
                      count: entry.value,
                      brightness: brightness,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Failed findings tallied by severity, worst first.
///
/// Only `fail` counts. A passing check carries a severity for display, and an
/// inconclusive one proves nothing — tallying either would inflate the summary
/// into claiming problems that were not found.
Map<Severity, int> _severityCounts(Assessment assessment) {
  final counts = <Severity, int>{};
  for (final finding in assessment.findings) {
    if (finding.status != FindingStatus.fail) continue;
    counts[finding.severity] = (counts[finding.severity] ?? 0) + 1;
  }
  return Map.fromEntries(
    counts.entries.toList()
      ..sort((a, b) => b.key.index.compareTo(a.key.index)),
  );
}

/// "2 HIGH" — a severity chip with how many findings sit at that level.
class _SeverityCount extends StatelessWidget {
  const _SeverityCount({
    required this.severity,
    required this.count,
    required this.brightness,
  });

  final Severity severity;
  final int count;
  final Brightness brightness;

  @override
  Widget build(BuildContext context) {
    final color = WifiTheme.severityColor(severity, brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count ${severity.name.toUpperCase()}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: color,
        ),
      ),
    );
  }
}

class _FindingTile extends StatelessWidget {
  const _FindingTile({required this.finding});

  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final brightness =
        CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    final color = finding.status == FindingStatus.unknown
        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
        : WifiTheme.severityColor(finding.severity, brightness);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                WifiTheme.statusIcon(finding.status),
                size: 20,
                color: color,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      finding.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        // Muted for probes that never concluded: the severity
                        // is real but nothing was actually found, and a red
                        // "CRITICAL" chip on an inconclusive check would
                        // assert a problem that was never detected.
                        WifiSeverityBadge(
                          severity: finding.severity,
                          brightness: brightness,
                          muted: finding.status != FindingStatus.fail,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            WifiTheme.probeLabel(finding.probe),
                            style: TextStyle(
                              fontSize: 12,
                              color: CupertinoColors.tertiaryLabel.resolveFrom(
                                context,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (finding.detail != null) ...[
            const SizedBox(height: 10),
            Text(
              finding.detail!,
              style: TextStyle(
                fontSize: 14,
                height: 1.35,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
          if (finding.advice != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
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
                    size: 16,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      finding.advice!,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Collapsible technical breakdown of a scan.
///
/// Collapsed by default, and that default is the point: the verdict and the
/// advice above it are what a non-expert needs, and burying them under raw
/// severity/status/identifier rows would work against the plain-language
/// framing the rest of the screen is built on. Someone who *does* want the
/// underlying data — which probe produced a finding, which dataset entry it
/// matched, what the gateway address was — should not have to guess whether
/// the app recorded it.
class _TechnicalDetails extends StatefulWidget {
  const _TechnicalDetails({required this.assessment});

  final Assessment assessment;

  @override
  State<_TechnicalDetails> createState() => _TechnicalDetailsState();
}

class _TechnicalDetailsState extends State<_TechnicalDetails>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  final _contentKey = GlobalKey();

  /// Expanding the last section on a scrolling page grows it *below* the
  /// fold, so the tap appears to do nothing until the user scrolls. Bring the
  /// revealed content into view once it has been laid out.
  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (!_expanded) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _contentKey.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        // Slightly slower than the 220ms expand so the scroll follows the
        // growth rather than racing it to a position that is still changing.
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.5,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final assessment = widget.assessment;
    final created = assessment.createdAt;

    return WifiListSection(
      header: const Text('TECHNICAL DETAILS'),
      children: [
        Column(
          children: [
            // The whole header row is the hit target, not just the chevron —
            // a 20px icon is an unreasonably small thing to ask someone to
            // hit, and the row already reads as tappable.
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              minimumSize: Size.zero,
              onPressed: _toggle,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _expanded ? 'Hide details' : 'Show details',
                      style: TextStyle(
                        fontSize: 16,
                        color: CupertinoColors.label.resolveFrom(context),
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 18,
                      color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                    ),
                  ),
                ],
              ),
            ),
            // `AnimatedSize` over a conditional child, not `AnimatedCrossFade`:
            // the latter keeps *both* children mounted, so the collapsed
            // details stayed in the widget tree — invisible, but still
            // reachable by screen readers and by `find.text` (which is how
            // this was caught). Building the content only while expanded keeps
            // "collapsed" meaning genuinely absent.
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: !_expanded
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      key: _contentKey,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _DetailDivider(),
                          _DetailRow(
                            label: 'Checked',
                            value: created == null
                                ? 'Just now'
                                : DateFormat.yMMMd().add_jm().format(created),
                          ),
                          _DetailRow(
                            label: 'Verdict',
                            value: assessment.verdict.name,
                            mono: true,
                          ),
                          _DetailRow(
                            label: 'Network name',
                            value: assessment.ssid,
                            // Explains the null rather than leaving a bare dash the
                            // user would read as a failure.
                            missingNote: 'requires Apple entitlement',
                          ),
                          _DetailRow(
                            label: 'BSSID',
                            value: assessment.bssid,
                            missingNote: 'requires Apple entitlement',
                            mono: true,
                          ),
                          _DetailRow(
                            label: 'Security type',
                            value: assessment.securityType?.label,
                            missingNote: 'requires Apple entitlement',
                          ),
                          _DetailRow(
                            label: 'Router address',
                            value: assessment.gatewayIp,
                            mono: true,
                          ),
                          _DetailRow(
                            label: 'Access point vendor',
                            value: assessment.vendor,
                            missingNote: 'needs BSSID',
                          ),
                          if (assessment.findings.isNotEmpty) ...[
                            const _DetailDivider(),
                            Padding(
                              padding: const EdgeInsets.only(top: 4, bottom: 8),
                              child: Text(
                                'Probe results',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.secondaryLabel
                                      .resolveFrom(context),
                                ),
                              ),
                            ),
                            for (final finding in assessment.findings)
                              _ProbeDetailRow(finding: finding),
                          ],
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailDivider extends StatelessWidget {
  const _DetailDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Container(
      height: 1,
      color: CupertinoColors.separator.resolveFrom(context),
    ),
  );
}

/// A label/value line. [missingNote] explains *why* a value is absent, so a
/// blank field never reads as a bug in the app.
class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.missingNote,
    this.mono = false,
  });

  final String label;
  final String? value;
  final String? missingNote;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final missing = value == null || value!.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              missing ? (missingNote ?? 'Not available') : value!,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14,
                fontStyle: missing ? FontStyle.italic : FontStyle.normal,
                fontFeatures: mono
                    ? const [FontFeature.tabularFigures()]
                    : null,
                color: missing
                    ? CupertinoColors.tertiaryLabel.resolveFrom(context)
                    : CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One probe's raw outcome: which check, its status, severity, and any dataset
/// entries it matched.
class _ProbeDetailRow extends StatelessWidget {
  const _ProbeDetailRow({required this.finding});

  final Finding finding;

  @override
  Widget build(BuildContext context) {
    final brightness =
        CupertinoTheme.of(context).brightness ??
        MediaQuery.platformBrightnessOf(context);
    final color = finding.status == FindingStatus.unknown
        ? CupertinoColors.tertiaryLabel.resolveFrom(context)
        : WifiTheme.severityColor(finding.severity, brightness);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              WifiTheme.statusIcon(finding.status),
              size: 14,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WifiTheme.probeLabel(finding.probe),
                  style: TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  // Wire names, not display labels — this section exists for
                  // people cross-referencing the stored rows.
                  '${finding.probe.wireName} · ${finding.status.name} · ${finding.severity.name}'
                  '${finding.matchedIds.isEmpty ? '' : ' · ${finding.matchedIds.join(', ')}'}',
                  style: TextStyle(
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
