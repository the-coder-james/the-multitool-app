import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../subapps/registry.dart';

/// The shell's cross-app navigation menu — the hamburger every sub-app screen
/// shows in its [GlassAppBar] leading slot.
///
/// This replaces the per-sub-app back button. Grocery used to hand-roll a
/// `BackButton` in its lists home and Wi-Fi had nothing at all, so whether you
/// could leave a sub-app depended on which one you had opened. Routing this
/// through one widget means a new sub-app gets the same affordance for free
/// rather than having to remember to add it.
///
/// Opens as a **side drawer** sliding in from the left, over a scrim: "Home"
/// on top, a divider, then every registered sub-app below it.
///
/// Navigation is deliberately `context.go`, not `pop`. Sub-apps are
/// `StatefulShellRoute`s, so the branch navigator you are standing in has
/// nothing of its own to pop, and jumping *sideways* between two sub-apps is
/// not a pop in any case. `go` rewrites the stack to the destination, which is
/// the correct semantics for a top-level destination switcher and sidesteps
/// the "popped the last page off of the stack" crash the old `BackButton`
/// comment was working around.
class AppNavMenuButton extends StatelessWidget {
  const AppNavMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.menu),
      tooltip: 'Navigation menu',
      onPressed: () => showAppNavMenu(context),
    );
  }
}

/// Fraction of the screen width the drawer occupies, capped by
/// [_maxDrawerWidth] so it stays a drawer rather than a full-screen takeover.
const _drawerWidthFactor = 0.78;
const _maxDrawerWidth = 320.0;

/// Slides the navigation drawer in from the left edge.
///
/// Exposed separately from [AppNavMenuButton] so a screen with its own leading
/// widget can still reach the menu.
///
/// **Renders above everything**, which is the point of pushing onto the *root*
/// navigator (`rootNavigator: true`). Flutter has no z-index — stacking order
/// is route order on a Navigator — and the sub-apps' floating bottom nav bars
/// live inside their own shell route. Pushed anywhere below the root, the
/// drawer would draw *under* that bar; from the root it covers the whole app,
/// nav bars included.
Future<void> showAppNavMenu(BuildContext context) {
  // Read the location *here*, not inside the drawer. The root navigator sits
  // above every `RouteBase.builder`, so `GoRouterState.of` inside the pushed
  // route throws "There is no GoRouterState above the current context". This
  // context is still inside the route.
  final currentLocation = GoRouterState.of(context).uri.path;

  return Navigator.of(context, rootNavigator: true).push<void>(
    _NavDrawerRoute(currentLocation: currentLocation),
  );
}

/// A transparent modal route that slides its child in from the left.
///
/// Hand-rolled rather than using `Scaffold.drawer`: the drawer has to open
/// from screens spread across several nested navigators (and from sub-app
/// shells that own their own `Scaffold`), so tying it to one Scaffold's
/// drawer slot would mean every sub-app wiring up its own. A route is
/// reachable from anywhere with a context.
class _NavDrawerRoute extends PopupRoute<void> {
  _NavDrawerRoute({required this.currentLocation});

  final String currentLocation;

  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => true;

  /// Read by screen readers when the scrim is focused, and required by
  /// [PopupRoute] whenever [barrierDismissible] is true.
  @override
  String get barrierLabel =>
      MaterialLocalizations.of(navigator!.context).modalBarrierDismissLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final width = MediaQuery.sizeOf(context).width * _drawerWidthFactor;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: width.clamp(0.0, _maxDrawerWidth),
        height: double.infinity,
        child: _AppNavMenuPanel(currentLocation: currentLocation),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        ),
      ),
      child: child,
    );
  }
}

class _AppNavMenuPanel extends StatelessWidget {
  const _AppNavMenuPanel({required this.currentLocation});

  /// Captured before the route was pushed — see [showAppNavMenu].
  final String currentLocation;

  /// Navigates after the drawer is gone.
  ///
  /// Popping first matters: `go` rebuilds the route stack under this drawer,
  /// and dismissing it afterwards would be popping a route that the rebuild
  /// has already discarded.
  void _goTo(BuildContext context, String location) {
    Navigator.of(context).pop();
    context.go(location);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      // Squared off against the left screen edge, rounded on the inner edge.
      borderRadius: const BorderRadiusDirectional.horizontal(
        end: Radius.circular(16),
      ).resolve(Directionality.of(context)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              selected: currentLocation == '/',
              onTap: () => _goTo(context, '/'),
            ),
            const Divider(height: 1),
            // Rendered from the same registry the dashboard and router use, so
            // registering a sub-app is still the only step needed to surface
            // it. Scrolls rather than overflowing once the list outgrows the
            // screen.
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final app in subApps)
                    ListTile(
                      leading: Icon(app.icon),
                      title: Text(app.name),
                      // Matches nested routes too (`/apps/grocery/catalog`), so
                      // the entry stays highlighted while you move between a
                      // sub-app's own tabs.
                      selected: currentLocation == '/apps/${app.id}' ||
                          currentLocation.startsWith('/apps/${app.id}/'),
                      onTap: () => _goTo(context, '/apps/${app.id}'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
