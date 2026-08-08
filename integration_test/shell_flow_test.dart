import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:the_multitool/core/theme/app_nav_menu.dart';
import 'package:the_multitool/main.dart' as app;

/// The offline-first shell flow: launch straight into the app, do a full
/// shopping trip against the on-device store, and confirm sync is presented as
/// an optional extra rather than a gate.
///
/// **Needs no backend and no test user.** This test used to sign in against the
/// local Supabase stack before it could reach any screen; the app no longer
/// gates anything on a session, so the login round-trip is gone. That is the
/// behaviour under test as much as the grocery flow is — if a login screen ever
/// reappears at launch, this fails at the first expectation.

/// Riverpod invalidation after a mutation still resolves a frame or two later,
/// so callers poll for the expected post-mutation state rather than asserting
/// immediately. Local writes are much faster than the network round-trips this
/// was written for, but the race is the same shape.
Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 20 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
  }
}

/// Taps the visible FAB and waits until [opens] is on screen.
///
/// Never use a bare `find.byIcon(CupertinoIcons.add)` in this file. Two things
/// defeat it, and both produce failures that point away from the cause:
///
/// - **Several FABs are alive simultaneously.** The grocery tabs are a
///   `StatefulShellRoute.indexedStack`, so every branch's screen stays mounted
///   (see the `heroTag` comments in `lists_home_screen.dart` and
///   `list_detail_screen.dart`), and a pushed detail screen adds another. An
///   icon finder matches all of them. `.hitTestable()` disambiguates, since
///   only the front-most screen's FAB can receive a pointer.
/// - **A sheet may still be dismissing**, and its route sits behind an
///   `IgnorePointer` that swallows the tap silently — `tap()` reports success
///   and nothing happens.
///
/// So the tap is verified by its effect rather than assumed to have landed.
Future<void> _tapFab(WidgetTester tester, Finder opens) async {
  final fab = find.byType(FloatingActionButton).hitTestable();

  // Three attempts: the animations here are well under a second, so a third
  // miss means something is genuinely wrong rather than slow, and a longer
  // budget only delays that signal (each attempt already polls for seconds).
  for (var attempt = 0; attempt < 3; attempt++) {
    await _waitFor(tester, fab);
    if (fab.evaluate().isEmpty) break; // not a timing problem — fail with facts

    await tester.tap(fab.first, warnIfMissed: false);
    await tester.pumpAndSettle();
    if (opens.evaluate().isNotEmpty) return;
  }

  final all = find.byType(FloatingActionButton).evaluate().length;
  final hittable = fab.evaluate().length;
  // Dump what is actually on screen. `binding.takeScreenshot` is no help here:
  // under `flutter drive` it captures via the host and reliably returns the
  // launch image, not the rendered tree.
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .take(25)
      .toList();
  fail(
    'tapping the FAB never surfaced $opens '
    '(FABs in tree: $all, hit-testable: $hittable). On screen: $texts',
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launch → grocery trip → profile, all offline', (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    // The core guarantee: the dashboard is the launch destination. No sign-in,
    // no session, no network needed to reach the user's own data.
    expect(find.text('Grocery Tracker'), findsOneWidget);
    expect(
      find.text('Sign in'),
      findsNothing,
      reason: 'the app must never gate its own local data behind a login',
    );
    await binding.takeScreenshot('01-dashboard-no-login');

    // Into the Grocery Tracker sub-app: create a list, add an item, price
    // it, check it off, confirm the running total, then finish the trip.
    await tester.tap(find.text('Grocery Tracker'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('04-grocery');

    // Unique per run so reruns against a non-reset DB don't collide with a
    // previous run's archived list.
    final tripName = 'E2e Trip ${DateTime.now().microsecondsSinceEpoch}';

    await _tapFab(tester, find.byKey(const Key('grocery_text_field_Name')));
    await tester.enterText(
      find.byKey(const Key('grocery_text_field_Name')),
      tripName,
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text(tripName));
    // Creating a list never auto-activates it — it lands as a planned tile
    // in Upcoming (with a "Start" button), not the active banner.
    expect(find.text(tripName), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Shopping now: $tripName'));
    // Starting flips it to the active list, surfaced via the banner.
    expect(find.text('Shopping now: $tripName'), findsOneWidget);

    await tester.tap(find.text('Shopping now: $tripName'));
    await tester.pumpAndSettle();
    expect(
      find.text('No items yet — tap the scan icon to add one.'),
      findsOneWidget,
    );
    await binding.takeScreenshot('05-list-detail-empty');

    // The FAB opens a source picker (scan / choose from catalog); manual
    // entry (no barcode) is a button on the scanner's camera screen, not a
    // separate action.
    //
    // The picker is detected by its own title, not by 'Scan barcode' — that
    // string is *also* the scanner screen's app-bar title
    // (scanner_screen.dart:93), so it cannot tell "the sheet opened" apart
    // from "we are already past it".
    await _tapFab(tester, find.text('Add item'));
    await tester.tap(find.text('Scan barcode'));
    await tester.pumpAndSettle();
    // Matched on a substring, not the full label: this assertion was pinned to
    // the exact text 'Enter details manually', which no longer exists — the
    // button reads 'No barcode — enter details manually' (scanner_screen.dart).
    // An exact finder turns any rewording into an opaque "found 0 widgets".
    await tester.tap(find.textContaining('enter details manually'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('grocery_text_field_Item name')),
      'E2e Item',
    );
    // Arriving via "No barcode — enter details manually" leaves the SKU field
    // empty, and the sheet requires either a SKU or this switch — otherwise
    // "Add to list" is rejected with "SKU is required" and the sheet simply
    // stays open (confirm_item_sheet.dart). The test used to skip this, so
    // every later step ran against a modal that had never closed.
    await tester.tap(find.byType(CupertinoSwitch));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('grocery_text_field_Price')),
      '2.50',
    );
    await tester.tap(find.text('Add to list'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('E2e Item'));
    expect(find.text('E2e Item'), findsOneWidget);
    // Default currency is PHP (₱) per grocery settings.
    expect(find.textContaining('2.50'), findsWidgets);
    await binding.takeScreenshot('06-list-detail-priced');

    // "Choose from catalog": reuses the item just created above instead of
    // scanning/entering it fresh — confirms the catalog picker surfaces it
    // and prefills its name into the confirm sheet.
    // Waits on the sheet's own title, not on 'Scan barcode' — that string is
    // also the scanner screen's app-bar title (scanner_screen.dart:93), so it
    // cannot distinguish "the picker opened" from "we are already past it".
    await _tapFab(tester, find.text('Add item'));
    await tester.tap(find.text('Choose from catalog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('E2e Item'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(CupertinoTextField, 'E2e Item'),
      findsOneWidget,
    );
    // Price is required and not prefilled from the catalog product (it's a
    // per-trip value, not a fixed catalog field) — must be entered here too.
    await tester.enterText(
      find.byKey(const Key('grocery_text_field_Price')),
      '3.00',
    );
    await tester.tap(find.text('Add to list'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('E2e Item').hitTestable().last);
    // Each add creates its own list item row (not merged/deduped) — same
    // product, two separate rows, each its own qty/price.
    expect(find.text('E2e Item'), findsNWidgets(2));
    await binding.takeScreenshot('06b-list-detail-from-catalog');

    await tester.tap(find.byType(CupertinoCheckbox).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(CupertinoIcons.check_mark_circled));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Grocery Tracker'));
    // Finishing pops list-detail back to lists-home.
    expect(find.text('Grocery Tracker'), findsOneWidget);
    await binding.takeScreenshot('07-grocery-archived');

    // Leave the sub-app via the shared nav menu. This used to be
    // `tester.pageBack()`, which only worked because Grocery hand-rolled a
    // BackButton that Wi-Fi never had; the hamburger is now the one exit every
    // sub-app shares.
    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('The Multi Tool'));

    // Profile: sync reads as off (nothing was signed into), and the theme
    // toggle — a local setting — still persists.
    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();
    expect(find.text('Sync off'), findsOneWidget);
    expect(
      find.text('Your data is saved on this device only.'),
      findsOneWidget,
    );
    await binding.takeScreenshot('08-profile-sync-off');

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('09-profile-dark');

    // Sync is opt-in from here, and opting in must never be a precondition:
    // "Enable sync" is an offer, and the trip above already completed without
    // it. Backup/restore stay hidden until a session exists.
    await tester.ensureVisible(find.text('Enable sync'));
    expect(find.text('Enable sync'), findsOneWidget);
    expect(find.text('Back up'), findsNothing);
    expect(find.text('Restore'), findsNothing);
    await binding.takeScreenshot('10-sync-optional');
  });
}
