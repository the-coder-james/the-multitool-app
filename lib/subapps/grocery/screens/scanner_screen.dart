import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/e2e_flags.dart';
import '../theme/grocery_widgets.dart';

/// What the scanner screen was closed with: a barcode, or the user asking to
/// skip barcodes entirely and enter item details by hand.
///
/// A typed barcode returns [ScanResultBarcode] just like a scanned one — the
/// caller resolves both the same way (catalog, then the public databases), so
/// a code that won't scan still gets looked up rather than forcing blank
/// manual entry.
sealed class ScanResult {}

class ScanResultBarcode extends ScanResult {
  ScanResultBarcode(this.barcode);
  final String barcode;
}

class ScanResultManualEntry extends ScanResult {}

/// Full-screen camera with a targeting overlay and torch toggle
/// (docs/sub-apps/GROCERY_TRACKER.md). Pauses after the first successful
/// detection and pops with the barcode — the caller (list detail) handles
/// lookup/confirm and decides when to scan the next item. A manual-entry
/// button is offered here too (produce, damaged barcodes, etc.) since the
/// scanner is now the only way into adding an item.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final _controller = MobileScannerController();

  // Debounce: only the first detection in a burst pops the screen — camera
  // frames can fire the callback several times for the same barcode before
  // pop() finishes closing the route.
  var _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Typed barcodes pop as [ScanResultBarcode], so the caller can't tell them
  /// apart from a scan and resolves both identically.
  ///
  /// No spinner here: this screen only *collects* the digits, and the caller
  /// owns the lookup. Returning the string immediately keeps the scanner from
  /// duplicating resolution logic that already lives in one place.
  Future<void> _enterBarcode() async {
    // Always "found": this screen only collects digits, so there is no miss
    // branch and the Add-manually button never appears here.
    final outcome = await GroceryBarcodePromptSheet.show<String>(
      context,
      onSearch: (typed) async => typed,
    );
    if (outcome == null || !mounted) return;

    final barcode = switch (outcome) {
      BarcodePromptFound(:final result) => result,
      BarcodePromptAddManually(:final barcode) => barcode,
    };
    Navigator.of(context).pop(ScanResultBarcode(barcode));
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null) return;
    _handled = true;
    Navigator.of(context).pop(ScanResultBarcode(barcode));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // Deliberate exception to CLAUDE.md's "use GlassAppBar, never a raw
      // AppBar" rule, and the only one in the app. A full-bleed viewfinder
      // wants opaque black chrome: translucent Liquid Glass over a live
      // camera feed reads as a rendering fault and drops contrast on the
      // white targeting overlay. Swapping this for GlassAppBar to satisfy
      // the rule would be a visual regression, not a fix.
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan barcode'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Toggle torch',
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // The viewfinder is the one thing an automated run cannot have:
          // mounting MobileScanner starts the camera, and iOS then puts up its
          // permission alert — an OS overlay outside the widget tree that no
          // `--dart-define` and no pre-granted `simctl privacy` can suppress,
          // because `flutter drive` reinstalls the app and reinstalling clears
          // its privacy state. While that alert is up nothing in the app is
          // hit-testable, so every finder returns zero and the failure reads
          // as "the widget vanished".
          //
          // Only the camera feed is skipped. The manual-entry and
          // enter-barcode buttons below are the paths e2e actually drives, and
          // they behave identically either way.
          if (skipPermissionPromptsForE2e)
            const ColoredBox(color: Colors.black)
          else
            MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Text(
                  'Align the barcode within the frame',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 16),
                // Primary fallback: type the barcode and still get a lookup.
                // A damaged or glare-hit label is the common case, and the
                // number is usually printed right under the bars.
                TextButton.icon(
                  onPressed: _enterBarcode,
                  icon: const Icon(Icons.keyboard, color: Colors.white),
                  label: const Text(
                    'Enter barcode',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                // Last resort: no barcode exists at all (loose produce,
                // repacks), so there is nothing to look up.
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).pop(ScanResultManualEntry()),
                  child: const Text(
                    'No barcode — enter details manually',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
