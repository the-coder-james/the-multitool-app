import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/barcode.dart';
import '../data/e2e_flags.dart';
import '../data/grocery_product.dart';
import '../data/open_food_facts_client.dart';
import '../theme/grocery_widgets.dart';

/// Result of the confirm sheet: user-edited fields ready to resolve into a
/// catalog product and add to the list. [imageFile] is set only when the
/// user picked/took their own photo — it takes priority over any OFF image
/// once uploaded (see ListDetailScreen._scanItem).
class ConfirmItemResult {
  ConfirmItemResult({
    required this.name,
    required this.brand,
    required this.quantity,
    required this.price,
    required this.imageFile,
    required this.barcode,
  });

  final String name;
  final String? brand;
  final double quantity;

  /// Null only for a catalog-only add, where no purchase happened. Every
  /// list path still requires it.
  final double? price;
  final File? imageFile;

  /// The SKU to store, or null when the user marked the item as having no
  /// barcode (loose produce, repacks, palengke goods).
  final String? barcode;
}

/// Post-scan confirm sheet: editable name/brand/qty/price, add to list — the
/// "scan → confirm → priced item" flow in docs/sub-apps/GROCERY_TRACKER.md.
/// Prefilled from an OFF hit when [offHit] is given, from an existing catalog
/// entry when [existingProduct] is given (already-known barcode), or blank
/// for manual entry (OFF miss, [barcode] still attached for next time).
///
/// Kept as a Material `showModalBottomSheet` (mechanics only) since it's a
/// multi-field scrollable form, the wrong shape for a `CupertinoActionSheet`
/// — only its contents are restyled with Cupertino widgets.
class ConfirmItemSheet extends StatefulWidget {
  const ConfirmItemSheet({
    super.key,
    this.offHit,
    this.existingProduct,
    this.barcode,
    this.catalogOnly = false,
  });

  final OffProduct? offHit;
  final GroceryProduct? existingProduct;
  final String? barcode;

  /// Adding straight to the Catalog rather than to a list. There is no trip
  /// to price or count against, so quantity and price are hidden and price
  /// stops being required — the ledger stays a record of actual purchases.
  final bool catalogOnly;

  @override
  State<ConfirmItemSheet> createState() => _ConfirmItemSheetState();
}

class _ConfirmItemSheetState extends State<ConfirmItemSheet> {
  late final _nameController = TextEditingController(
    text: widget.existingProduct?.name ?? widget.offHit?.name ?? '',
  );
  late final _brandController = TextEditingController(
    text: widget.existingProduct?.brand ?? widget.offHit?.brand ?? '',
  );
  final _qtyController = TextEditingController(text: '1');
  final _priceController = TextEditingController();
  late final _skuController = TextEditingController(
    text: widget.existingProduct?.barcode ?? widget.barcode ?? '',
  );
  File? _imageFile;
  var _priceError = false;
  var _skuError = false;

  /// Set when the user declares the item has no barcode, which is the only
  /// way past the required SKU field. Pre-checked for an already-saved
  /// product that has no barcode, so editing it doesn't demand one.
  late var _noBarcode = widget.existingProduct != null &&
      widget.existingProduct!.barcode == null &&
      widget.barcode == null;

  String? get _existingImageUrl =>
      widget.existingProduct?.imageUrl ?? widget.offHit?.imageUrl;

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    _skuController.dispose();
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

    final sku = _skuController.text.trim();
    final price = double.tryParse(_priceController.text.trim());

    // Validate both before returning, so a form missing SKU *and* price shows
    // both errors at once rather than one per attempt.
    final skuMissing = !_noBarcode && sku.isEmpty;
    final priceMissing = !widget.catalogOnly && price == null;
    if (skuMissing || priceMissing) {
      setState(() {
        _skuError = skuMissing;
        _priceError = priceMissing;
      });
      return;
    }

    Navigator.pop(
      context,
      ConfirmItemResult(
        name: name,
        brand: _brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim(),
        quantity: double.tryParse(_qtyController.text.trim()) ?? 1,
        price: widget.catalogOnly ? null : price,
        imageFile: _imageFile,
        // Normalise a hand-typed SKU: the digits printed under the bars are
        // usually the 12-digit UPC-A, which must not create a second catalog
        // row alongside the same product's 13-digit EAN-13.
        barcode: _noBarcode || sku.isEmpty ? null : normalizeBarcode(sku),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _imageFile != null
                    ? Image.file(_imageFile!, height: 120, fit: BoxFit.contain)
                    : _existingImageUrl != null
                        ? Image.network(
                            _existingImageUrl!,
                            height: 120,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stack) =>
                                _imagePlaceholder(context),
                          )
                        : _imagePlaceholder(context),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.existingProduct != null
                ? 'Known product'
                : widget.offHit != null
                    // Names whichever database answered — food, beauty or
                    // products — rather than always crediting Open Food Facts.
                    ? 'Found on ${widget.offHit!.source ?? 'Open Food Facts'}'
                    : 'Not found — enter details',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          GroceryTextField(
            label: 'Item name',
            controller: _nameController,
            autofocus: widget.offHit == null && widget.existingProduct == null,
          ),
          const SizedBox(height: 8),
          GroceryTextField(
            label: 'Brand (optional)',
            controller: _brandController,
          ),
          const SizedBox(height: 8),
          GroceryTextField(
            label: 'SKU / barcode',
            controller: _skuController,
            enabled: !_noBarcode,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_skuError) setState(() => _skuError = false);
            },
          ),
          if (_skuError)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'SKU is required — or tick "No barcode" below',
                style: TextStyle(
                  color: CupertinoColors.destructiveRed,
                  fontSize: 12,
                ),
              ),
            ),
          // The escape hatch: plenty of real grocery items (loose produce,
          // repacks, palengke goods) simply have no barcode to enter.
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                const Expanded(child: Text('No barcode')),
                CupertinoSwitch(
                  value: _noBarcode,
                  onChanged: (value) => setState(() {
                    _noBarcode = value;
                    if (value) _skuError = false;
                  }),
                ),
              ],
            ),
          ),
          if (!widget.catalogOnly) ...[
            const SizedBox(height: 8),
            GroceryTextField(
              label: 'Quantity',
              controller: _qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            GroceryTextField(
              label: 'Price',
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GroceryButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GroceryButton.tonal(
                  onPressed: _submit,
                  child: Text(
                    widget.catalogOnly ? 'Add to catalog' : 'Add to list',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(BuildContext context) => Container(
        height: 120,
        width: 120,
        decoration: BoxDecoration(
          color: CupertinoColors.systemGrey5.resolveFrom(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(CupertinoIcons.photo_camera),
      );
}
