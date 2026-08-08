import 'package:network_info_plus/network_info_plus.dart';

/// Reads what iOS will tell us about the current Wi-Fi connection —
/// docs/sub-apps/WIFI_SECURITY_CHECKER.md §1.3.
///
/// The split between what this class does and does not expose is the whole
/// Tier A / Tier B story, and it is not arbitrary:
///
/// - `getWifiIP` / `getWifiSubmask` / `getWifiGatewayIP` describe the
///   *interface*, need **no entitlement**, and are what Tier A runs on.
/// - `getWifiName` (SSID) / `getWifiBSSID` describe the network's *identity*,
///   are location-correlating, and need Apple's
///   `com.apple.developer.networking.wifi-info` entitlement — unavailable to
///   the free personal Apple ID team this project signs with. They are
///   therefore **not called here at all**: under Tier A they would silently
///   return null, which reads as a bug rather than a policy.
///
/// Do not "fix" this by reaching for routing sockets: `<sys/route.h>` is
/// macOS-SDK-only and absent from the iOS SDK, and Apple DTS's only fully
/// supported alternative is implementing traceroute by hand.
///
/// **Simulator behaviour** (measured 2026-08-02, contradicting the plugin's
/// own docs): the Simulator inherits the Mac's network stack, so
/// [deviceIp]/[gatewayIp]/[subnetMask] return the *host's* real values rather
/// than null. The gateway probes therefore do run under `flutter drive`.
///
/// This is still not a substitute for a device pass: what gets assessed is the
/// Mac's connection, not the phone's, so a Simulator result says nothing about
/// the network the phone would actually be on. SSID/BSSID remain unavailable
/// there regardless, for the entitlement reason above.
class WifiNetworkInfo {
  WifiNetworkInfo({NetworkInfo? info}) : _info = info ?? NetworkInfo();

  final NetworkInfo _info;

  /// The device's own address on the Wi-Fi network, or null if unavailable.
  Future<String?> deviceIp() => _guard(_info.getWifiIP);

  /// The router's address, or null if unavailable (always null on Simulator).
  Future<String?> gatewayIp() => _guard(_info.getWifiGatewayIP);

  /// The subnet mask, or null if unavailable.
  Future<String?> subnetMask() => _guard(_info.getWifiSubmask);

  /// Everything Tier A can learn about the connection, in one call.
  Future<WifiInterfaceInfo> read() async {
    final results = await Future.wait([deviceIp(), gatewayIp(), subnetMask()]);
    return WifiInterfaceInfo(
      deviceIp: results[0],
      gatewayIp: results[1],
      subnetMask: results[2],
    );
  }

  /// Platform channels here throw on unsupported platforms rather than
  /// returning null, and a missing address is never worth failing a scan over.
  static Future<String?> _guard(Future<String?> Function() read) async {
    try {
      return await read();
    } on Object {
      return null;
    }
  }
}

/// The entitlement-free facts about the current Wi-Fi interface.
class WifiInterfaceInfo {
  const WifiInterfaceInfo({this.deviceIp, this.gatewayIp, this.subnetMask});

  final String? deviceIp;
  final String? gatewayIp;
  final String? subnetMask;

  /// False on the Simulator and whenever iOS declines to report an address —
  /// the UI uses this to explain why the gateway checks were skipped.
  bool get hasGateway => gatewayIp != null && gatewayIp!.isNotEmpty;
}
