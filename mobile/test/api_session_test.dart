import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartplug/core/network/api_client.dart';
import 'package:smartplug/core/storage/secure_storage.dart';
import 'package:smartplug/data/models/api_error.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('refresh preserves credentials until the server rejects them', () async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://smartplug.test/v1');
    SharedPreferences.setMockInitialValues({
      'access_token': 'expired-access-token',
      'refresh_token': 'saved-refresh-token',
    });
    var refreshStatus = 503;
    final client = http.runWithClient(
      () => ApiClient.instance,
      () => MockClient((request) async {
        if (request.url.path.endsWith('/auth/refresh')) {
          return http.Response('{"detail":"Refresh failed"}', refreshStatus);
        }
        return http.Response('{"detail":"Unauthorized"}', 401);
      }),
    );

    Future<void> fetchDevices() => client.get<dynamic>('/devices');

    await expectLater(
        fetchDevices(),
        throwsA(isA<ApiError>().having(
          (error) => error.statusCode,
          'statusCode',
          503,
        )));
    expect(await SecureStorage.accessToken, 'expired-access-token');
    expect(await SecureStorage.refreshToken, 'saved-refresh-token');

    refreshStatus = 401;
    await expectLater(
        fetchDevices(),
        throwsA(isA<ApiError>().having(
          (error) => error.statusCode,
          'statusCode',
          401,
        )));
    expect(await SecureStorage.accessToken, isNull);
    expect(await SecureStorage.refreshToken, isNull);
  });
}
