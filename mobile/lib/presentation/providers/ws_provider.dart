import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/websocket_client.dart';
import '../../core/storage/secure_storage.dart';
import 'device_list_provider.dart';
import 'device_detail_provider.dart';

class WsConnectionState {
  final bool isConnected;
  final List<String> subscribedDeviceIds;

  const WsConnectionState({
    this.isConnected = false,
    this.subscribedDeviceIds = const [],
  });
}

class WsNotifier extends Notifier<WsConnectionState> {
  WebSocketClient? _client;
  StreamSubscription<WsMessage>? _subscription;
  StreamSubscription<bool>? _connectionSubscription;

  @override
  WsConnectionState build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _connectionSubscription?.cancel();
      _client?.dispose();
    });
    return const WsConnectionState();
  }

  Future<void> connect() async {
    if (_client != null) return;
    final client = WebSocketClient();
    _client = client;
    _subscription = client.messages.listen(_handleMessage);
    _connectionSubscription = client.connection.listen((connected) {
      state = WsConnectionState(
        isConnected: connected,
        subscribedDeviceIds: state.subscribedDeviceIds,
      );
      if (connected) {
        unawaited(ref.read(deviceListProvider.notifier).refresh());
        unawaited(ref.read(deviceDetailProvider.notifier).refresh());
      }
    });
    client.subscribe(state.subscribedDeviceIds);
    await client.connect(() => SecureStorage.accessToken);
  }

  void subscribeToDevice(String deviceId) {
    final ids = [
      ...state.subscribedDeviceIds,
      if (!state.subscribedDeviceIds.contains(deviceId)) deviceId,
    ];
    state = WsConnectionState(
      isConnected: state.isConnected,
      subscribedDeviceIds: ids,
    );
    _client?.subscribe([deviceId]);
  }

  void unsubscribeFromDevice(String deviceId) {
    final ids =
        state.subscribedDeviceIds.where((id) => id != deviceId).toList();
    state = WsConnectionState(
      isConnected: state.isConnected,
      subscribedDeviceIds: ids,
    );
    _client?.unsubscribe([deviceId]);
  }

  void subscribeToDevices(List<String> deviceIds) {
    final newIds = deviceIds
        .where((id) => !state.subscribedDeviceIds.contains(id))
        .toList();
    if (newIds.isEmpty) return;
    state = WsConnectionState(
      isConnected: state.isConnected,
      subscribedDeviceIds: [...state.subscribedDeviceIds, ...newIds],
    );
    _client?.subscribe(newIds);
  }

  void _handleMessage(WsMessage msg) {
    if ((msg.type == 'state_update' || msg.type == 'connectivity_change') &&
        msg.deviceId != null && msg.data != null) {
      ref.read(deviceListProvider.notifier).applyLiveUpdate(
            msg.deviceId!,
            msg.data!,
          );
      ref
          .read(deviceDetailProvider.notifier)
          .applyLiveUpdate(msg.deviceId!, msg.data!);
    }
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _client?.dispose();
    _subscription = null;
    _client = null;
    state = const WsConnectionState();
  }

  Future<void> reconnectAfterLogin() async {
    await Future.delayed(const Duration(milliseconds: 500));
    await connect();
  }
}

final wsProvider = NotifierProvider<WsNotifier, WsConnectionState>(
  WsNotifier.new,
);
