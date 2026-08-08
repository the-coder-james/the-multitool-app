import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/barcode.dart';
import '../data/currency.dart';
import '../data/grocery_category.dart';
import '../data/grocery_price_entry.dart';
import '../data/grocery_product.dart';
import '../data/grocery_repository.dart';
import '../theme/grocery_widgets.dart';
import 'confirm_item_sheet.dart';
import 'scanner_screen.dart';

enum _SourceFilter { any, manual, scanned }

/// Searchable, filterable list of every product ever added — entry point to
/// product detail (docs/sub-apps/GROCERY_TRACKER.md's Catalog screen). Each
/// row shows the product's name, SKU (barcode), image, and last-known price
/// (the most recent price-entry, not a fixed field — price varies by
/// store/time by design). Filters: category, has-photo, manual vs. scanned.
class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _searchController = TextEditingController();
  var _query = '';
  String? _categoryId; // null = all categories
  bool _hasPhotoOnly = false;
  var _source = _SourceFilter.any;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _filtersActive =>
      _categoryId != null || _hasPhotoOnly || _source != _SourceFilter.any;

  /// Adds a product straight to the catalog, without a list — same
  /// scan-or-manual entry as adding to a list, minus quantity/price (there
  /// is no trip to record a purchase against).
  ///
  /// Both entry points converge on the same resolution chain: barcode →
  /// catalog → public databases → blank form.
  Future<void> _addProduct(BuildContext context) async {
    final source = await GroceryAddItemSourceSheet.show(context);
    if (source == null || !context.mounted) return;

    final repo = ref.read(groceryRepositoryProvider);

    BarcodeResolution? resolved;
    if (source == GroceryAddItemSource.scan) {
      final scanResult = await Navigator.of(context).push<ScanResult>(
        MaterialPageRoute(builder: (context) => const ScannerScreen()),
      );
      if (scanResult == null || !context.mounted) return;

      final scanned =
          scanResult is ScanResultBarcode ? scanResult.barcode : null;
      if (scanned != null) {
        resolved = await repo.resolveBarcode(scanned);
        if (!context.mounted) return;
      }
    } else {
      // "Enter manually" still starts with the barcode: typing it in gets the
      // same catalog/API lookup a scan would, so details rarely need typing.
      // The dialog runs that lookup itself so it can show a spinner, and
      // stays open on a miss for a quick typo fix.
      final outcome = await GroceryBarcodePromptSheet.show<BarcodeResolution>(
        context,
        onSearch: (barcode) async {
          final resolution = await repo.resolveBarcode(barcode);
          if (resolution.isMiss && !resolution.rateLimited) return null;
          return resolution;
        },
        notFoundMessage:
            'Not in your catalog or the public databases. Check the digits '
            'and search again, or add it manually.',
        addManuallyLabel: 'Add manually',
      );
      if (outcome == null || !context.mounted) return;

      // Adding by hand keeps the typed barcode, so the next scan of it hits
      // the catalog instead of missing again.
      resolved = switch (outcome) {
        BarcodePromptFound(:final result) => result,
        BarcodePromptAddManually(:final barcode) =>
          BarcodeResolution(barcode: barcode),
      };
    }

    // Already in the catalog — open it instead of adding a duplicate.
    if (resolved?.product != null) {
      context.push('/apps/grocery/catalog/${resolved!.product!.id}');
      return;
    }

    final barcode = resolved?.barcode;
    final offHit = resolved?.offHit;

    final result = await showModalBottomSheet<ConfirmItemResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ConfirmItemSheet(
        offHit: offHit,
        barcode: barcode,
        catalogOnly: true,
      ),
    );
    if (result == null) return;

    final productId = await repo.createCatalogProduct(
      name: result.name,
      brand: result.brand,
      barcode: result.barcode ?? barcode,
      // Hotlink the OFF image rather than re-uploading it.
      imageUrl: offHit?.imageUrl,
      offSynced: offHit != null,
    );

    if (result.imageFile != null) {
      final imageUrl = await repo.uploadProductImage(
        productId: productId,
        file: result.imageFile!,
      );
      await repo.updateProduct(
        productId: productId,
        name: result.name,
        imageUrl: imageUrl,
      );
    }

    // Three awaits back — one of them a photo upload that can run for seconds
    // on mobile data — so this State may be gone by now, and `ref` would
    // belong to a disposed ConsumerState. The analyzer cannot catch this:
    // use_build_context_synchronously tracks BuildContext, not WidgetRef.
    //
    // The writes above have already committed server-side; skipping the
    // invalidation only means the next mount refetches, which it does anyway.
    if (!mounted) return;

    // Not just the catalog: this may have uploaded a photo and renamed the
    // product, and the detail screen for it is reachable from _addProduct
    // itself, so a cached row there would still show the old name and no photo.
    invalidateAfterProductWrite(ref);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(groceryCatalogProvider);
    final categories = ref.watch(groceryCategoriesProvider);
    final currencyCode = ref.watch(groceryCurrencyProvider);

    return Scaffold(
      appBar: GlassAppBar(
        title: const Text('Catalog'),
        actions: [
          GroceryIconButton(
            icon: CupertinoIcons.tag,
            onPressed: () => context.push('/apps/grocery/catalog/categories'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        // See lists_home_screen.dart: indexed-stack branches coexist, so the
        // default tag is not unique across the live tree.
        heroTag: 'grocery-catalog-fab',
        onPressed: () => _addProduct(context),
        tooltip: 'Add product',
        child: const Icon(CupertinoIcons.add),
      ),
      body: catalog.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) => Center(child: Text('Failed to load catalog: $error')),
        data: (entries) {
          var filtered = entries;
          if (_query.isNotEmpty) {
            // Match name, SKU or brand — typing/scanning a barcode should
            // find the product as directly as typing its name does.
            final query = _query.toLowerCase();
            // Also match the normalised query, so typing a 12-digit UPC-A
            // finds a product stored under its 13-digit GTIN.
            final normalizedQuery = normalizeBarcode(_query).toLowerCase();
            filtered = filtered.where((e) {
              final product = e.$1;
              final barcode = product.barcode?.toLowerCase();
              return product.name.toLowerCase().contains(query) ||
                  (barcode?.contains(query) ?? false) ||
                  (barcode?.contains(normalizedQuery) ?? false) ||
                  (product.brand?.toLowerCase().contains(query) ?? false);
            }).toList();
          }
          if (_categoryId != null) {
            filtered =
                filtered.where((e) => e.$1.categoryId == _categoryId).toList();
          }
          if (_hasPhotoOnly) {
            filtered = filtered.where((e) => e.$1.imageUrl != null).toList();
          }
          if (_source == _SourceFilter.manual) {
            filtered = filtered.where((e) => e.$1.barcode == null).toList();
          } else if (_source == _SourceFilter.scanned) {
            filtered = filtered.where((e) => e.$1.barcode != null).toList();
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: CupertinoSearchTextField(
                  controller: _searchController,
                  placeholder: 'Search name, SKU or brand',
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              _FilterBar(
                categories: categories.value ?? const [],
                categoryId: _categoryId,
                hasPhotoOnly: _hasPhotoOnly,
                source: _source,
                onCategoryChanged: (id) => setState(() => _categoryId = id),
                onHasPhotoChanged: (value) =>
                    setState(() => _hasPhotoOnly = value),
                onSourceChanged: (value) => setState(() => _source = value),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: entries.isEmpty
                    ? const Center(
                        child: Text('No products yet — scan or add an item first.'),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Text(
                              _filtersActive || _query.isNotEmpty
                                  ? 'No matches.'
                                  : 'No products yet.',
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.only(bottom: 16),
                            children: [
                              GroceryListSection(
                                children: [
                                  for (final entry in filtered)
                                    _CatalogTile(
                                      product: entry.$1,
                                      lastPrice: entry.$2,
                                      currencyCode: currencyCode,
                                    ),
                                ],
                              ),
                            ],
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.categories,
    required this.categoryId,
    required this.hasPhotoOnly,
    required this.source,
    required this.onCategoryChanged,
    required this.onHasPhotoChanged,
    required this.onSourceChanged,
  });

  final List<GroceryCategory> categories;
  final String? categoryId;
  final bool hasPhotoOnly;
  final _SourceFilter source;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<bool> onHasPhotoChanged;
  final ValueChanged<_SourceFilter> onSourceChanged;

  static const _allCategoriesId = '__all__';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (categories.isNotEmpty)
            GestureDetector(
              onTap: () async {
                final options = [
                  GroceryCategory(id: _allCategoriesId, name: 'All categories'),
                  ...categories,
                ];
                final current = options.firstWhere(
                  (c) => c.id == (categoryId ?? _allCategoriesId),
                  orElse: () => options.first,
                );
                final picked =
                    await GroceryActionSheetPicker.show<GroceryCategory>(
                  context,
                  title: 'Category',
                  items: options,
                  labelOf: (c) => c.name,
                  current: current,
                  isCurrent: (item, current) => item.id == current.id,
                );
                if (picked == null) return;
                onCategoryChanged(
                  picked.id == _allCategoriesId ? null : picked.id,
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      categories
                          .where((c) => c.id == categoryId)
                          .map((c) => c.name)
                          .firstOrNull ??
                          'All categories',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 4),
                    const Icon(CupertinoIcons.chevron_down, size: 16),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const Text('Has photo'),
                const SizedBox(width: 8),
                CupertinoSwitch(
                  value: hasPhotoOnly,
                  onChanged: onHasPhotoChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          CupertinoSlidingSegmentedControl<_SourceFilter>(
            groupValue: source,
            children: const {
              _SourceFilter.any: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text('Any'),
              ),
              _SourceFilter.manual: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text('Manual'),
              ),
              _SourceFilter.scanned: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text('Scanned'),
              ),
            },
            onValueChanged: (value) {
              if (value != null) onSourceChanged(value);
            },
          ),
        ],
      ),
    );
  }
}

class _CatalogTile extends StatelessWidget {
  const _CatalogTile({
    required this.product,
    required this.lastPrice,
    required this.currencyCode,
  });

  final GroceryProduct product;
  final GroceryPriceEntry? lastPrice;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return GroceryListRow(
      leading: product.imageUrl != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                product.imageUrl!,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) =>
                    const Icon(CupertinoIcons.bag),
              ),
            )
          : const Icon(CupertinoIcons.bag),
      title: Text(product.name),
      subtitle: Text(product.barcode ?? 'No SKU'),
      trailing: lastPrice != null
          ? Text(formatCurrency(lastPrice!.price, currencyCode))
          : null,
      onTap: () => context.push('/apps/grocery/catalog/${product.id}'),
    );
  }
}
