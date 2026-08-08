import 'package:flutter/cupertino.dart';

import '../data/wifi_assessment.dart';
import 'wifi_theme.dart';

/// Cupertino-flavored shared widgets for the Wi-Fi Security Checker,
/// following the same precedent as the Grocery sub-app's `grocery_widgets.dart`
/// — screens use these rather than hand-rolling Cupertino styling.
///
/// Kept as a sibling copy rather than importing Grocery's: sub-apps never
/// import each other (docs/ARCHITECTURE.md). If a third sub-app needs the
/// same rows, that is the signal to promote them into `core/`.

/// Bottom padding every scrolling screen in this sub-app needs.
///
/// `WifiNavShell` renders its bar *over* the body rather than in the layout,
/// so a list that ends at the viewport bottom has its last rows hidden behind
/// the bar — and, worse, content that grows there (the result screen's
/// technical-details accordion) cannot be scrolled into view at all. One
/// constant so the clearance stays consistent as screens are added.
const wifiScrollBottomPadding = 120.0;

/// Renders each child as its own floating rounded card with a gap to the
/// next — the Reminders/Files list style the Grocery sub-app settled on after
/// the inset-grouped look read as too cramped.
class WifiListSection extends StatelessWidget {
  const WifiListSection({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.margin,
  });

  final List<Widget> children;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final sectionMargin = margin ?? const EdgeInsets.symmetric(horizontal: 16);
    return Padding(
      padding: sectionMargin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 6),
              child: DefaultTextStyle(
                style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                child: header!,
              ),
            ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            WifiCard(child: children[i]),
          ],
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 0),
              child: DefaultTextStyle(
                style: TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                child: footer!,
              ),
            ),
        ],
      ),
    );
  }
}

/// One rounded card. Background matches
/// `CupertinoColors.secondarySystemGroupedBackground` so it reads as the same
/// surface family as the rest of the app.
class WifiCard extends StatelessWidget {
  const WifiCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground
            .resolveFrom(context),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      padding: padding,
      child: child,
    );
  }
}

/// Standard row used across the sub-app's list sections.
class WifiListRow extends StatelessWidget {
  const WifiListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// A severity chip — `critical` / `high` / `medium` / `low` / `info`.
///
/// Colour alone is never the signal: the level is always spelled out in text
/// too, so the meaning survives colour-blindness, greyscale, and screenshots.
/// That matters more here than in most UI — a user who cannot distinguish the
/// red chip from the amber one would be misreading how urgent a finding is.
///
/// Shared between the result screen's findings and the Vulnerability Data
/// list so the two can never drift into different visual languages for the
/// same concept.
class WifiSeverityBadge extends StatelessWidget {
  const WifiSeverityBadge({
    super.key,
    required this.severity,
    required this.brightness,
    this.muted = false,
  });

  final Severity severity;
  final Brightness brightness;

  /// Renders in grey regardless of level. Used where the severity is real but
  /// did not apply — an inconclusive probe has a severity on paper, and
  /// colouring it would imply a finding that was never actually made.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final color = muted
        ? CupertinoColors.secondaryLabel.resolveFrom(context)
        : WifiTheme.severityColor(severity, brightness);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        severity.name.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: color,
        ),
      ),
    );
  }
}

/// Centered placeholder for empty and first-run states.
class WifiEmptyState extends StatelessWidget {
  const WifiEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: CupertinoColors.tertiaryLabel.resolveFrom(context),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
