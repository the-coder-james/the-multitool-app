/// A user-created, named product category (`grocery_categories`,
/// docs/DATA_MODEL.md) — created/renamed/deleted from Catalog's "Manage
/// categories" screen, assigned to products via `grocery_products.category_id`.
class GroceryCategory {
  GroceryCategory({required this.id, required this.name});

  factory GroceryCategory.fromRow(Map<String, dynamic> row) => GroceryCategory(
        id: row['id'] as String,
        name: row['name'] as String,
      );

  final String id;
  final String name;
}
