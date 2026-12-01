import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klasify/services/api_health.dart';

void main() {
  test('a Klasify health payload reports the version', () async {
    final client = MockClient((request) async {
      expect(
        request.url.toString(),
        'https://demo.ngrok-free.app/klasify-api/health',
      );
      return http.Response(
        jsonEncode({'status': 'ok', 'version': '1.0.0'}),
        200,
      );
    });

    final result = await checkApiHealth(
      'https://demo.ngrok-free.app/klasify-api/',
      client: client,
    );

    expect(result.ok, isTrue);
    expect(result.message, contains('1.0.0'));
  });

  test('a 404 points at the missing /klasify-api suffix', () async {
    final client = MockClient((_) async => http.Response('Not found', 404));

    final result = await checkApiHealth(
      'https://demo.ngrok-free.app',
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.message, contains('/klasify-api'));
  });

  test('a non-200 response reports the status', () async {
    final client = MockClient((_) async => http.Response('oops', 502));

    final result = await checkApiHealth(
      'https://demo.ngrok-free.app/klasify-api',
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.message, contains('502'));
  });

  test('a 200 that is not the Klasify API is refused', () async {
    final client = MockClient(
      (_) async => http.Response('<html>captive portal</html>', 200),
    );

    final result = await checkApiHealth(
      'https://demo.ngrok-free.app/klasify-api',
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.message, contains('not like the Klasify API'));
  });

  test('a transport failure is reported as unreachable', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('Failed host lookup'),
    );

    final result = await checkApiHealth(
      'https://dead.example/klasify-api',
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.message, contains('Could not reach'));
  });

  test('a malformed address fails before any request', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return http.Response('{}', 200);
    });

    final result = await checkApiHealth('', client: client);

    expect(result.ok, isFalse);
    expect(called, isFalse);
  });
}
