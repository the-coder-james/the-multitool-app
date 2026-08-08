import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Talks to the Shorebird updater embedded in release builds.
/// [ShorebirdUpdater.isAvailable] is false under plain `flutter run`.
final shorebirdUpdaterProvider = Provider<ShorebirdUpdater>(
  (ref) => ShorebirdUpdater(),
);

/// The patch the app is currently running, or null when unpatched
/// (or not a Shorebird build).
final currentPatchProvider = FutureProvider<Patch?>((ref) {
  final updater = ref.watch(shorebirdUpdaterProvider);
  if (!updater.isAvailable) return Future.value(null);
  return updater.readCurrentPatch();
});

/// Downloads a pending patch behind a blocking "Downloading…" dialog.
/// Returns true when the download completed (a restart will apply it).
Future<bool> downloadUpdateWithDialog(
  BuildContext context,
  ShorebirdUpdater updater,
) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AlertDialog(
      content: Row(
        children: [
          CircularProgressIndicator(),
          SizedBox(width: 20),
          Expanded(child: Text('Downloading update…')),
        ],
      ),
    ),
  );
  try {
    await updater.update();
    return true;
  } on UpdateException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: ${e.message}')),
      );
    }
    return false;
  } finally {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

/// "Update downloaded" dialog telling the user to relaunch (iOS apps can't
/// restart themselves).
Future<void> showRestartDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Update ready'),
      content: const Text(
        'The update has been downloaded. Fully close the app '
        '(swipe it away in the app switcher) and reopen it to apply.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
