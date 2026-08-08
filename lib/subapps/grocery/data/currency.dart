import 'package:intl/intl.dart';

/// Formats a price using the sub-app's configured currency
/// ([GrocerySettings.currencyCode]) rather than a hardcoded `$`.
String formatCurrency(double amount, String currencyCode) {
  final format = NumberFormat.simpleCurrency(name: currencyCode);
  return format.format(amount);
}
