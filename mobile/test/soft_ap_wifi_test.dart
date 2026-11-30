import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartplug/core/network/nearby_wifi.dart';
import 'package:smartplug/core/network/soft_ap_wifi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('smartplug/softap_wifi');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Matcher scanError(SoftApWifiErrorCode code) => throwsA(
        isA<SoftApWifiException>().having((e) => e.code, 'code', code),
      );

  setUp(() => dotenv.testLoad(fileInput: 'DEVICE_AP_SSID_PREFIX=SmartPlug-'));
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('missing plugin reports unsupported and disables in-app joins',
      () async {
    expect(await SoftApWifi.supportsInAppJoin(), isFalse);
    await expectLater(
        SoftApWifi.scanNetworks(), scanError(SoftApWifiErrorCode.unsupported));
  });

  test('openAppSettings requests app-specific settings', () async {
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    await SoftApWifi.openAppSettings();
    expect(calls, ['openAppSettings']);
  });

  test('settings errors cover missing plugin and native failure', () async {
    await expectLater(
        SoftApWifi.openAppSettings(), scanError(SoftApWifiErrorCode.settings));
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'SETTINGS');
    });
    await expectLater(
        SoftApWifi.openAppSettings(), scanError(SoftApWifiErrorCode.settings));
  });

  for (final supported in [false, true]) {
    test('forwards native join capability $supported', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'supportsInAppJoin');
        return supported;
      });
      expect(await SoftApWifi.supportsInAppJoin(), supported);
    });
  }

  for (final entry in {
    'LOCATION_OFF': SoftApWifiErrorCode.locationOff,
    'WIFI_OFF': SoftApWifiErrorCode.wifiOff,
    'PERMISSION': SoftApWifiErrorCode.permission,
    'EMPTY': SoftApWifiErrorCode.empty,
    'UNAVAILABLE': SoftApWifiErrorCode.scanFailed,
    'CANCELLED': SoftApWifiErrorCode.scanFailed,
    'SCAN': SoftApWifiErrorCode.scanFailed,
    'UNSUPPORTED': SoftApWifiErrorCode.unsupported,
  }.entries) {
    test('plug scan preserves native error ${entry.key}', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'scanNetworks');
        throw PlatformException(code: entry.key);
      });
      await expectLater(SoftApWifi.scanPlugHotspots(), scanError(entry.value));
    });
  }

  test('connect UNAVAILABLE stays join-unavailable not scanFailed', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'connectToSsid');
      throw PlatformException(code: 'UNAVAILABLE');
    });
    await expectLater(
      SoftApWifi.connect('SmartPlug-C873'),
      scanError(SoftApWifiErrorCode.unavailable),
    );
  });

  test('hidden networks yield empty and home-only scans yield noPlug',
      () async {
    final rows = [
      {'ssid': ' '}
    ];
    messenger.setMockMethodCallHandler(channel, (_) async => rows);
    await expectLater(
        SoftApWifi.scanPlugHotspots(), scanError(SoftApWifiErrorCode.empty));
    rows.add({'ssid': 'Home'});
    await expectLater(
        SoftApWifi.scanPlugHotspots(), scanError(SoftApWifiErrorCode.noPlug));
    rows.add({'ssid': 'smartplug-ABCD'});
    expect((await SoftApWifi.scanPlugHotspots()).single.ssid, 'smartplug-ABCD');
  });

  test('unknown frequency stays selectable alongside stronger 5 GHz', () {
    final unknown = NearbyWifi.fromMap({'ssid': 'Home'});
    final five =
        NearbyWifi.fromMap({'ssid': 'Home', 'frequency': 5180, 'rssi': -20});
    final two = NearbyWifi.fromMap({'ssid': 'Home', 'frequency': 2412});
    expect(unknown.isSelectable, isTrue);
    expect(unknown.is24g, isFalse);
    expect(five.isSelectable, isFalse);
    expect(mergeWifiScans([five, unknown]).single, unknown);
    expect(mergeWifiScans([unknown, five, two]).single, two);
  });
}
