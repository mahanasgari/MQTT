import 'package:flutter/services.dart';
import '../constants/device_endpoints.dart';
import 'device_http_client.dart';
import 'nearby_wifi.dart';
import 'soft_ap_ssid.dart';

enum SoftApWifiErrorCode {
  unsupported,
  permission,
  unavailable,
  /// Scan throttled / already in progress / transient Wi‑Fi scan failure.
  scanFailed,
  notReachable,
  settings,
  unknown,
  locationOff,
  wifiOff,
  empty,
  noPlug,
}

class SoftApWifiException implements Exception {
  final SoftApWifiErrorCode code;
  final String message;
  SoftApWifiException(this.message, {this.code = SoftApWifiErrorCode.unknown});

  @override
  String toString() => message;
}

/// Joins the plug setup Wi‑Fi from the app (Android WifiNetworkSpecifier)
/// and binds HTTP to 192.168.4.1. No browser.
class SoftApWifi {
  SoftApWifi._();

  static const _channel = MethodChannel('smartplug/softap_wifi');

  static String ssidFromSerial(String serial) =>
      softApSsidFromSerial(serial, prefix: softApSsidPrefix);

  static Future<bool> supportsInAppJoin() async {
    try {
      return await _channel.invokeMethod<bool>('supportsInAppJoin') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<List<NearbyWifi>> scanNetworks() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('scanNetworks');
      final parsed = (raw ?? const []).whereType<Map>().map(NearbyWifi.fromMap);
      final networks = mergeWifiScans(parsed);
      if (networks.isEmpty) {
        throw SoftApWifiException(
          'No named Wi‑Fi networks found.',
          code: SoftApWifiErrorCode.empty,
        );
      }
      return networks;
    } on MissingPluginException {
      throw SoftApWifiException(
        'Wi‑Fi scanning is unavailable on this platform.',
        code: SoftApWifiErrorCode.unsupported,
      );
    } on PlatformException catch (e) {
      final code = switch (e.code) {
        'LOCATION_OFF' => SoftApWifiErrorCode.locationOff,
        'WIFI_OFF' => SoftApWifiErrorCode.wifiOff,
        'PERMISSION' => SoftApWifiErrorCode.permission,
        'EMPTY' => SoftApWifiErrorCode.empty,
        'UNSUPPORTED' => SoftApWifiErrorCode.unsupported,
        // Scan-only: never reuse SoftAP-join "unavailable" copy.
        'UNAVAILABLE' || 'CANCELLED' || 'SCAN' => SoftApWifiErrorCode.scanFailed,
        _ => SoftApWifiErrorCode.unknown,
      };
      throw SoftApWifiException(
        e.message ?? 'Could not list Wi‑Fi networks.',
        code: code,
      );
    }
  }

  static Future<List<NearbyWifi>> scanPlugHotspots() async {
    final all = await scanNetworks();
    final plugs = all
        .where((n) =>
            n.ssid.toUpperCase().startsWith(softApSsidPrefix.toUpperCase()))
        .toList();
    if (plugs.isEmpty) {
      throw SoftApWifiException(
        'No plug hotspots found.',
        code: SoftApWifiErrorCode.noPlug,
      );
    }
    return plugs;
  }

  static Future<String?> currentSsid() async {
    try {
      final ssid = await _channel.invokeMethod<String>('currentSsid');
      if (ssid == null || ssid.isEmpty || ssid == '<unknown ssid>') {
        return null;
      }
      if (ssid.startsWith(softApSsidPrefix)) return null;
      return ssid;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<bool> isDeviceReachable({
    Duration timeout = const Duration(milliseconds: 800),
  }) async {
    try {
      await DeviceHttpClient().getInfo(softApBaseUrl, timeout: timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<DeviceInfo?> tryGetInfo({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    try {
      return await DeviceHttpClient().getInfo(softApBaseUrl, timeout: timeout);
    } catch (_) {
      return null;
    }
  }

  /// System dialog: "Connect to device?". Stays in the app — not a browser.
  static Future<void> connect(String ssid) async {
    try {
      await _channel.invokeMethod<void>('connectToSsid', {'ssid': ssid});
    } on MissingPluginException {
      throw SoftApWifiException(
        'This build cannot join Wi‑Fi from the app.',
        code: SoftApWifiErrorCode.unsupported,
      );
    } on PlatformException catch (e) {
      final code = switch (e.code) {
        'UNSUPPORTED' => SoftApWifiErrorCode.unsupported,
        'UNAVAILABLE' => SoftApWifiErrorCode.unavailable,
        'PERMISSION' => SoftApWifiErrorCode.permission,
        _ => SoftApWifiErrorCode.unavailable,
      };
      throw SoftApWifiException(
        e.message ?? 'Could not join $ssid. Approve the Connect prompt.',
        code: code,
      );
    }
  }

  static Future<void> disconnect() async {
    try {
      await _channel.invokeMethod<void>('disconnect');
    } on MissingPluginException {
      // ignore
    } on PlatformException {
      // ignore
    }
  }

  static Future<bool> hasInternet() async {
    try {
      return await _channel.invokeMethod<bool>('hasInternet') ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// A VPN can route the app's traffic away from the plug (192.168.4.1).
  static Future<bool> isVpnActive() async {
    try {
      return await _channel.invokeMethod<bool>('isVpnActive') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Leave SoftAP, forget plug hotspots, rejoin home Wi‑Fi, wait for internet.
  static Future<bool> restoreInternet({
    String? preferredSsid,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('restoreInternet', {
        'preferredSsid': preferredSsid,
        'timeoutMs': timeout.inMilliseconds,
      });
      return ok ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  static Future<bool> isWifiEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isWifiEnabled') ?? true;
    } catch (_) {
      return true; // unknown: do not block the user
    }
  }

  static Future<bool> isLocationEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isLocationEnabled') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Android 10+: Wi-Fi switch as a pop-up over the app; older: Wi-Fi settings.
  static Future<void> openWifiPanel() async {
    try {
      await _channel.invokeMethod<void>('openWifiPanel');
    } catch (_) {
      await openWifiSettings();
    }
  }

  static Future<void> openWifiSettings() async {
    try {
      await _channel.invokeMethod<void>('openWifiSettings');
    } on MissingPluginException {
      throw SoftApWifiException(
        'Cannot open Wi‑Fi settings from the app.',
        code: SoftApWifiErrorCode.settings,
      );
    } on PlatformException catch (e) {
      throw SoftApWifiException(
        e.message ?? 'Cannot open Wi‑Fi settings.',
        code: SoftApWifiErrorCode.settings,
      );
    }
  }

  static Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } on MissingPluginException {
      throw SoftApWifiException(
        'Cannot open app settings.',
        code: SoftApWifiErrorCode.settings,
      );
    } on PlatformException catch (e) {
      throw SoftApWifiException(
        e.message ?? 'Cannot open app settings.',
        code: SoftApWifiErrorCode.settings,
      );
    }
  }

  static Future<void> openLocationSettings() async {
    try {
      await _channel.invokeMethod<void>('openLocationSettings');
    } on MissingPluginException {
      throw SoftApWifiException(
        'Cannot open Location settings from the app.',
        code: SoftApWifiErrorCode.settings,
      );
    } on PlatformException catch (e) {
      throw SoftApWifiException(
        e.message ?? 'Cannot open Location settings.',
        code: SoftApWifiErrorCode.settings,
      );
    }
  }
}
