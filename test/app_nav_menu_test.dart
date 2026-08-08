import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:the_multitool/core/theme/app_nav_menu.dart';
import 'package:the_multitool/core/theme/glass_surface.dart';
import 'package:the_multitool/subapps/registry.dart';

/// Covers the shared navigation menu that replaced the per-sub-app back
/// button.
///
/// The bug this locks down: Grocery hand-rolled a `BackButton` in its lists
/// home while Wi-Fi had nothing, so whether you could leave a sub-app depended
/// on which one you had opened. The menu now comes from `GlassAppBar`, which
/// means the interesting assertions are about *which* leading widget appears
/// on a branch root versus a pushed screen.
void main() {
  /// A router with a real pushable stack, so `ModalRoute.canPop` reports what
  /// it would in the app rather than a value we asserted into place.
  Widget harness({String initialLocation = '/'}) {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            appBar: GlassAppBar(title: Text('Home screen')),
          ),
          routes: [
            GoRoute(
              path: 'pushed',
              builder: (context, state) => const Scaffold(
                appBar: GlassAppBar(title: Text('Pushed screen')),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/apps/grocery',
          builder: (context, state) => const Scaffold(
            appBar: GlassAppBar(title: Text('Grocery Tracker')),
          ),
        ),
        GoRoute(
          path: '/no-menu',
          builder: (context, state) => const Scaffold(
            appBar: GlassAppBar(
              title: Text('No menu'),
              showNavMenu: false,
            ),
          ),
        ),
      ],
    );
    return ProviderScope(child: MaterialApp.router(routerConfig: router));
  }

  testWidgets('a root screen shows the nav menu, not a back button',
      (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.byType(AppNavMenuButton), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('a pushed screen keeps the back button instead of the menu',
      (tester) async {
    await tester.pumpWidget(harness(initialLocation: '/pushed'));
    await tester.pumpAndSettle();

    // Going back one step is the more useful action here, and the menu is
    // still reachable one tap later.
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(AppNavMenuButton), findsNothing);
  });

  testWidgets('showNavMenu: false leaves the leading slot empty',
      (tester) async {
    await tester.pumpWidget(harness(initialLocation: '/no-menu'));
    await tester.pumpAndSettle();

    expect(find.byType(AppNavMenuButton), findsNothing);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('the menu lists Home and every registered sub-app',
      (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    // Derived from the registry, so adding a sub-app extends this without
    // anyone having to touch the menu.
    for (final app in subApps) {
      expect(
        find.text(app.name),
        findsOneWidget,
        reason: '${app.id} is registered but missing from the nav menu',
      );
    }
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('choosing a sub-app navigates there and closes the drawer',
      (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grocery Tracker'));
    await tester.pumpAndSettle();

    // The destination replaced the previous screen...
    expect(find.text('Grocery Tracker'), findsOneWidget);
    expect(find.text('Home screen'), findsNothing);
    // ...and the drawer is gone rather than lingering over it.
    expect(find.text('Home'), findsNothing);
  });

  testWidgets('a sub-app root reached via the menu still offers the menu',
      (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grocery Tracker'));
    await tester.pumpAndSettle();

    // The regression that motivated all this: landing in a sub-app with no
    // way back out. `go` replaces the stack, so there is nothing to pop and
    // the hamburger is the only exit.
    expect(find.byType(AppNavMenuButton), findsOneWidget);

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Home screen'), findsOneWidget);
  });

  testWidgets('opens from the left edge as a drawer, not full width',
      (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();

    final screen = tester.getSize(find.byType(MaterialApp));
    final panel = tester.getRect(find.widgetWithText(ListTile, 'Home'));

    expect(panel.left, 0, reason: 'the drawer is flush with the left edge');
    expect(
      panel.width,
      lessThan(screen.width),
      reason: 'a drawer leaves the underlying screen partly visible',
    );
  });

  testWidgets('tapping the scrim dismisses without navigating', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);

    // Far right — over the scrim, clear of the panel.
    final screen = tester.getSize(find.byType(MaterialApp));
    await tester.tapAt(Offset(screen.width - 8, screen.height / 2));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsNothing);
    expect(find.text('Home screen'), findsOneWidget, reason: 'stayed put');
  });

  testWidgets('the current destination is marked selected', (tester) async {
    await tester.pumpWidget(harness(initialLocation: '/apps/grocery'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();

    final grocery = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Grocery Tracker'),
    );
    final home = tester.widget<ListTile>(
      find.widgetWithText(ListTile, 'Home'),
    );
    expect(grocery.selected, isTrue);
    expect(home.selected, isFalse);
  });
}
