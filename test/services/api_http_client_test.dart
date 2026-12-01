import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klasify/services/api_http_client.dart';
import 'package:klasify/services/doh_resolver.dart';

/// A resolver that maps any public-looking host to a fixed address.
DohResolver _fixedResolver(String ip) {
  return DohResolver(
    clientFactory: () => MockClient(
      (_) async => http.Response(
        jsonEncode({
          'Status': 0,
          'Answer': [
            {'type': 1, 'TTL': 60, 'data': ip},
          ],
        }),
        200,
      ),
    ),
  );
}

void main() {
  late HttpServer server;
  late List<String> seen;
  late int port;

  setUp(() async {
    seen = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    port = server.port;
    server.listen((request) {
      seen.add('${request.method} ${request.uri.path}');
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write('{"status":"ok","version":"1.0.0"}');
      request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('connects to the address DoH returned, not the platform one', () async {
    // The host does not exist in DNS; only the injected resolver knows it.
    final client = createApiHttpClient(resolver: _fixedResolver('127.0.0.1'));
    addTearDown(client.close);

    final response = await client.get(
      Uri.parse('http://klasify.test:$port/health'),
    );

    expect(response.statusCode, 200);
    expect(response.body, contains('1.0.0'));
    expect(seen, ['GET /health']);
  });

  test('falls back to the platform resolver when DoH has no answer', () async {
    final emptyDoh = DohResolver(
      clientFactory: () => MockClient(
        (_) async => http.Response(jsonEncode({'Status': 3}), 200),
      ),
    );
    final client = createApiHttpClient(resolver: emptyDoh);
    addTearDown(client.close);

    final response = await client.get(
      Uri.parse('http://localhost:$port/health'),
    );

    expect(response.statusCode, 200);
    expect(seen, ['GET /health']);
  });
}
