import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_constants.dart';

class WsMessage {
  final String type;
  final String? deviceId;
  final Map<String, dynamic>? data;
  final String? message;

  const WsMessage({
    required this.type,
    this.deviceId,
    this.data,
    this.message,
  });

  factory WsMessage.fromJson(Map<String, dynamic> json) => WsMessage(
        type: json['type'] as String? ?? '',
        deviceId: json['device_id'] as String?,
        data: json['data'] as Map<String, dynamic>?,
        message: json['message'] as String?,
      );
}

class WebSocketClient {
  WebSocketChannel? _channel;
  final _controller = StreamController<WsMessage>.broadcast();
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  Future<String?> Function()? _readToken;
  final _deviceIds = <String>{};
  final _connection = StreamController<bool>.broadcast();

  Stream<bool> get connection => _connection.stream;
  bool _disposed = false;
  bool _intentionalClose = false;

  Stream<WsMessage> get messages => _controller.stream;
  bool get isConnected => _channel != null;

  Future<void> connect(Future<String?> Function() readToken) async {
    _readToken = readToken;
    _intentionalClose = false;
    await _doConnect();
  }

  Future<void> _doConnect() async {
    if (_disposed) return;
    try {
      final token = await _readToken?.call();
      if (token == null || _disposed || _intentionalClose) return;
      final uri = Uri.parse('$wsBaseUrl/ws').replace(
        queryParameters: {'token': token},
      );
      final channel = WebSocketChannel.connect(uri);
      _channel = channel;
      await channel.ready.timeout(AppConstants.httpTimeout);
      if (_disposed || _intentionalClose || _channel != channel) return;
      _subscription = channel.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String) as Map<String, dynamic>;
            _controller.add(WsMessage.fromJson(json));
          } catch (_) {}
        },
        onDone: _onDisconnected,
        onError: (_) => _onDisconnected(),
      );
      if (_deviceIds.isNotEmpty) {
        _send({'type': 'subscribe', 'device_ids': _deviceIds.toList()});
      }
      _connection.add(true);
    } catch (_) {
      if (!_disposed && !_intentionalClose) _onDisconnected();
    }
  }

  void _onDisconnected() {
    final channel = _channel;
    _channel = null;
    channel?.sink.close();
    if (!_connection.isClosed) _connection.add(false);
    _subscription?.cancel();
    _subscription = null;
    if (!_intentionalClose && !_disposed) {
      _reconnectTimer?.cancel();
      _reconnectTimer = Timer(AppConstants.wsReconnectDelay, _doConnect);
    }
  }

  void subscribe(List<String> deviceIds) {
    _deviceIds.addAll(deviceIds);
    _send({'type': 'subscribe', 'device_ids': deviceIds});
  }

  void unsubscribe(List<String> deviceIds) {
    _deviceIds.removeAll(deviceIds);
    _send({'type': 'unsubscribe', 'device_ids': deviceIds});
  }

  void _send(Map<String, dynamic> msg) {
    if (_channel != null) {
      try {
        _channel!.sink.add(jsonEncode(msg));
      } catch (_) {}
    }
  }

  Future<void> disconnect() async {
    _intentionalClose = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    disconnect();
    _controller.close();
    _connection.close();
  }
}
