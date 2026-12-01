import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:klasify/services/doh_resolver.dart';

http.Response _answer(String ip, {int ttl = 60}) {
  return http.Response(
    jsonEncode({
      'Status': 0,
      'Answer': [
        {'name': 'demo.ngrok-free.dev', 'type': 1, 'TTL': ttl, 'data': ip},
      ],
    }),
    200,
  );
}

void main() {
  test('resolves the first A record and caches the answer', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      expect(request.url.queryParameters['name'], 'demo.ngrok-free.dev');
      expect(request.headers['accept'], 'application/dns-json');
      return _answer('18.139.9.214');
    });

    final resolver = DohResolver(clientFactory: () => client);

    final first = await resolver.resolve('demo.ngrok-free.dev');
    expect(first?.address, '18.139.9.214');

    final second = await resolver.resolve('demo.ngrok-free.dev');
    expect(second?.address, '18.139.9.214');

    // Both endpoints are queried in parallel once; the cache serves the rest.
    expect(calls, 2);
  });

  test('a failing resolver does not hide a healthy one', () async {
    final client = MockClient((request) async {
      if (request.url.host == '1.1.1.1') {
        return http.Response('blocked', 500);
      }
      return _answer('13.229.3.203');
    });

    final resolver = DohResolver(clientFactory: () => client);

    final address = await resolver.resolve('demo.ngrok-free.dev');
    expect(address?.address, '13.229.3.203');
  });

  test('returns null when every resolver fails', () async {
    final client = MockClient((_) async => http.Response('nope', 503));
    final resolver = DohResolver(clientFactory: () => client);

    expect(await resolver.resolve('demo.ngrok-free.dev'), isNull);
  });

  test('malformed and non-zero answers are refused', () async {
    final malformed = DohResolver(
      clientFactory: () => MockClient((_) async => http.Response('<html>', 200)),
    );
    expect(await malformed.resolve('demo.example'), isNull);

    final nxdomain = DohResolver(
      clientFactory: () => MockClient(
        (_) async => http.Response(jsonEncode({'Status': 3}), 200),
      ),
    );
    expect(await nxdomain.resolve('missing.example'), isNull);
  });

  test('caches for the answer TTL, clamped to a sane range', () async {
    var now = DateTime(2026, 12, 1, 22);
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return _answer('18.141.129.246', ttl: 5);
    });
    final resolver = DohResolver(
      clientFactory: () => client,
      now: () => now,
    );

    await resolver.resolve('demo.ngrok-free.dev');
    expect(calls, 2);

    // A 5s TTL is raised to the 30s floor, so this is still cached.
    now = now.add(const Duration(seconds: 20));
    await resolver.resolve('demo.ngrok-free.dev');
    expect(calls, 2);

    now = now.add(const Duration(seconds: 11));
    await resolver.resolve('demo.ngrok-free.dev');
    expect(calls, 4);
  });

  test('IP literals and bare hostnames never hit DoH', () async {
    var calls = 0;
    final resolver = DohResolver(
      clientFactory: () {
        calls++;
        return MockClient((_) async => _answer('127.0.0.1'));
      },
    );

    expect((await resolver.resolve('192.168.1.67'))?.address, '192.168.1.67');
    expect(await resolver.resolve('localhost'), isNull);
    expect(await resolver.resolve('intranet'), isNull);
    expect(calls, 0);
  });
}
