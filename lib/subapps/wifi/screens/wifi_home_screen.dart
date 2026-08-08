import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/wifi_assessment.dart';
import '../data/wifi_network_info.dart';
import '../data/wifi_probe_service.dart';
import '../data/wifi_repository.dart';
import '../theme/wifi_scanning_animation.dart';
import '../theme/wifi_theme.dart';
import '../theme/wifi_widgets.dart';

/// The Wi-Fi Checker's home tab: what we know about the current connection,
/// and the button that runs an assessment —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md §4.
class WifiHomeScreen extends ConsumerStatefulWidget {
  const WifiHomeScreen({super.key});

  @override
  ConsumerState<WifiHomeScreen> createState() => _WifiHomeScreenState();
}

class _WifiHomeScreenState extends ConsumerState<WifiHomeScreen> {
  bool _running = false;
  final _completed = <Probe>{};

  Future<void> _runCheck() async {
    setState(() {
      _running = true;
      _completed.clear();
    });
    try {
      final scanId = await runAssessment(
        ref,
        onProbeComplete: (probe) {
          if (mounted) setState(() => _completed.add(probe));
        },
      );
      if (!mounted) return;

      // Let the last checkmark land before navigating. Without this the
      // final probe's tick is painted and replaced in the same breath, which
      // reads as a glitch rather than completion.
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;

      context.go('/apps/wifi/scans/$scanId');
    } on Object catch (e) {
      if (!mounted) return;
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Check failed'),
          content: Text('The assessment could not be completed.\n\n$e'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final interface = ref.watch(wifiInterfaceProvider);

    return Scaffold(
      appBar: const GlassAppBar(title: Text('Wi-Fi Check')),
      // Fade out, then in — never both at once.
      //
      // `AnimatedSwitcher`'s default cross-fade superimposes the idle list and
      // the radar mid-transition, and two full-page layouts drawn on top of
      // each other read as a rendering fault, not a transition (caught in the
      // e2e screenshot). `layoutBuilder` here drops the outgoing child from
      // the tree the moment the new one starts, so only one page is ever
      // painted; the short fade then just softens the swap.
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        layoutBuilder: (currentChild, previousChildren) =>
            currentChild ?? const SizedBox.shrink(),
        child: _running
            ? SingleChildScrollView(
                key: const ValueKey('scanning'),
                padding: const EdgeInsets.only(
                  top: 32,
                  bottom: wifiScrollBottomPadding,
                ),
                child: WifiScanningAnimation(
                  completed: _completed,
                  probes: WifiProbeService.trackedProbes,
                ),
              )
            : ListView(
                key: const ValueKey('idle'),
                padding: const EdgeInsets.only(
                  top: 12,
                  bottom: wifiScrollBottomPadding,
                ),
                children: [
                  _ConnectionCard(interface: interface),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: CupertinoButton.filled(
                        onPressed: _runCheck,
                        child: const Text('Run security check'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _WhatWeCheckSection(),
                  const SizedBox(height: 24),
                  const _LimitationsSection(),
                ],
              ),
      ),
    );
  }
}

/// Shows the entitlement-free interface facts.
///
/// Deliberately does not show an SSID: reading it needs Apple's `wifi-info`
/// entitlement, which a free personal team cannot provision. Rather than
/// render a permanently blank "Network: —" row that reads as a bug, the UI
/// explains the omission (spec §1.2, §9).
class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.interface});

  final AsyncValue<WifiInterfaceInfo> interface;

  @override
  Widget build(BuildContext context) {
    return interface.when(
      loading: () => const WifiListSection(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CupertinoActivityIndicator()),
          ),
        ],
      ),
      error: (e, _) => WifiListSection(
        header: const Text('THIS CONNECTION'),
        children: [
          WifiListRow(
            title: const Text('Connection details unavailable'),
            subtitle: Text('$e'),
          ),
        ],
      ),
      data: (info) => WifiListSection(
        header: const Text('THIS CONNECTION'),
        footer: Text(
          info.hasGateway
              ? 'The network name is not shown because reading it requires an Apple entitlement this build does not have.'
              : 'No router address was reported, so the router checks will be skipped.',
        ),
        children: [
          WifiListRow(
            title: const Text('Your device'),
            trailing: _MonoValue(info.deviceIp),
          ),
          WifiListRow(
            title: const Text('Router'),
            trailing: _MonoValue(info.gatewayIp),
          ),
          WifiListRow(
            title: const Text('Subnet mask'),
            trailing: _MonoValue(info.subnetMask),
          ),
        ],
      ),
    );
  }
}

class _MonoValue extends StatelessWidget {
  const _MonoValue(this.value);

  final String? value;

  @override
  Widget build(BuildContext context) {
    return Text(
      value ?? 'Unavailable',
      style: TextStyle(
        fontFeatures: const [FontFeature.tabularFigures()],
        color: value == null
            ? CupertinoColors.tertiaryLabel.resolveFrom(context)
            : CupertinoColors.secondaryLabel.resolveFrom(context),
      ),
    );
  }
}

class _WhatWeCheckSection extends StatelessWidget {
  const _WhatWeCheckSection();

  static const _checks = [
    (
      icon: CupertinoIcons.arrow_right_arrow_left,
      title: 'Traffic interception',
      detail: 'Whether a captive portal or middlebox is rewriting your traffic.',
    ),
    (
      icon: CupertinoIcons.compass,
      title: 'DNS integrity',
      detail: 'Whether the network answers name lookups honestly.',
    ),
    (
      icon: CupertinoIcons.lock_shield,
      title: 'Encrypted connections',
      detail: 'Whether HTTPS validates, or something is decrypting it.',
    ),
    (
      icon: CupertinoIcons.antenna_radiowaves_left_right,
      title: 'Router services',
      detail: 'Whether the router exposes admin ports like telnet or SSH.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return WifiListSection(
      header: const Text('WHAT THIS CHECKS'),
      children: [
        for (final check in _checks)
          WifiListRow(
            leading: Icon(
              check.icon,
              color: WifiTheme.seed,
            ),
            title: Text(check.title),
            subtitle: Text(check.detail),
          ),
      ],
    );
  }
}

/// Spec §9 requires these limits to live in the UI, not only in the docs — a
/// security tool that overstates itself is worse than none.
class _LimitationsSection extends StatelessWidget {
  const _LimitationsSection();

  @override
  Widget build(BuildContext context) {
    return WifiListSection(
      header: const Text('WHAT THIS CANNOT DO'),
      children: [
        const WifiListRow(
          title: Text('It cannot list nearby networks'),
          subtitle: Text(
            'iOS provides no way for apps to see networks you are not connected to.',
          ),
        ),
        const WifiListRow(
          title: Text('It only checks the network you are on'),
          subtitle: Text(
            'Connect to a network first, then run the check.',
          ),
        ),
        const WifiListRow(
          title: Text('"Looks safe" is not a guarantee'),
          subtitle: Text(
            'It means these checks found nothing. Someone quietly listening in cannot be detected from your device at all.',
          ),
        ),
      ],
    );
  }
}
