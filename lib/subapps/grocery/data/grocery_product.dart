/// A catalog entry, per `grocery_products` (docs/DATA_MODEL.md). One row per
/// distinct item — permanent cache of Open Food Facts lookups or manual entry.
class GroceryProduct {
  GroceryProduct({
    required this.id,
    required this.name,
    required this.brand,
    required this.unit,
    required this.barcode,
    required this.imageUrl,
    required this.offSynced,
    required this.categoryId,
  });

  factory GroceryProduct.fromRow(Map<String, dynamic> row) => GroceryProduct(
        id: row['id'] as String,
        name: row['name'] as String,
        brand: row['brand'] as String?,
        unit: row['unit'] as String?,
        barcode: row['barcode'] as String?,
        imageUrl: row['image_url'] as String?,
        offSynced: row['off_synced'] as bool? ?? false,
        categoryId: row['category_id'] as String?,
      );

  final String id;
  final String name;
  final String? brand;
  final String? unit;
  final String? barcode;
  final String? imageUrl;
  final bool offSynced;
  final String? categoryId;
}
