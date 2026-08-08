/// Set via `--dart-define=SKIP_PERMISSION_PROMPTS=true` for automated e2e
/// runs only (`integration_test/shell_flow_test.dart`) — every native
/// permission dialog (notifications, camera, photos) reappears fresh on each
/// `flutter drive` reinstall, since iOS treats a reinstalled app as asking
/// for the first time. These dialogs are OS-owned overlays outside
/// Flutter's widget tree; once one appears mid-run there's no way for the
/// test harness to dismiss it, so it either times out or corrupts every
/// later assertion. Never set for real builds.
///
/// **Symptom to recognise:** while an OS alert is up, *nothing* in the app is
/// hit-testable, so finders return zero matches and `tap()` reports no warning.
/// That reads as "the widget disappeared" and sends you looking in the wrong
/// place — check for a dialog with `xcrun simctl io <sim> screenshot` first.
///
/// **Every camera/photo entry point must honour this flag**, including
/// `scanner_screen.dart`, which skips mounting `MobileScanner` entirely:
/// merely *constructing* the camera view triggers the OS prompt before any
/// Dart guard can run. Pre-granting with `xcrun simctl privacy … grant camera`
/// does not help — `flutter drive` reinstalls the app, and reinstalling resets
/// its privacy state.
const skipPermissionPromptsForE2e =
    bool.fromEnvironment('SKIP_PERMISSION_PROMPTS');
