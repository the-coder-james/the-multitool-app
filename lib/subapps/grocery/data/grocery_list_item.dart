import 'grocery_product.dart';

/// A `grocery_list_items` row joined with its `grocery_products` catalog
/// entry, for display on the list-detail screen.
class GroceryListItem {
  GroceryListItem({
    required this.id,
    required this.quantity,
    required this.price,
    required this.checked,
    required this.product,
  });

  factory GroceryListItem.fromRow(Map<String, dynamic> row) => GroceryListItem(
        id: row['id'] as String,
        quantity: (row['quantity'] as num).toDouble(),
        price: (row['price'] as num?)?.toDouble(),
        checked: row['checked'] as bool,
        product: GroceryProduct.fromRow(
          row['grocery_products'] as Map<String, dynamic>,
        ),
      );

  final String id;
  final double quantity;
  final double? price;
  final bool checked;
  final GroceryProduct product;

  double get subtotal => (price ?? 0) * quantity;
}
