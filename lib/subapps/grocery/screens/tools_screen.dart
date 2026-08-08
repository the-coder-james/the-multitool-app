import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/barcode.dart';
import '../data/grocery_product.dart';
import '../data/grocery_repository.dart';
import '../data/open_food_facts_client.dart';
import '../theme/grocery_widgets.dart';

/// Grocery-side utilities that aren't tied to a list: a running-total
/// calculator for the aisle, and a barcode lookup that answers "what is this
/// and do I already own it?" without adding anything.
///
/// Nav bar's **Tools** tab.
class ToolsScreen extends ConsumerStatefulWidget {
  const ToolsScreen({super.key});

  @override
  ConsumerState<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends ConsumerState<ToolsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GlassAppBar(title: Text('Tools')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: const [
          _CalculatorCard(),
          SizedBox(height: 8),
          _ProductSearchCard(),
        ],
      ),
    );
  }
}

/// A tape-style adding machine rather than a general calculator: the job in
/// an aisle is "what does my basket come to so far", so entries accumulate
/// into a visible running list you can correct, not a single expression.
class _CalculatorCard extends StatefulWidget {
  const _CalculatorCard();

  @override
  State<_CalculatorCard> createState() => _CalculatorCardState();
}

class _CalculatorCardState extends State<_CalculatorCard> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  final _entries = <double>[];
  var _error = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  double get _total => _entries.fold(0, (sum, value) => sum + value);

  void _add() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    // Accept "2*45" / "2x45" as a quantity shorthand — the one bit of real
    // arithmetic an aisle actually needs. Anything else must be a plain
    // number; no expression parser, no new dependency.
    final value = _parse(raw);
    if (value == null) {
      setState(() => _error = true);
      return;
    }

    setState(() {
      _entries.add(value);
      _error = false;
      _controller.clear();
    });
    _focus.requestFocus();
  }

  /// Parses one basket entry — a price, or `3x25` quantity shorthand.
  ///
  /// Returns null for anything that isn't a plausible shelf price, which the
  /// caller renders as the inline error. Two rejections are less obvious than
  /// they look:
  ///
  /// - **Scientific notation.** `double.tryParse('1e3')` is 1000.0, so a
  ///   fat-fingered `1` silently adds ₱1,000 — and the tape renders it as a
  ///   plain `1000.00`, with nothing to suggest a typo.
  /// - **Negatives.** This is a running sum of prices ("what does my basket
  ///   come to"), not a ledger; a negative entry quietly subtracts from the
  ///   total and no shelf price is below zero anyway.
  static double? _parse(String raw) {
    // Reject before parsing: `e` never appears in a price, and catching it
    // here also covers the `3xe2` shorthand case in one place.
    if (raw.contains(RegExp('[eE]'))) return null;

    final normalized = raw.replaceAll('×', '*').replaceAll('x', '*');
    final parts = normalized.split('*');

    final double? value;
    if (parts.length == 2) {
      final left = double.tryParse(parts[0].trim());
      final right = double.tryParse(parts[1].trim());
      if (left == null || right == null) return null;
      value = left * right;
    } else {
      value = double.tryParse(normalized);
    }

    if (value == null || value.isNaN || value.isInfinite) return null;
    return value < 0 ? null : value;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Running total', style: theme.textTheme.titleSmall),
                Text(
                  _total.toStringAsFixed(2),
                  style: theme.textTheme.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GroceryTextField(
                    label: 'Add amount',
                    controller: _controller,
                    focusNode: _focus,
                    placeholder: 'e.g. 49.75 or 3x25',
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onSubmitted: (_) => _add(),
                    onChanged: (_) {
                      if (_error) setState(() => _error = false);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: GroceryButton.tonal(
                    onPressed: _add,
                    child: const Text('Add'),
                  ),
                ),
              ],
            ),
            if (_error)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  "Enter a number, or a quantity like 3x25",
                  style: TextStyle(
                    color: CupertinoColors.destructiveRed,
                    fontSize: 12,
                  ),
                ),
              ),
            if (_entries.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (var i = 0; i < _entries.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${i + 1}.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      Text(_entries[i].toStringAsFixed(2)),
                      GroceryIconButton(
                        icon: CupertinoIcons.minus_circle,
                        onPressed: () => setState(() => _entries.removeAt(i)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              GroceryButton(
                onPressed: () => setState(_entries.clear),
                child: const Text('Clear'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Barcode lookup with no side effects: checks your own catalog first, then
/// the Open Food Facts family. Answers "what is this?" and "do I already have
/// it?" without creating anything.
class _ProductSearchCard extends ConsumerStatefulWidget {
  const _ProductSearchCard();

  @override
  ConsumerState<_ProductSearchCard> createState() => _ProductSearchCardState();
}

class _ProductSearchCardState extends ConsumerState<_ProductSearchCard> {
  final _controller = TextEditingController();
  var _searching = false;
  var _searched = false;
  var _rateLimited = false;
  GroceryProduct? _owned;
  OffProduct? _remote;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    // Normalise so typing a 12-digit UPC-A finds a product the catalog holds
    // under its 13-digit GTIN.
    final sku = normalizeBarcode(_controller.text.trim());
    if (sku.isEmpty) return;

    setState(() {
      _searching = true;
      _searched = false;
      _rateLimited = false;
      _owned = null;
      _remote = null;
    });

    final repo = ref.read(groceryRepositoryProvider);
    final owned = await repo.findProductByBarcode(sku);

    OffProduct? remote;
    var limited = false;
    if (owned == null) {
      // Skip the network entirely when it's already in the catalog — that
      // answer is both faster and more useful than the public one.
      try {
        remote = await repo.lookupOff(sku);
      } on OffRateLimited {
        limited = true;
      }
    }

    if (!mounted) return;
    setState(() {
      _searching = false;
      _searched = true;
      _rateLimited = limited;
      _owned = owned;
      _remote = remote;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassSurface(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Look up a barcode', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            GroceryTextField(
              label: 'SKU / barcode',
              controller: _controller,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 12),
            GroceryButton.tonal(
              onPressed: _searching ? null : _search,
              child: _searching
                  ? const CupertinoActivityIndicator()
                  : const Text('Search'),
            ),
            if (_searched) ...[
              const SizedBox(height: 16),
              if (_owned != null)
                _ResultTile(
                  title: _owned!.name,
                  subtitle: _owned!.brand,
                  imageUrl: _owned!.imageUrl,
                  badge: 'In your catalog',
                  onTap: () =>
                      context.push('/apps/grocery/catalog/${_owned!.id}'),
                )
              else if (_remote != null)
                _ResultTile(
                  title: _remote!.name ?? 'Unnamed product',
                  subtitle: _remote!.brand,
                  imageUrl: _remote!.imageUrl,
                  badge: _remote!.source,
                )
              else if (_rateLimited)
                const Text(
                  'Too many lookups just now — wait a minute and try again.',
                )
              else
                const Text(
                  'No match — not in your catalog or the public databases.',
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.badge,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? badge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GroceryListRow(
      leading: imageUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                imageUrl!,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) =>
                    const Icon(CupertinoIcons.bag),
              ),
            )
          : const Icon(CupertinoIcons.bag),
      title: Text(title),
      subtitle: Text(
        [
          if (subtitle != null && subtitle!.isNotEmpty) subtitle!,
          ?badge,
        ].join(' · '),
        style: theme.textTheme.bodySmall,
      ),
      trailing: onTap == null ? null : const Icon(CupertinoIcons.chevron_right),
      onTap: onTap,
    );
  }
}
