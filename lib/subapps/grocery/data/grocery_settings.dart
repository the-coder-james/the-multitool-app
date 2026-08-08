/// Grocery Tracker's row in `subapp_settings` (`subapp_id = 'grocery'`),
/// docs/DATA_MODEL.md. Settings live in the generic `settings` jsonb column.
class GrocerySettings {
  const GrocerySettings({required this.timezone, required this.currencyCode});

  factory GrocerySettings.fromJson(Map<String, dynamic> json) =>
      GrocerySettings(
        timezone: json['timezone'] as String? ?? defaultTimezone,
        currencyCode: json['currency_code'] as String? ?? defaultCurrencyCode,
      );

  /// Falls back to the device's local timezone name isn't reliably available
  /// without a plugin, so default to Manila to match the currency default.
  static const defaultTimezone = 'Asia/Manila';
  static const defaultCurrencyCode = 'PHP';

  static const defaults = GrocerySettings(
    timezone: defaultTimezone,
    currencyCode: defaultCurrencyCode,
  );

  final String timezone;
  final String currencyCode;

  Map<String, dynamic> toJson() => {
        'timezone': timezone,
        'currency_code': currencyCode,
      };

  GrocerySettings copyWith({String? timezone, String? currencyCode}) =>
      GrocerySettings(
        timezone: timezone ?? this.timezone,
        currencyCode: currencyCode ?? this.currencyCode,
      );
}
