import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/glass_surface.dart';
import '../data/grocery_category.dart';
import '../data/grocery_repository.dart';
import '../theme/grocery_widgets.dart';

/// Create/rename/delete product categories — reached from Catalog's app bar.
/// Deleting a category leaves its products uncategorized, never deletes them
/// (docs/sub-apps/GROCERY_TRACKER.md).
class ManageCategoriesScreen extends ConsumerWidget {
  const ManageCategoriesScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = await _promptName(context, title: 'New category');
    if (name == null || name.isEmpty) return;
    await ref.read(groceryRepositoryProvider).createCategory(name);
    ref.invalidate(groceryCategoriesProvider);
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    GroceryCategory category,
  ) async {
    final name = await _promptName(
      context,
      title: 'Rename category',
      initialValue: category.name,
    );
    if (name == null || name.isEmpty || name == category.name) return;
    await ref.read(groceryRepositoryProvider).renameCategory(category.id, name);
    ref.invalidate(groceryCategoriesProvider);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    GroceryCategory category,
  ) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          '"${category.name}" will be removed. Products in this category '
          'become uncategorized — they are not deleted.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, true),
            isDestructiveAction: true,
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(groceryRepositoryProvider).deleteCategory(category.id);
    // Deleting a category nulls grocery_products.category_id server-side, so
    // every provider holding a product row is stale — not just the category
    // list. Without this the Catalog keeps filtering on the dead id.
    invalidateAfterCategoryWrite(ref);
  }

  Future<String?> _promptName(
    BuildContext context, {
    required String title,
    String? initialValue,
  }) {
    final controller = TextEditingController(text: initialValue);
    return showCupertinoDialog<String>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Name',
            onSubmitted: (value) => Navigator.pop(context, value.trim()),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            isDefaultAction: true,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(groceryCategoriesProvider);

    return Scaffold(
      appBar: GlassAppBar(title: const Text('Manage categories')),
      floatingActionButton: FloatingActionButton(
        // Pushed over CatalogScreen and its FAB — see list_detail_screen.dart.
        heroTag: 'grocery-categories-fab',
        onPressed: () => _create(context, ref),
        child: const Icon(CupertinoIcons.add),
      ),
      body: categories.when(
        loading: () => const Center(child: CupertinoActivityIndicator()),
        error: (error, _) =>
            Center(child: Text('Failed to load categories: $error')),
        data: (categories) => categories.isEmpty
            ? const Center(
                child: Text('No categories yet — tap + to create one.'),
              )
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                children: [
                  GroceryListSection(
                    children: [
                      for (final category in categories)
                        GroceryListRow(
                          title: Text(category.name),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GroceryIconButton(
                                icon: CupertinoIcons.pencil,
                                onPressed: () =>
                                    _rename(context, ref, category),
                              ),
                              const SizedBox(width: 4),
                              GroceryIconButton(
                                icon: CupertinoIcons.delete,
                                onPressed: () =>
                                    _delete(context, ref, category),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
