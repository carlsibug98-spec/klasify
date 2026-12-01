import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'doh_resolver.dart';

http.Client? _shared;

/// The client every Klasify API call shares.
///
/// One client means one connection pool: login, refresh, health checks, and
/// the 5-minute sync timer reuse the same keep-alive connections instead of
/// paying a TCP + TLS handshake each time.
http.Client get apiHttpClient => _shared ??= createApiHttpClient();

/// Builds an HTTP client that resolves the API host over [DohResolver] before
/// connecting, then performs TLS against the hostname as usual.
///
/// Dart normally resolves through the platform, which is exactly what carrier
/// and router DNS filters block for tunnel domains. The custom connection
/// factory keeps hostname validation intact: only the TCP destination changes,
/// so a poisoned or stale answer fails the certificate check instead of
/// silently talking to the wrong server.
///
/// [resolver] is a test seam; production uses [DohResolver.instance].
http.Client createApiHttpClient({DohResolver? resolver}) {
  final doh = resolver ?? DohResolver.instance;
  final inner = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12)
    ..idleTimeout = const Duration(seconds: 15)
    ..connectionFactory = (uri, proxyHost, proxyPort) {
      return _connect(uri, proxyHost, proxyPort, doh);
    };
  return IOClient(inner);
}

Future<ConnectionTask<Socket>> _connect(
  Uri uri,
  String? proxyHost,
  int? proxyPort,
  DohResolver doh,
) async {
  final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);

  if (proxyHost != null) {
    // Dart only passes a proxy when findProxy returns one; the app never sets
    // it, so this path exists only to keep the contract honest.
    return Socket.startConnect(proxyHost, proxyPort ?? port);
  }

  final address = await doh.resolve(uri.host);
  if (address == null) {
    // No DoH answer (private host, blocked resolver, offline): let the
    // platform resolver have the final word.
    return Socket.startConnect(uri.host, port);
  }

  Socket raw;
  try {
    raw = await Socket.connect(
      address,
      port,
      timeout: const Duration(seconds: 10),
    );
  } catch (_) {
    // A stale answer must not be a hard failure; fall back to system DNS.
    return Socket.startConnect(uri.host, port);
  }

  if (uri.scheme != 'https') {
    return ConnectionTask.fromSocket(Future.value(raw), raw.destroy);
  }

  // The connection factory replaces Dart's own socket setup, so TLS has to be
  // started here — with `host` (not the IP) for SNI and certificate checks.
  final secure = SecureSocket.secure(raw, host: uri.host);
  return ConnectionTask.fromSocket(secure, raw.destroy);
}
