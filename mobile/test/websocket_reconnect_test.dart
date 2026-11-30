import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartplug/core/network/websocket_client.dart';

void main() {
  test('reconnect uses the current token and resubscribes to devices',
      () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = WebSocketClient();
    addTearDown(() async {
      client.dispose();
      await server.close(force: true);
    });
    dotenv.testLoad(
        fileInput: 'API_BASE_URL=http://127.0.0.1:${server.port}/v1');
    final initialSubscription = Completer<void>();
    final newSubscription = Completer<Map<String, dynamic>>();
    final tokens = <String?>[];
    final connectionStates = <bool>[];
    final listener = client.connection.listen(connectionStates.add);
    addTearDown(listener.cancel);

    var token = 'first-token';
    server.listen((request) async {
      tokens.add(request.uri.queryParameters['token']);
      final socket = await WebSocketTransformer.upgrade(request);
      socket.listen((message) {
        final command = jsonDecode(message as String) as Map<String, dynamic>;
        if (!initialSubscription.isCompleted) {
          token = 'renewed-token';
          initialSubscription.complete();
          unawaited(socket.close());
        } else if (!newSubscription.isCompleted) {
          newSubscription.complete(command);
        }
      });
    });

    client.subscribe(['plug-id']);
    await client.connect(() async => token);
    final subscription = await newSubscription.future.timeout(
      const Duration(seconds: 10),
    );
    expect(tokens, ['first-token', 'renewed-token']);
    expect(subscription, {
      'type': 'subscribe',
      'device_ids': ['plug-id'],
    });
    expect(connectionStates, [true, false, true]);
  });
}
