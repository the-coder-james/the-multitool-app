import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the running device can render Apple's iOS 26 "Liquid Glass"
/// material. False on Android and on iOS below 26 — those fall back to the
/// existing flat [AppTheme] surfaces untouched.
///
/// Cached for the process lifetime: the OS version can't change mid-run.
final glassSupportedProvider = FutureProvider<bool>((ref) async {
  if (!Platform.isIOS) return false;
  final info = await DeviceInfoPlugin().iosInfo;
  final major = int.tryParse(info.systemVersion.split('.').first);
  return major != null && major >= 26;
});
