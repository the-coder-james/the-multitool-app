import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../data/wifi_assessment.dart';

/// Wi-Fi Security Checker's own visual identity — a slate-blue accent,
/// distinct from the shell's teal and the Grocery sub-app's produce-green,
/// scoped only to `/apps/wifi/**` via `WifiNavShell`.
///
/// Mirrors `GroceryTheme` deliberately, including the scaffold-background
/// trick: matching `CupertinoColors.systemGroupedBackground`'s resolved value
/// per brightness keeps a Material `Scaffold`'s backdrop reading as the same
/// surface as the Cupertino grouped lists sitting on top of it.
abstract final class WifiTheme {
  static const seed = Color(0xFF34618E);

  static Color _scaffoldBackground(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF000000)
          : const Color(0xFFF2F2F7);

  static ThemeData material(Brightness brightness) => ThemeData(
        useMaterial3: true,
        brightness: brightness,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: brightness,
        ),
        scaffoldBackgroundColor: _scaffoldBackground(brightness),
      );

  static CupertinoThemeData cupertino(Brightness brightness) =>
      CupertinoThemeData(
        brightness: brightness,
        primaryColor: seed,
        barBackgroundColor: const Color(0x00000000),
        scaffoldBackgroundColor: _scaffoldBackground(brightness),
      );

  /// Colour for a verdict badge.
  ///
  /// Deliberately not red/amber/green alone — colour is never the only signal
  /// here; every verdict also carries an icon and a text label, so the meaning
  /// survives colour-blindness and greyscale.
  static Color verdictColor(Verdict verdict, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (verdict) {
      Verdict.safe => dark ? const Color(0xFF30D158) : const Color(0xFF248A3D),
      Verdict.caution =>
        dark ? const Color(0xFFFFD60A) : const Color(0xFFB25000),
      Verdict.unsafe =>
        dark ? const Color(0xFFFF453A) : const Color(0xFFD70015),
    };
  }

  static IconData verdictIcon(Verdict verdict) => switch (verdict) {
        Verdict.safe => CupertinoIcons.checkmark_shield_fill,
        Verdict.caution => CupertinoIcons.exclamationmark_shield_fill,
        Verdict.unsafe => CupertinoIcons.xmark_shield_fill,
      };

  static String verdictLabel(Verdict verdict) => switch (verdict) {
        Verdict.safe => 'Looks Safe',
        Verdict.caution => 'Use Caution',
        Verdict.unsafe => 'Unsafe',
      };

  /// Short line under the verdict badge.
  ///
  /// "Looks safe" rather than "safe" is load-bearing: a passive eavesdropper
  /// is undetectable from the client side, so the strongest honest claim is
  /// that these particular checks found nothing (spec §9).
  static String verdictSummary(Verdict verdict) => switch (verdict) {
        Verdict.safe => 'These checks found no problems on this network.',
        Verdict.caution => 'Something here is worth a closer look.',
        Verdict.unsafe => 'This network has problems that put your data at risk.',
      };

  static Color severityColor(Severity severity, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (severity) {
      Severity.critical =>
        dark ? const Color(0xFFFF453A) : const Color(0xFFD70015),
      Severity.high => dark ? const Color(0xFFFF9F0A) : const Color(0xFFC93400),
      Severity.medium =>
        dark ? const Color(0xFFFFD60A) : const Color(0xFFB25000),
      Severity.low => dark ? const Color(0xFF64D2FF) : const Color(0xFF0071A4),
      Severity.info => dark ? const Color(0xFF98989D) : const Color(0xFF6C6C70),
    };
  }

  static IconData statusIcon(FindingStatus status) => switch (status) {
        FindingStatus.pass => CupertinoIcons.checkmark_circle_fill,
        FindingStatus.fail => CupertinoIcons.exclamationmark_triangle_fill,
        FindingStatus.unknown => CupertinoIcons.question_circle_fill,
      };

  static String probeLabel(Probe probe) => switch (probe) {
        Probe.captivePortal => 'Traffic interception',
        Probe.dns => 'DNS integrity',
        Probe.tls => 'Encrypted connections',
        Probe.gatewayPorts => 'Router services',
        Probe.encryption => 'Network encryption',
      };
}
