import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/currency.dart';
import '../data/e2e_flags.dart';
import '../data/grocery_list.dart';
import '../data/grocery_list_item.dart';
import '../data/grocery_product.dart';
import '../data/grocery_repository.dart';
import '../theme/grocery_widgets.dart';
import 'confirm_item_sheet.dart';
import 'scanner_screen.dart';

/// Items with check-off, qty/price quick-edit, running total, "finish trip"
/// — see docs/sub-apps/GROCERY_TRACKER.md. The FAB opens a source picker:
/// scan (which is also the entry point for manual entry — barcode-less
/// items, damaged barcodes — via a button on the camera screen itself) or
/// choose from catalog (an already-known product, reused as-is).
class ListDetailScreen extends ConsumerWidget {
  const ListDetailScreen({super.key, required this.listId});

  final String listId;

  Future<void> _addItem(BuildContext context, WidgetRef ref) async {
    final source = await GroceryAddItemSourceSheet.show(
      context,
      includeCatalogPicker: true,
    );
    if (source == null || !context.mounted) return;
    switch (source) {
      case GroceryAddItemSource.scan:
        await _scanItem(context, ref);
      case GroceryAddItemSource.manual:
        await _enterItemBarcode(context, ref);
      case GroceryAddItemSource.catalog:
        await _addFromCatalog(context, ref);
    }
  }

  /// "Enter manually" for a list: prompt for the barcode, then hand off to
  /// exactly the same resolution a scan gets. Typing the number is far less
  /// work than typing name/brand/photo, so this is the barcode-first path —
  /// the scanner's own "No barcode" button covers items that have none.
  ///
  /// The prompt runs the lookup itself so it can show a spinner; it stays
  /// open on a miss, offering an explicit "Add manually" button; Cancel
  /// always means "do nothing".
  Future<void> _enterItemBarcode(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(groceryRepositoryProvider);

    final outcome = await GroceryBarcodePromptSheet.show<BarcodeResolution>(
      context,
      onSearch: (barcode) async {
        final resolution = await repo.resolveBarcode(barcode);
        // A miss keeps the dialog open, but a rate-limited lookup is not a
        // miss — fall through so the user can still enter details by hand.
        if (resolution.isMiss && !resolution.rateLimited) return null;
        return resolution;
      },
      notFoundMessage:
          'Not in your catalog or the public databases. Check the digits '
          'and search again, or add it manually.',
      addManuallyLabel: 'Add manually',
    );
    if (outcome == null || !context.mounted) return;

    // Adding by hand still keeps the barcode, so the next scan of it is a
    // catalog hit rather than another miss.
    final resolution = switch (outcome) {
      BarcodePromptFound(:final result) => result,
      BarcodePromptAddManually(:final barcode) =>
        BarcodeResolution(barcode: barcode),
    };
    await _addResolved(context, ref, resolution);
  }

  /// Adding or editing an item writes beyond `grocery_list_items`: a new
  /// product lands in the catalog, and a priced item writes a `purchase`
  /// price-entry that Analytics sums.
  ///
  /// Delegates to the shared helper so this screen and every other write site
  /// refresh the same set — see [invalidateAfterProductWrite].
  void _invalidateAfterItemWrite(WidgetRef ref) =>
      invalidateAfterProductWrite(ref, listId: listId);

  Future<void> _scanItem(BuildContext context, WidgetRef ref) async {
    final scanResult = await Navigator.of(context).push<ScanResult>(
      MaterialPageRoute(builder: (context) => const ScannerScreen()),
    );
    if (scanResult == null || !context.mounted) return;

    // A typed barcode arrives as ScanResultBarcode too, so both are resolved
    // identically; ScanResultManualEntry means "this item has no barcode".
    final barcode = scanResult is ScanResultBarcode ? scanResult.barcode : null;
    await _resolveAndAdd(context, ref, barcode);
  }

  /// Resolves a scanned barcode, then adds. The typed-barcode path resolves
  /// inside its own dialog (so it can show a spinner) and calls
  /// [_addResolved] directly.
  Future<void> _resolveAndAdd(
    BuildContext context,
    WidgetRef ref,
    String? barcode,
  ) async {
    // No barcode at all ("No barcode — enter details manually"): nothing to
    // look up, straight to a blank confirm sheet.
    if (barcode == null) {
      await _addResolved(context, ref, null);
      return;
    }

    // Catalog first, then the public databases — a throttled or missing
    // lookup just means the user types the details themselves.
    final resolved =
        await ref.read(groceryRepositoryProvider).resolveBarcode(barcode);
    if (!context.mounted) return;
    await _addResolved(context, ref, resolved);
  }

  /// Shared tail of every add path: confirm the (possibly prefilled) details,
  /// then write the product and the list item.
  Future<void> _addResolved(
    BuildContext context,
    WidgetRef ref,
    BarcodeResolution? resolution,
  ) async {
    final repo = ref.read(groceryRepositoryProvider);
    final barcode = resolution?.barcode;
    final existingProduct = resolution?.product;
    final offHit = resolution?.offHit;

    final result = await showModalBottomSheet<ConfirmItemResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ConfirmItemSheet(
        existingProduct: existingProduct,
        offHit: offHit,
        barcode: barcode,
      ),
    );
    if (result == null) return;

    // Prefer the SKU the user confirmed over the raw scan: a scan miss lets
    // them correct a misread barcode, and manual entry now supplies one where
    // there was none (unless they ticked "No barcode").
    final sku = result.barcode ?? barcode;

    final productId = existingProduct?.id ??
        (sku == null
            ? await repo.createManualProduct(
                name: result.name,
                brand: result.brand,
                imageUrl: offHit?.imageUrl,
              )
            : await repo.upsertScannedProduct(
                barcode: sku,
                name: result.name,
                brand: result.brand,
                imageUrl: offHit?.imageUrl,
                offSynced: offHit != null,
              ));

    // A user-picked photo overrides any OFF image — uploaded after product
    // resolution since the storage path is keyed by product id.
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

    await repo.addItem(
      listId: listId,
      productId: productId,
      quantity: result.quantity,
      price: result.price,
    );
    _invalidateAfterItemWrite(ref);
  }

  /// "Add via catalog": picks an already-known product instead of
  /// scanning/entering it fresh, then reuses [ConfirmItemSheet] (already
  /// built to prefill from an `existingProduct`) for this trip's
  /// quantity/price.
  Future<void> _addFromCatalog(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(groceryRepositoryProvider);
    final catalog = await ref.read(groceryCatalogProvider.future);
    if (!context.mounted) return;
    if (catalog.isEmpty) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Catalog is empty'),
          content: const Text('Scan or manually add an item first.'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final picked = await GroceryCatalogPickerSheet.show<GroceryProduct>(
      context,
      items: [for (final entry in catalog) entry.$1],
      labelOf: (product) => product.name,
      subtitleOf: (product) => product.brand,
    );
    if (picked == null || !context.mounted) return;

    final result = await showModalBottomSheet<ConfirmItemResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) => ConfirmItemSheet(existingProduct: picked),
    );
    if (result == null) return;

    if (result.imageFile != null) {
      final imageUrl = await repo.uploadProductImage(
        productId: picked.id,
        file: result.imageFile!,
      );
      await repo.updateProduct(
        productId: picked.id,
        name: result.name,
        imageUrl: imageUrl,
      );
    }

    await repo.addItem(
      listId: listId,
      productId: picked.id,
      quantity: result.quantity,
      price: result.price,
    );
    _invalidateAfterItemWrite(ref);
  }

  Future<void> _editItem(
    BuildContext context,
    WidgetRef ref,
    GroceryListItem item,
  ) async {
    final result = await showCupertinoDialog<EditItemResult>(
      context: context,
      builder: (context) => _EditItemDialog(item: item),
    );
    if (result == null) return;

    final repo = ref.read(groceryRepositoryProvider);

    String? imageUrl;
    if (result.imageFile != null) {
      imageUrl = await repo.uploadProductImage(
        productId: item.product.id,
        file: result.imageFile!,
      );
    }
    if (result.name != item.product.name || imageUrl != null) {
      await repo.updateProduct(
        productId: item.product.id,
        name: result.name,
        imageUrl: imageUrl,
      );
    }

    await repo.updateItem(
      itemId: item.id,
      productId: item.product.id,
      quantity: result.quantity,
      price: result.price,
    );
    _invalidateAfterItemWrite(ref);
  }

  Future<void> _finishTrip(BuildContext context, WidgetRef ref) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Finish trip?'),
        content: const Text('This archives the list.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, true),
            isDefaultAction: true,
            child: const Text('Finish'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(groceryRepositoryProvider).finishTrip(listId);
    ref.invalidate(groceryListsProvider);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(groceryListItemsProvider(listId));
    final currencyCode = ref.watch(groceryCurrencyProvider);

    return Scaffold(
      appBar: GlassAppBar(
        title: _ListTitle(listId: listId),
        actions: [
          GroceryIconButton(
            icon: CupertinoIcons.check_mark_circled,
            onPressed: () => _finishTrip(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        // Pushed over ListsHomeScreen, which keeps its own FAB mounted during
        // the transition — both are in the tree at once while it animates.
        heroTag: 'grocery-list-detail-fab',
        onPressed: () => _addItem(context, ref),
        tooltip: 'Add item',
        child: const Icon(CupertinoIcons.add),
      ),
      body: items.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) => Center(child: Text('Failed to load items: $error')),
        data: (items) {
          final total = items.fold<double>(0, (sum, i) => sum + i.subtotal);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: GlassSurface(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          formatCurrency(total, currencyCode),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Text('No items yet — tap the scan icon to add one.'),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          GroceryListSection(
                            margin: EdgeInsets.zero,
                            children: [
                              for (final item in items)
                                _ItemTile(
                                  item: item,
                                  currencyCode: currencyCode,
                                  onToggle: (checked) => ref
                                      .read(groceryRepositoryProvider)
                                      .setChecked(item.id, checked)
                                      .then((_) => ref.invalidate(
                                            groceryListItemsProvider(listId),
                                          )),
                                  onTap: () => _editItem(context, ref, item),
                                  // Price entries survive their item
                                  // (`list_item_id` is `on delete set null`),
                                  // so the spend stays but loses its store
                                  // attribution — Analytics must re-read.
                                  onDismiss: () => ref
                                      .read(groceryRepositoryProvider)
                                      .removeItem(item.id)
                                      .then((_) => _invalidateAfterItemWrite(ref)),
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

/// App-bar title: the list's own name over its planned date/time, rather
/// than the constant "List". The date sits underneath in a smaller, muted
/// style so the name stays the thing you read first.
///
/// Falls back to "List" while loading or if the row can't be read — the
/// header must never block the items that are already on screen.
class _ListTitle extends ConsumerWidget {
  const _ListTitle({required this.listId});

  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(groceryListProvider(listId));
    final theme = Theme.of(context);

    return list.when(
      loading: () => const Text('List'),
      error: (_, _) => const Text('List'),
      data: (list) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            list.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.appBarTheme.titleTextStyle ??
                theme.textTheme.titleLarge,
          ),
          Text(
            formatListDateTime(list.listDate),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Result of [_EditItemDialog]: every editable field, including the
/// product's own name/photo — "make sure all fields are still editable"
/// covers the catalog product, not just the per-trip quantity/price.
class EditItemResult {
  EditItemResult({
    required this.name,
    required this.quantity,
    required this.price,
    required this.imageFile,
  });

  final String name;
  final double quantity;
  final double price;
  final File? imageFile;
}

class _EditItemDialog extends StatefulWidget {
  const _EditItemDialog({required this.item});

  final GroceryListItem item;

  @override
  State<_EditItemDialog> createState() => _EditItemDialogState();
}

class _EditItemDialogState extends State<_EditItemDialog> {
  late final _nameController =
      TextEditingController(text: widget.item.product.name);
  late final _qtyController =
      TextEditingController(text: widget.item.quantity.toString());
  late final _priceController =
      TextEditingController(text: widget.item.price?.toString() ?? '');
  File? _imageFile;
  var _priceError = false;

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (skipPermissionPromptsForE2e) return;
    final source = await GroceryImageSourceSheet.show(context);
    if (source == null) return;

    final picked = await ImagePicker().pickImage(
      source: source == GroceryImageSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() => _imageFile = File(picked.path));
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final qty = double.tryParse(_qtyController.text.trim());
    if (qty == null) return;
    final price = double.tryParse(_priceController.text.trim());
    if (price == null) {
      setState(() => _priceError = true);
      return;
    }
    Navigator.pop(
      context,
      EditItemResult(
        name: name,
        quantity: qty,
        price: price,
        imageFile: _imageFile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existingImageUrl = widget.item.product.imageUrl;

    return CupertinoAlertDialog(
      title: const Text('Edit item'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _pickImage,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _imageFile != null
                  ? Image.file(_imageFile!, height: 100, width: 100, fit: BoxFit.cover)
                  : existingImageUrl != null
                      ? Image.network(
                          existingImageUrl,
                          height: 100,
                          width: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) => _imagePlaceholder(context),
                        )
                      : _imagePlaceholder(context),
            ),
          ),
          const SizedBox(height: 12),
          GroceryTextField(label: 'Item name', controller: _nameController),
          const SizedBox(height: 8),
          GroceryTextField(
            label: 'Quantity',
            controller: _qtyController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 8),
          GroceryTextField(
            label: 'Price paid',
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_priceError) setState(() => _priceError = false);
            },
          ),
          if (_priceError)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Price is required',
                style: TextStyle(
                  color: CupertinoColors.destructiveRed,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          onPressed: _submit,
          isDefaultAction: true,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _imagePlaceholder(BuildContext context) => Container(
        height: 100,
        width: 100,
        color: CupertinoColors.systemGrey5.resolveFrom(context),
        child: const Icon(CupertinoIcons.photo_camera),
      );
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.currencyCode,
    required this.onToggle,
    required this.onTap,
    required this.onDismiss,
  });

  final GroceryListItem item;
  final String currencyCode;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: CupertinoColors.destructiveRed,
        child: const Icon(CupertinoIcons.delete, color: CupertinoColors.white),
      ),
      child: GroceryListRow(
        leading: CupertinoCheckbox(
          value: item.checked,
          onChanged: (value) => onToggle(value ?? false),
        ),
        title: Text(
          item.product.name,
          style: item.checked
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Text(
          'Qty ${item.quantity.toStringAsFixed(item.quantity == item.quantity.roundToDouble() ? 0 : 2)}'
          '${item.price != null ? ' · ${formatCurrency(item.price!, currencyCode)} each' : ''}',
        ),
        trailing: item.price != null
            ? Text(formatCurrency(item.subtotal, currencyCode))
            : null,
        onTap: onTap,
      ),
    );
  }
}
