import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_surface.dart';
import '../theme/wifi_theme.dart';

/// Persistent bottom nav bar for the Wi-Fi Security Checker's three
/// destinations — Check, History, Settings — wired via
/// `StatefulShellRoute.indexedStack` in `wifi_subapp.dart` so each tab keeps
/// its own navigation stack.
///
/// Also the sub-app's theme scoping choke point, exactly as
/// `GroceryNavShell` is for Grocery: every Wi-Fi route renders through
/// [navigationShell], so wrapping it here in `Theme` + `CupertinoTheme`
/// applies this sub-app's slate-blue identity without touching the shell's
/// teal or any other sub-app. Brightness follows the same `themeModeProvider`
/// the Profile screen's light/dark toggle drives.
///
/// Uses `GlassSurface` for the bar rather than a plain `BottomNavigationBar`,
/// so it renders as real Liquid Glass on iOS 26+ and falls back to a flat
/// Material surface elsewhere (CLAUDE.md's theming section).
class WifiNavShell extends ConsumerWidget {
  const WifiNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (icon: CupertinoIcons.shield_lefthalf_fill, label: 'Check'),
    (icon: CupertinoIcons.clock, label: 'History'),
    (icon: CupertinoIcons.settings, label: 'Settings'),
  ];

  Brightness _resolveBrightness(BuildContext context, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.light => Brightness.light,
        ThemeMode.dark => Brightness.dark,
        ThemeMode.system => MediaQuery.platformBrightnessOf(context),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final brightness = _resolveBrightness(context, mode);

    return Theme(
      data: WifiTheme.material(brightness),
      child: CupertinoTheme(
        data: WifiTheme.cupertino(brightness),
        child: Scaffold(
          body: navigationShell,
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: GlassSurface(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      _NavTab(
                        icon: _tabs[i].icon,
                        label: _tabs[i].label,
                        selected: i == navigationShell.currentIndex,
                        onTap: () => navigationShell.goBranch(
                          i,
                          // Tapping the selected tab pops it to its root
                          // rather than doing nothing.
                          initialLocation: i == navigationShell.currentIndex,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;

    return CupertinoButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      minimumSize: Size.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}
