import 'grocery/grocery_subapp.dart';
import 'subapp.dart';
import 'wifi/wifi_subapp.dart';

/// The one place sub-apps are registered. The dashboard and router derive
/// everything from this list.
final subApps = <SubApp>[
  GrocerySubApp(),
  WifiSubApp(),
];
