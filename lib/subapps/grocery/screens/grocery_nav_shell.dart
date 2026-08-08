import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glass_surface.dart';
import '../theme/grocery_theme.dart';

/// Persistent bottom nav bar for the Grocery Tracker's four top-level
/// destinations — Lists, Catalog, Analytics, Settings — wired via
/// `StatefulShellRoute.indexedStack` in `grocery_subapp.dart` so each tab
/// keeps its own navigation stack (e.g. Catalog's product-detail push
/// survives switching to Lists and back).
///
/// This is also the sub-app's theme scoping choke point: every Grocery route
/// renders through [navigationShell], so wrapping it here in `Theme` +
/// `CupertinoTheme` (Grocery's own green identity, see `grocery_theme.dart`)
/// applies to the whole sub-app without touching the shell's teal theme or
/// any other sub-app. Brightness follows the same `themeModeProvider` the
/// Profile screen's light/dark toggle already drives, so both keep moving in
/// lockstep.
///
/// Uses `GlassSurface` for the bar's background rather than a plain
/// `BottomNavigationBar`, so it renders as a real Liquid Glass panel on iOS
/// 26+ and falls back to a flat Material surface everywhere else — the same
/// split `GlassAppBar` uses (see CLAUDE.md's "Theming" section).
class GroceryNavShell extends ConsumerWidget {
  const GroceryNavShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (icon: CupertinoIcons.list_bullet, label: 'Lists'),
    (icon: CupertinoIcons.cart, label: 'Catalog'),
    (icon: CupertinoIcons.chart_bar, label: 'Analytics'),
    (icon: CupertinoIcons.wrench, label: 'Tools'),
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
      data: GroceryTheme.material(brightness),
      child: CupertinoTheme(
        data: GroceryTheme.cupertino(brightness),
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
                          // Tapping the already-selected tab pops it back to
                          // its root instead of doing nothing.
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
