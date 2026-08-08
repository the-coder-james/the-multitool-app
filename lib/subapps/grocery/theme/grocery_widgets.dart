import 'package:flutter/cupertino.dart';

/// Cupertino-flavored convenience widgets shared across the Grocery
/// Tracker's screens, following the same wrapping precedent as
/// `GlassAppBar`/`GlassSurface` (`lib/core/theme/glass_surface.dart`) — every
/// screen uses these instead of hand-rolling Cupertino styling. See the
/// Cupertino-theming plan (docs/sub-apps/GROCERY_TRACKER.md) for the full
/// keep-vs-replace widget mapping this file exists to serve.

/// Renders each of [children] as its own floating rounded card with a
/// visible gap to the next — Apple's Reminders/Files list style, rather than
/// [CupertinoListSection.insetGrouped]'s one-continuous-card-with-hairline-
/// dividers look (the "Settings app" style, which reads as far too cramped
/// once a row's trailing content gets busy — see the "Fix the empty spaces"/
/// "no gaps between items" UI feedback this replaced). Card background
/// matches `CupertinoColors.secondarySystemGroupedBackground`, the same
/// surface `insetGrouped` itself used, so this is a spacing change only, not
/// a new visual identity.
class GroceryListSection extends StatelessWidget {
  const GroceryListSection({
    super.key,
    required this.children,
    this.header,
    this.margin,
  });

  final List<Widget> children;
  final Widget? header;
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
            GroceryCard(child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Wraps [CupertinoListTile] — the replacement for `Card(child: ListTile())`,
/// the dominant row pattern across almost every Grocery screen.
class GroceryListRow extends StatelessWidget {
  const GroceryListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.padding,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
      padding: padding,
    );
  }
}

/// A compact tappable row for dialog content — [CupertinoListTile] (used by
/// [GroceryListRow]) is sized for standalone list sections and overflows a
/// [CupertinoAlertDialog]'s limited content height when stacked with other
/// fields (e.g. `_NewListDialog`'s Date/Time rows alongside two text
/// fields). This is a lighter-weight substitute for that context only.
class GroceryDialogRow extends StatelessWidget {
  const GroceryDialogRow({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      onPressed: onTap,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              value,
              style: TextStyle(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A single rounded card — [GroceryListSection] wraps each of its rows in
/// one of these to get the floating-card-per-row look; also usable directly
/// for the rare case a screen wants one [GroceryListRow] without a full
/// section around it. Clips its child (including a wrapping [Dismissible]'s
/// swipe-reveal background) to the same rounded corners so a swipe-to-delete
/// reveal doesn't show square corners poking out of a rounded card.
class GroceryCard extends StatelessWidget {
  const GroceryCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        color: CupertinoColors.secondarySystemGroupedBackground
            .resolveFrom(context),
        child: child,
      ),
    );
  }
}

/// A labeled [CupertinoTextField] — Cupertino has no floating-label
/// decoration, so the label renders as plain text above the field, matching
/// the style `_NewListDialog`'s Date/Time rows already used.
class GroceryTextField extends StatelessWidget {
  const GroceryTextField({
    super.key,
    required this.label,
    this.controller,
    this.keyboardType,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
    this.placeholder,
    this.enabled = true,
    this.focusNode,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final String? placeholder;

  /// Greys out and blocks input without hiding the field — used where a
  /// toggle makes a field inapplicable (e.g. "No barcode" disabling SKU).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: enabled
                  ? null
                  : CupertinoColors.inactiveGray.resolveFrom(context),
            ),
          ),
        ),
        CupertinoTextField(
          key: Key('grocery_text_field_$label'),
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          autofocus: autofocus,
          enabled: enabled,
          onSubmitted: onSubmitted,
          onChanged: onChanged,
          placeholder: placeholder,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      ],
    );
  }
}

/// Standard text action — wraps [CupertinoButton]. Use inside plain layouts;
/// use [CupertinoDialogAction] directly inside dialogs instead.
class GroceryButton extends StatelessWidget {
  const GroceryButton({
    super.key,
    required this.onPressed,
    required this.child,
  }) : _tonal = false;

  const GroceryButton.tonal({
    super.key,
    required this.onPressed,
    required this.child,
  }) : _tonal = true;

  final VoidCallback? onPressed;
  final Widget child;
  final bool _tonal;

  @override
  Widget build(BuildContext context) {
    if (_tonal) {
      return CupertinoButton.filled(onPressed: onPressed, child: child);
    }
    return CupertinoButton(onPressed: onPressed, child: child);
  }
}

/// Icon-only action button — zero padding, 44×44 minimum hit target (HIG
/// minimum), replacing Material's `IconButton`.
class GroceryIconButton extends StatelessWidget {
  const GroceryIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: onPressed,
      child: Icon(icon, color: color),
    );
  }
}

/// Opens a [CupertinoActionSheet] with one option per item — the uniform
/// replacement for `DropdownButton`/`DropdownButtonFormField` (category
/// filter, category picker, timezone, currency, repeat-rule).
class GroceryActionSheetPicker {
  const GroceryActionSheetPicker._();

  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<T> items,
    required String Function(T item) labelOf,
    T? current,
    bool Function(T item, T current)? isCurrent,
    String cancelLabel = 'Cancel',
  }) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final item in items)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, item),
              isDefaultAction: current != null &&
                  (isCurrent?.call(item, current) ?? item == current),
              child: Text(labelOf(item)),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(cancelLabel),
        ),
      ),
    );
  }
}

enum GroceryImageSource { camera, gallery }

/// "Take Photo / Choose from Library" action sheet — replaces the two
/// duplicate `showModalBottomSheet` call sites (confirm sheet, edit-item
/// dialog).
class GroceryImageSourceSheet {
  const GroceryImageSourceSheet._();

  static Future<GroceryImageSource?> show(BuildContext context) {
    return showCupertinoModalPopup<GroceryImageSource>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(context, GroceryImageSource.camera),
            child: const Text('Take Photo'),
          ),
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.pop(context, GroceryImageSource.gallery),
            child: const Text('Choose from Library'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }
}

/// Full-height searchable picker over an already-fetched list of items —
/// used by "Choose from catalog" (list-detail's add-item flow) so the user
/// can reuse a known product instead of rescanning/re-entering it. Generic
/// over [T] so it isn't tied to `GroceryProduct` specifically.
class GroceryCatalogPickerSheet<T> extends StatefulWidget {
  const GroceryCatalogPickerSheet({
    super.key,
    required this.items,
    required this.labelOf,
    this.subtitleOf,
    this.title = 'Choose from catalog',
  });

  final List<T> items;
  final String Function(T item) labelOf;
  final String? Function(T item)? subtitleOf;
  final String title;

  static Future<T?> show<T>(
    BuildContext context, {
    required List<T> items,
    required String Function(T item) labelOf,
    String? Function(T item)? subtitleOf,
    String title = 'Choose from catalog',
  }) {
    return Navigator.of(context).push<T>(
      CupertinoPageRoute(
        builder: (context) => GroceryCatalogPickerSheet<T>(
          items: items,
          labelOf: labelOf,
          subtitleOf: subtitleOf,
          title: title,
        ),
      ),
    );
  }

  @override
  State<GroceryCatalogPickerSheet<T>> createState() =>
      _GroceryCatalogPickerSheetState<T>();
}

class _GroceryCatalogPickerSheetState<T>
    extends State<GroceryCatalogPickerSheet<T>> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items
            .where((item) => widget
                .labelOf(item)
                .toLowerCase()
                .contains(_query.toLowerCase()))
            .toList();

    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(widget.title)),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: CupertinoSearchTextField(
                placeholder: 'Search products',
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            Expanded(
              child: widget.items.isEmpty
                  ? const Center(child: Text('No products in catalog yet.'))
                  : filtered.isEmpty
                      ? const Center(child: Text('No matches.'))
                      : ListView(
                          padding: const EdgeInsets.only(bottom: 16),
                          children: [
                            GroceryListSection(
                              children: [
                                for (final item in filtered)
                                  GroceryListRow(
                                    title: Text(widget.labelOf(item)),
                                    subtitle:
                                        widget.subtitleOf?.call(item) != null
                                            ? Text(widget.subtitleOf!(item)!)
                                            : null,
                                    trailing: const Icon(
                                        CupertinoIcons.chevron_forward),
                                    onTap: () =>
                                        Navigator.of(context).pop(item),
                                  ),
                              ],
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

/// Opens a [CupertinoActionSheet] offering "Scan barcode" / "Enter manually"
/// — the two entry points for adding an item.
class GroceryAddItemSourceSheet {
  const GroceryAddItemSourceSheet._();

  /// [includeCatalogPicker] adds "Choose from catalog" — meaningful only when
  /// adding to a list, where picking an already-known product is a distinct
  /// action. On the Catalog screen itself it would be circular.
  static Future<GroceryAddItemSource?> show(
    BuildContext context, {
    bool includeCatalogPicker = false,
  }) {
    return showCupertinoModalPopup<GroceryAddItemSource>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add item'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.pop(context, GroceryAddItemSource.scan),
            child: const Text('Scan barcode'),
          ),
          CupertinoActionSheetAction(
            onPressed: () =>
                Navigator.pop(context, GroceryAddItemSource.manual),
            child: const Text('Enter manually'),
          ),
          if (includeCatalogPicker)
            CupertinoActionSheetAction(
              onPressed: () =>
                  Navigator.pop(context, GroceryAddItemSource.catalog),
              child: const Text('Choose from catalog'),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }
}

/// How the user chose to add an item. [manual] still starts from a barcode
/// prompt — typing the number gets the same lookup a scan would; [catalog]
/// picks an already-known product outright.
enum GroceryAddItemSource { scan, manual, catalog }

/// How the barcode prompt was closed.
///
/// Three outcomes, deliberately distinct — collapsing "cancel" and "add by
/// hand" into one would make Cancel do something, which it must never do.
sealed class BarcodePromptOutcome<T> {}

/// [onSearch] found something.
class BarcodePromptFound<T> extends BarcodePromptOutcome<T> {
  BarcodePromptFound(this.result);
  final T result;
}

/// Nothing matched and the user chose to add the item by hand anyway. Carries
/// the barcode they typed, so it still gets attached to the new product and
/// the next scan of it is a catalog hit.
class BarcodePromptAddManually<T> extends BarcodePromptOutcome<T> {
  BarcodePromptAddManually(this.barcode);
  final String barcode;
}

/// Prompts for a barcode typed by hand — the scanner's fallback when a code
/// won't scan (damaged label, glare, no camera).
///
/// The dialog performs the lookup itself via [onSearch] and stays open with a
/// spinner while it runs, rather than popping first and leaving the user on a
/// blank screen for the ~1s (up to three databases) a miss can take. It closes
/// only once there is something to show.
class GroceryBarcodePromptSheet {
  const GroceryBarcodePromptSheet._();

  /// [onSearch] resolves a normalised barcode to a result of type [T]; return
  /// null for "nothing found", which keeps the dialog open with an inline
  /// message so the user can correct a typo without starting over.
  ///
  /// On a miss the dialog also grows an explicit **"Add manually"** action
  /// ([BarcodePromptAddManually]) — the way to proceed without a match is a
  /// button the user presses on purpose, never a side effect of Cancel.
  ///
  /// Resolves to null when the user cancels, which always means "do nothing".
  static Future<BarcodePromptOutcome<T>?> show<T>(
    BuildContext context, {
    required Future<T?> Function(String barcode) onSearch,
    String notFoundMessage = 'No match found. Check the digits and try again.',
    String addManuallyLabel = 'Add manually',
  }) {
    return showCupertinoDialog<BarcodePromptOutcome<T>>(
      context: context,
      // The dialog owns an in-flight request; dismissing by tapping outside
      // would strand it.
      barrierDismissible: false,
      builder: (context) => _BarcodePromptDialog<T>(
        onSearch: onSearch,
        notFoundMessage: notFoundMessage,
        addManuallyLabel: addManuallyLabel,
      ),
    );
  }
}

class _BarcodePromptDialog<T> extends StatefulWidget {
  const _BarcodePromptDialog({
    required this.onSearch,
    required this.notFoundMessage,
    required this.addManuallyLabel,
  });

  final Future<T?> Function(String barcode) onSearch;
  final String notFoundMessage;
  final String addManuallyLabel;

  @override
  State<_BarcodePromptDialog<T>> createState() =>
      _BarcodePromptDialogState<T>();
}

class _BarcodePromptDialogState<T> extends State<_BarcodePromptDialog<T>> {
  final _controller = TextEditingController();
  var _searching = false;
  String? _message;

  /// The barcode whose search came back empty. Non-null only after a genuine
  /// miss — a failed lookup doesn't offer manual entry, since the product may
  /// well exist and a retry is the right move.
  String? _missedBarcode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final barcode = _controller.text.trim();
    if (barcode.isEmpty || _searching) return;

    setState(() {
      _searching = true;
      _message = null;
      _missedBarcode = null;
    });

    final T? result;
    try {
      result = await widget.onSearch(barcode);
    } catch (_) {
      // A lookup failure keeps the dialog open rather than throwing away
      // what the user typed.
      if (!mounted) return;
      setState(() {
        _searching = false;
        _message = 'Lookup failed. Try again.';
      });
      return;
    }

    if (!mounted) return;
    if (result == null) {
      setState(() {
        _searching = false;
        _message = widget.notFoundMessage;
        _missedBarcode = barcode;
      });
      return;
    }

    Navigator.pop(context, BarcodePromptFound<T>(result));
  }

  void _addManually() {
    final barcode = _missedBarcode;
    if (barcode == null) return;
    Navigator.pop(context, BarcodePromptAddManually<T>(barcode));
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Enter barcode'),
      content: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoTextField(
              controller: _controller,
              autofocus: true,
              enabled: !_searching,
              keyboardType: TextInputType.number,
              placeholder: 'SKU / barcode',
              onSubmitted: (_) => _search(),
            ),
            if (_searching) ...[
              const SizedBox(height: 16),
              const CupertinoActivityIndicator(),
              const SizedBox(height: 8),
              const Text('Searching…', style: TextStyle(fontSize: 13)),
            ] else if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: CupertinoColors.destructiveRed,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          // Cancelling mid-flight is allowed: the pending lookup is ignored
          // via the `mounted` checks above. Cancel always means "do nothing"
          // — proceeding without a match is the explicit action below.
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        // Only after a genuine miss: with no result to accept, adding by hand
        // becomes the sensible next step, so it gets its own button rather
        // than being smuggled into Cancel.
        if (_missedBarcode != null && !_searching)
          CupertinoDialogAction(
            onPressed: _addManually,
            child: Text(widget.addManuallyLabel),
          ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _searching ? null : _search,
          child: Text(_missedBarcode == null ? 'Search' : 'Search again'),
        ),
      ],
    );
  }
}

enum GroceryDatePickerMode { date, time }

/// Wraps [CupertinoDatePicker] (`.date` or `.time` mode) in a modal sheet
/// with a "Done" button — collapses the near-duplicate date/time picker
/// logic previously in `_NewListDialog` and `ReminderDialog`. Kept as two
/// separate pickers (current UX), not a combined `.dateAndTime` wheel.
class GroceryDatePickerSheet {
  const GroceryDatePickerSheet._();

  static Future<DateTime?> show(
    BuildContext context, {
    required GroceryDatePickerMode mode,
    required DateTime initial,
    DateTime? minimumDate,
  }) {
    var selected = initial;
    return showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) => Container(
        height: 300,
        color: CupertinoTheme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context, selected),
                    child: const Text('Done'),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: mode == GroceryDatePickerMode.date
                      ? CupertinoDatePickerMode.date
                      : CupertinoDatePickerMode.time,
                  initialDateTime: initial,
                  minimumDate: minimumDate,
                  onDateTimeChanged: (value) => selected = value,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
