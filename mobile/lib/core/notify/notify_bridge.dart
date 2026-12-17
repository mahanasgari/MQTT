import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';
import '../network/api_client.dart';

/// Phone side of the alert system (Android only). The native NotifyService
/// keeps a connection to our server and shows alerts as phone notifications,
/// with no Google services involved.
class NotifyStatus {
  final bool configured;
  final bool running;
  final bool allowed;
  final bool unrestricted;
  const NotifyStatus({
    this.configured = false,
    this.running = false,
    this.allowed = false,
    this.unrestricted = false,
  });
}

class NotifyBridge {
  NotifyBridge._();
  static const _ch = MethodChannel('aale/notify');
  static const _askedKey = 'notify_permission_asked';
  static const _offKey = 'notify_app_off';

  /// Called with a plug id when the user taps an alert.
  static void Function(String deviceId)? onOpenDevice;
  static bool _handlerSet = false;

  static bool get supported => defaultTargetPlatform == TargetPlatform.android && !kIsWeb;

  static void _ensureHandler() {
    if (_handlerSet) return;
    _handlerSet = true;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'openDevice' && call.arguments is String) {
        onOpenDevice?.call(call.arguments as String);
      }
    });
  }

  /// After login and each app start: register this phone once, keep the
  /// connection running. Never throws.
  static Future<void> ensure({required String lang}) async {
    if (!supported) return;
    _ensureHandler();
    try {
      final sp = await SharedPreferences.getInstance();
      if (sp.getBool(_offKey) == true) return;
      final st = await status();
      if (!st.configured) {
        final res = await ApiClient.instance.post<Map<String, dynamic>>(
          '/notify/clients',
          body: {'label': 'Android', 'lang': lang},
        );
        await _ch.invokeMethod('start', {
          'base': apiBaseUrl,
          'token': res['token'],
          'after': res['last_id'] ?? 0,
          'lang': lang,
        });
      } else {
        await _ch.invokeMethod('resume');
      }
      unawaited(syncPrefs());
      if (sp.getBool(_askedKey) != true) {
        await sp.setBool(_askedKey, true);
        await requestPermission();
      }
    } catch (e) {
      debugPrint('[notify] ensure failed: $e');
    }
  }

  /// "App notifications" switch.
  static Future<void> setAppEnabled(bool on, {required String lang}) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_offKey, !on);
    if (on) {
      await ensure(lang: lang);
    } else {
      await stop(revoke: true);
    }
  }

  /// Logout: this phone stops getting alerts for the account.
  static Future<void> stop({bool revoke = true}) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('stop', {'revoke': revoke});
    } catch (_) {}
  }

  static Future<NotifyStatus> status() async {
    if (!supported) return const NotifyStatus();
    try {
      final m = Map<String, dynamic>.from(await _ch.invokeMethod('status') as Map);
      return NotifyStatus(
        configured: m['configured'] == true,
        running: m['running'] == true,
        allowed: m['allowed'] == true,
        unrestricted: m['unrestricted'] == true,
      );
    } catch (_) {
      return const NotifyStatus();
    }
  }

  static Future<bool> requestPermission() async {
    if (!supported) return false;
    try {
      return await _ch.invokeMethod('requestPermission') == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openNotificationSettings() => _safe('openNotificationSettings');
  static Future<void> openBatterySettings() => _safe('openBatterySettings');

  static Future<void> openUrl(String url) async {
    try {
      await _ch.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  /// Plugs on this Wi-Fi, so the phone can warn about faults with no internet.
  static Future<void> setLocal({
    required List<Map<String, String>> plugs,
    Map<String, dynamic>? prefs,
    String? lang,
  }) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod('setLocal', {
        'plugs': plugs,
        if (prefs != null) 'prefs': prefs,
        if (lang != null) 'lang': lang,
      });
    } catch (_) {}
  }

  /// Copy the alert settings the phone needs when it works without internet.
  static Future<void> syncPrefs([Map<String, dynamic>? prefs]) async {
    if (!supported) return;
    try {
      prefs ??= await ApiClient.instance.get<Map<String, dynamic>>('/notify/prefs');
      await setLocal(
        plugs: _lastPlugs,
        prefs: {
          'ev_fault': prefs['ev_fault'] != false,
          'ev_recovered': prefs['ev_recovered'] != false,
          'muted_devices': List<String>.from(prefs['muted_devices'] as List? ?? const []),
        },
        lang: prefs['lang'] as String?,
      );
    } catch (_) {}
  }

  static List<Map<String, String>> _lastPlugs = const [];

  /// Called whenever the plug list loads.
  static Future<void> setPlugs(List<Map<String, String>> plugs) async {
    _lastPlugs = plugs;
    await setLocal(plugs: plugs);
  }

  /// The app was opened by tapping an alert.
  static Future<String?> takeLaunchDevice() async {
    if (!supported) return null;
    _ensureHandler();
    try {
      return await _ch.invokeMethod<String>('takeLaunchDevice');
    } catch (_) {
      return null;
    }
  }

  static Future<void> _safe(String method) async {
    if (!supported) return;
    try {
      await _ch.invokeMethod(method);
    } catch (_) {}
  }
}
