import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klasify/features/auth/data/auth_api.dart';
import 'package:klasify/features/auth/domain/entities/auth_types.dart';

void main() {
  tearDown(() {
    AuthApi.testClient = null;
    AuthApi.baseUrlOverride = null;
    AuthApi.requestTimeout = const Duration(seconds: 20);
  });

  test('a DNS failure surfaces as NETWORK_ERROR with actionable copy', () async {
    AuthApi.baseUrlOverride = 'http://127.0.0.1:9';
    AuthApi.testClient = MockClient(
      (_) async => throw http.ClientException(
        "Failed host lookup: 'dead.trycloudflare.com'",
      ),
    );

    final api = AuthApi();

    await expectLater(
      api.login(email: 'ana@example.com', password: 'secret-123'),
      throwsA(
        isA<AuthApiException>()
            .having((e) => e.code, 'code', 'NETWORK_ERROR')
            .having((e) => e.message, 'message', contains('server address')),
      ),
    );
  });

  test('a slow server surfaces as NETWORK_TIMEOUT', () async {
    AuthApi.baseUrlOverride = 'http://127.0.0.1:9';
    AuthApi.requestTimeout = const Duration(milliseconds: 50);
    AuthApi.testClient = MockClient((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return http.Response('{}', 200);
    });

    final api = AuthApi();

    await expectLater(
      api.login(email: 'ana@example.com', password: 'secret-123'),
      throwsA(
        isA<AuthApiException>().having(
          (e) => e.code,
          'code',
          'NETWORK_TIMEOUT',
        ),
      ),
    );
  });
}
