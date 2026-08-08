import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:the_multitool/core/theme/app_nav_menu.dart';
import 'package:the_multitool/main.dart' as app;
import 'package:the_multitool/subapps/wifi/theme/wifi_scanning_animation.dart';

/// Wi-Fi Security Checker flow, driven against the on-device store.
///
/// **Needs no backend and no test user** — scans persist locally, so the
/// sign-in this used to perform before it could reach the dashboard is gone.
///
/// **What this test can and cannot prove.** On the iOS Simulator every
/// `network_info_plus` method returns null, so there is no gateway address and
/// the router-port probe always degrades to `unknown`. The other probes reach
/// the real internet from the host, so their outcome depends on the machine's
/// connectivity and is not deterministic either.
///
/// This test therefore asserts that the *flow* completes and persists — a
/// result screen renders, a verdict is shown, history gains a row — and
/// never that a specific finding passed. Asserting "Looks Safe" here would
/// make the suite fail on any machine behind a proxy, which is exactly the
/// condition the app is built to detect.

/// Pumps until [finder] matches or the budget runs out.
///
/// Uses plain `pump`, never `pumpAndSettle`: the scanning radar repeats
/// indefinitely, so "settling" is a state this app legitimately never reaches
/// while a check is running, and waiting for it would time out instead.
Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 80 && finder.evaluate().isEmpty; attempt++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dashboard → wi-fi checker → run check → result → history',
      (tester) async {
    await app.main();
    await tester.pumpAndSettle();

    // Both sub-apps coexist on the dashboard — Phase 3's exit criterion.
    expect(find.text('Grocery Tracker'), findsOneWidget);
    expect(find.text('Wi-Fi Checker'), findsOneWidget);
    await binding.takeScreenshot('wifi-01-dashboard');

    await tester.tap(find.text('Wi-Fi Checker'));
    await tester.pumpAndSettle();

    expect(find.text('Wi-Fi Check'), findsOneWidget);
    expect(find.text('Run security check'), findsOneWidget);
    // The honest-limitations section is a spec requirement (§9), not
    // decoration: it must be on the screen the user acts from.
    expect(find.text('It cannot list nearby networks'), findsOneWidget);
    await binding.takeScreenshot('wifi-02-home');

    // Run a check. Probes have their own timeouts, so this can take a few
    // seconds before the result screen is pushed.
    await tester.tap(find.text('Run security check'));

    // Catch the scanning state before the probes finish. `pumpAndSettle` is
    // deliberately avoided here — the radar animation repeats forever, so
    // settling would time out rather than ever reaching a still frame.
    //
    // Pump past the 220ms swap before screenshotting, so the captured frame
    // shows the settled scanning page rather than a half-faded transition.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Checking this network…'), findsOneWidget);
    expect(find.byType(WifiScanningAnimation), findsOneWidget);

    // Pump on so at least one probe has settled and ticked, then screenshot:
    // a frame with every row still pending doesn't show that the checklist
    // actually advances, which is the whole point of the animation.
    await _waitFor(tester, find.byIcon(CupertinoIcons.checkmark_circle_fill));
    expect(
      find.byIcon(CupertinoIcons.checkmark_circle_fill),
      findsWidgets,
      reason: 'completed probes should tick off as they settle',
    );
    await binding.takeScreenshot('wifi-02b-scanning');

    await _waitFor(tester, find.text('Result'));
    expect(find.text('Result'), findsOneWidget);
    // Let the push transition finish before asserting or screenshotting —
    // otherwise the captured frame is a half-slid, still-empty page.
    await tester.pumpAndSettle();

    // Some verdict rendered — which one depends on the host's network, so
    // assert that exactly one of the three is present rather than naming it.
    final verdicts = [
      find.text('Looks Safe'),
      find.text('Use Caution'),
      find.text('Unsafe'),
    ];
    expect(
      verdicts.where((f) => f.evaluate().isNotEmpty).length,
      1,
      reason: 'exactly one verdict badge should render',
    );

    // At least one findings section rendered. Which one depends entirely on
    // the host's network, so asserting a specific section would make this
    // suite fail on a perfectly good machine.
    //
    // Note the Simulator does NOT behave as the plugin docs suggest: it
    // inherits the Mac's network stack, so `getWifiGatewayIP` returns the
    // host's real gateway and the router probe genuinely runs. (Only
    // SSID/BSSID are truly unavailable there.) The gateway path is therefore
    // exercised here, though a physical-device pass is still worth doing
    // since the Simulator's Wi-Fi is really the Mac's, not the phone's.
    final sections = [
      find.text('COULD NOT BE CHECKED'),
      find.text('PASSED'),
      find.textContaining('ISSUES FOUND'),
    ];
    expect(
      sections.any((f) => f.evaluate().isNotEmpty),
      isTrue,
      reason: 'the result screen should render at least one findings section',
    );
    // Severity is spelled out, not just colour-coded — a user who cannot
    // distinguish the red chip from the amber one must still be able to read
    // how urgent a finding is.
    final severityLabels = [
      find.textContaining('CRITICAL'),
      find.textContaining('HIGH'),
      find.textContaining('MEDIUM'),
      find.textContaining('LOW'),
      find.textContaining('INFO'),
    ];
    expect(
      severityLabels.any((f) => f.evaluate().isNotEmpty),
      isTrue,
      reason: 'findings should carry a readable severity level',
    );
    await binding.takeScreenshot('wifi-03-result');

    // Technical details accordion: collapsed by default, so the raw probe
    // rows must not be on screen until it is opened.
    //
    // Scroll the result list explicitly rather than letting
    // `scrollUntilVisible` search for a scrollable — more than one is in the
    // tree (the result ListView and the nav shell's), and an unscoped lookup
    // throws "Too many elements".
    final detailsToggle = find.text('Show details');
    await tester.scrollUntilVisible(
      detailsToggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Probe results'), findsNothing);

    await tester.tap(detailsToggle);
    await tester.pumpAndSettle();
    expect(find.text('Hide details'), findsOneWidget);
    expect(find.text('Probe results'), findsOneWidget);
    // The entitlement-gated fields explain their absence rather than showing
    // a bare dash that would read as a bug.
    expect(find.text('requires Apple entitlement'), findsWidgets);
    await binding.takeScreenshot('wifi-03b-technical-details');

    // Collapsing hides them again.
    await tester.tap(find.text('Hide details'));
    await tester.pumpAndSettle();
    expect(find.text('Probe results'), findsNothing);

    // History tab should now hold the scan just saved.
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    // Tier A has no SSID (no wifi-info entitlement), so the router address is
    // the row's identity — without it every row would read the same and be
    // impossible to tell apart. Falls back to a label only when neither is
    // available.
    final historyRow = find.byType(CupertinoListTile);
    await _waitFor(tester, historyRow);
    expect(historyRow, findsWidgets);
    expect(
      find.textContaining('192.168.').evaluate().isNotEmpty ||
          find.text('Unidentified network').evaluate().isNotEmpty,
      isTrue,
      reason: 'history rows should identify the scan by router address',
    );
    await binding.takeScreenshot('wifi-04-history');

    // Open it from history — a separate route from the Check branch's, so
    // this must not bounce the user back to the Check tab.
    //
    // Anchor on the app bar title rather than a section header: the result
    // screen scrolls, and "DETAILS" sits below the fold when a scan has
    // several findings, so it is legitimately not in the tree.
    await tester.tap(find.byType(CupertinoListTile).first);
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Result'));
    expect(find.text('Result'), findsOneWidget);
    // Still on the History tab — opening a result must not jump to Check.
    expect(find.text('History'), findsOneWidget);
    await binding.takeScreenshot('wifi-05-result-from-history');

    // Settings: dataset loaded from the bundled asset, capabilities stated.
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Dataset version'), findsOneWidget);
    expect(find.text('Clear scan history'), findsOneWidget);
    await binding.takeScreenshot('wifi-06-settings');

    // Dataset update: tapping must resolve to a definite outcome, never sit
    // spinning. Which outcome depends on whether a dataset has been published
    // to the local stack, so accept any of the three rather than pinning one
    // — this suite must not require a seeded bucket to pass.
    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();
    final updateOutcomes = [
      find.textContaining('Updated to'),
      find.text('You have the latest dataset.'),
      find.textContaining('Could not'),
      find.textContaining('No dataset has been published'),
    ];
    await _waitFor(tester, updateOutcomes.first);
    expect(
      updateOutcomes.any((f) => f.evaluate().isNotEmpty),
      isTrue,
      reason: 'the update check should report a definite outcome',
    );
    await binding.takeScreenshot('wifi-06b-dataset-update');

    // Tapping Entries opens the installed-rules list, so the entry count is
    // inspectable rather than a number taken on trust.
    await tester.tap(find.text('Entries'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('Vulnerability Data'));
    expect(find.text('Vulnerability Data'), findsOneWidget);
    expect(find.text('Total entries'), findsOneWidget);

    // The rule sections sit below the fold on a phone viewport, so scroll to
    // one rather than asserting it is already built.
    final telnetRule = find.text('Telnet is exposed on the router');
    await tester.scrollUntilVisible(
      telnetRule,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(telnetRule, findsOneWidget);
    // Severity badges render alongside each rule, spelled out rather than
    // conveyed by colour alone.
    expect(find.text('CRITICAL'), findsWidgets);
    await binding.takeScreenshot('wifi-06c-dataset-entries');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Dataset version'), findsOneWidget);

    // The capability disclosure sits at the bottom of the list, so scroll it
    // into view rather than assuming it is already built.
    final nearbyRow = find.text('Nearby networks you are not connected to');
    await tester.scrollUntilVisible(
      nearbyRow,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(nearbyRow, findsOneWidget);
    await binding.takeScreenshot('wifi-07-settings-capabilities');

    // Leave the sub-app. This is the gap that motivated the shared nav menu:
    // Wi-Fi previously had *no* exit at all — Grocery hand-rolled a back
    // button and this sub-app simply never got one, so the only way out was
    // killing the app. Assert both that the hamburger is present and that it
    // actually lands on the dashboard.
    await tester.tap(find.byType(AppNavMenuButton));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    await binding.takeScreenshot('wifi-08-nav-menu');

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await _waitFor(tester, find.text('The Multi Tool'));
    expect(find.text('The Multi Tool'), findsOneWidget);
  });
}
