/// Turns drift result rows into the PostgREST-shaped maps the model classes'
/// `fromRow` factories parse.
///
/// Why this exists rather than rewriting the models: `GroceryProduct.fromRow`
/// and its five siblings are consumed by every Grocery/Wi-Fi screen and a large
/// part of the test suite. Keeping their input shape stable means the move off
/// Supabase is contained to the repositories — no screen and no model changes.
///
/// The mapping is written by hand, one function per table, rather than derived
/// from drift's `toJson()`. `toJson()` emits camelCase keys and raw `DateTime`
/// values, so it produces exactly the two mismatches that would break the
/// factories (they read `row['image_url']` and call `DateTime.parse` on it).
library;

import 'app_database.dart';
import 'row_mapping.dart';

extension GroceryProductRow on GroceryProduct {
  /// Shape of a `grocery_products` select.
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'barcode': barcode,
        'name': name,
        'brand': brand,
        'unit': unit,
        'image_url': imageUrl,
        'off_synced': offSynced,
        'category_id': categoryId,
        'created_at': isoOrNull(createdAt),
      };
}

extension GroceryCategoryRow on GroceryCategory {
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'name': name,
        'created_at': isoOrNull(createdAt),
      };
}

extension GroceryListRow on GroceryList {
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'name': name,
        'store': store,
        'status': status,
        'list_date': isoOrNull(listDate),
        'shopped_at': isoOrNull(shoppedAt),
        'created_at': isoOrNull(createdAt),
      };
}

extension GroceryListItemRow on GroceryListItem {
  /// The bare item. `GroceryListItem.fromRow` additionally requires the joined
  /// product under a `grocery_products` key — callers that need the full shape
  /// use `withProduct`.
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'list_id': listId,
        'product_id': productId,
        'quantity': quantity,
        'price': price,
        'checked': checked,
        'created_at': isoOrNull(createdAt),
      };

  /// The join shape PostgREST returned for `select('*, grocery_products(*)')`,
  /// which is what `GroceryListItem.fromRow` reads.
  Map<String, dynamic> withProduct(GroceryProduct product) => {
        ...toRowMap(),
        'grocery_products': product.toRowMap(),
      };
}

extension GroceryPriceEntryRow on GroceryPriceEntry {
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'product_id': productId,
        'price': price,
        'source': source,
        'list_item_id': listItemId,
        'observed_at': isoOrNull(observedAt),
      };

  /// The nested shape `GroceryPriceEntry.fromRow` reads a store from:
  /// `grocery_list_items(grocery_lists(store))`. [store] stays null when the
  /// entry has no list item (a shelf check) or its list item was deleted —
  /// `list_item_id` is `on delete set null`, so that path can genuinely be gone.
  Map<String, dynamic> withStore(String? store) => {
        ...toRowMap(),
        'grocery_list_items': listItemId == null
            ? null
            : {
                'grocery_lists': {'store': store},
              },
      };
}

extension GroceryListReminderRow on GroceryListReminder {
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'list_id': listId,
        'trigger_at': isoOrNull(triggerAt),
        'repeat': repeat,
        'notification_id': notificationId,
        'created_at': isoOrNull(createdAt),
      };
}

extension WifiScanRow on WifiScan {
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'ssid': ssid,
        'bssid': bssid,
        'security_type': securityType,
        'vendor': vendor,
        'gateway_ip': gatewayIp,
        'verdict': verdict,
        'created_at': isoOrNull(createdAt),
      };
}

extension WifiFindingRow on WifiFinding {
  /// `matched_ids` comes back as a real `List<String>`, matching the Postgres
  /// `text[]` the model expects — SQLite stores it as a JSON string.
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'scan_id': scanId,
        'probe': probe,
        'severity': severity,
        'status': status,
        'title': title,
        'detail': detail,
        'advice': advice,
        'matched_ids': decodeStringList(matchedIds),
        'created_at': isoOrNull(createdAt),
      };
}

extension ProfileRow on Profile {
  /// `settings` is decoded back into a map, matching Postgres `jsonb` — the
  /// profile screen reads it as `row['settings'] as Map<String, dynamic>?`.
  Map<String, dynamic> toRowMap() => {
        'id': id,
        'display_name': displayName,
        'settings': decodeJsonMap(settings),
        'created_at': isoOrNull(createdAt),
      };
}

extension SubappSettingRow on SubappSetting {
  Map<String, dynamic> toRowMap() => {
        'subapp_id': subappId,
        'enabled': enabled,
        'sort_order': sortOrder,
        'settings': decodeJsonMap(settings),
      };
}
