import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/control_path_resolver.dart';
import '../../core/storage/secure_storage.dart';
import '../../data/models/control_path.dart';
import '../../data/models/api_error.dart';
import '../../data/models/device_models.dart';
import 'device_detail_provider.dart';
import 'device_list_provider.dart';

class DeviceControlState {
  final bool isLoading;
  final String? error;
  final bool confirmationTimedOut;
  final String? pendingDeviceId;
  final ControlPath? lastPath;

  const DeviceControlState({
    this.isLoading = false,
    this.error,
    this.confirmationTimedOut = false,
    this.pendingDeviceId,
    this.lastPath,
  });
}

class DeviceControlNotifier extends Notifier<DeviceControlState> {
  late final ControlPathResolver _resolver;

  @override
  DeviceControlState build() {
    _resolver = ControlPathResolver();
    return const DeviceControlState();
  }

  /// Toggle power via SoftAP → LAN → Cloud.
  Future<ControlResult?> togglePower({
    required String deviceId,
    required String serial,
    required String nextPower,
    DeviceState? currentState,
    String? lanIp,
  }) async {
    // Reject concurrent toggles — one in flight at a time (H2-02 / H2-09).
    if (state.isLoading) return null;

    state = DeviceControlState(
      isLoading: true,
      pendingDeviceId: deviceId,
      lastPath: state.lastPath,
    );

    try {
      if (lanIp != null && lanIp.isNotEmpty) {
        await SecureStorage.saveDeviceLanIp(serial, lanIp);
      }

      final result = await _resolver.setPower(
        deviceId: deviceId,
        serial: serial,
        power: nextPower,
        lanIp: lanIp,
      );

      _applyConfirmedUpdate(
        deviceId,
        result.power,
        markOnline: result.path != ControlPath.cloud,
      );
      state = DeviceControlState(lastPath: result.path);
      return result;
    } catch (e) {
      state = DeviceControlState(
        error: e.toString(),
        confirmationTimedOut: e is ApiError && e.statusCode == 504,
      );
      return null;
    }
  }

  @Deprecated('Use togglePower for SoftAP/LAN/cloud routing')
  Future<bool> sendCommand(
    String deviceId,
    String command,
    String value,
    DeviceState? currentState, {
    String? serial,
    String? lanIp,
  }) async {
    if (command != 'power' || serial == null) {
      state = const DeviceControlState(error: 'Unsupported command');
      return false;
    }
    final result = await togglePower(
      deviceId: deviceId,
      serial: serial,
      nextPower: value,
      currentState: currentState,
      lanIp: lanIp,
    );
    return result != null;
  }

  void _applyConfirmedUpdate(
    String deviceId,
    String newPower, {
    bool markOnline = false,
  }) {
    final update = <String, dynamic>{
      'power': newPower,
      'last_changed_at': DateTime.now().toUtc().toIso8601String(),
      if (markOnline) 'connectivity': 'online',
    };
    ref.read(deviceListProvider.notifier).applyLiveUpdate(deviceId, update);
    ref.read(deviceDetailProvider.notifier).applyLiveUpdate(deviceId, update);
  }

}

final deviceControlProvider =
    NotifierProvider<DeviceControlNotifier, DeviceControlState>(
  DeviceControlNotifier.new,
);
