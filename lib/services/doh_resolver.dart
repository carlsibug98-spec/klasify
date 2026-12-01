import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Resolves public API hosts over DNS-over-HTTPS (DoH).
///
/// Chrome reaches the ngrok tunnel on this network while the app cannot: the
/// browser uses its own secure DNS, and the phone's system resolver (carrier or
/// home router) answers NXDOMAIN for `*.ngrok-free.dev`. Dart follows the
/// system resolver, so login and sync fail even though the tunnel is healthy.
///
/// This resolver closes that gap without asking every phone to change a
/// setting: it queries Cloudflare and Google over an IP-literal URL, so the
/// lookup itself never needs the blocked DNS, and caches the answer briefly.
///
/// The host can have no A record; callers then fall back to the platform
/// resolver. A wrong DoH answer cannot break TLS: the socket is still verified
/// against the hostname, not the IP.
class DohResolver {
  DohResolver({
    http.Client Function()? clientFactory,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 4),
  }) : _clientFactory = clientFactory ?? (() => http.Client()),
       _now = now ?? DateTime.now;

  /// The resolver the app uses. Tests build their own instance.
  static final DohResolver instance = DohResolver();

  /// Cloudflare first, Google second. Both are queried in parallel and the
  /// first usable answer wins, so one blocked resolver costs no latency.
  static const List<String> endpoints = [
    'https://1.1.1.1/dns-query',
    'https://8.8.8.8/resolve',
  ];

  final http.Client Function() _clientFactory;
  final DateTime Function() _now;
  final Duration timeout;

  final Map<String, _CacheEntry> _cache = {};
  final Map<String, Future<InternetAddress?>> _inFlight = {};

  /// Shortest and longest time an answer is reused. Cloudflare returns a 60s
  /// TTL for the tunnel; keeping it bounded avoids stale edges without turning
  /// every request into a lookup.
  static const int _minTtlSeconds = 30;
  static const int _maxTtlSeconds = 300;

  /// Returns the IPv4 address for [host], or null when DoH cannot answer.
  ///
  /// IP literals, bare names, and `localhost` bypass DoH and are left to the
  /// platform so LAN development keeps working.
  Future<InternetAddress?> resolve(String host) {
    final literal = InternetAddress.tryParse(host);
    if (literal != null) return Future.value(literal);
    if (host == 'localhost' || !host.contains('.')) {
      return Future.value(null);
    }

    final cached = _cache[host];
    if (cached != null && cached.expiresAt.isAfter(_now())) {
      return Future.value(cached.address);
    }

    final pending = _inFlight[host];
    if (pending != null) return pending;

    final future = _lookup(host).then((answer) {
      if (answer == null) return null;
      final ttl = answer.ttlSeconds.clamp(_minTtlSeconds, _maxTtlSeconds);
      _cache[host] = _CacheEntry(
        answer.address,
        _now().add(Duration(seconds: ttl)),
      );
      return answer.address;
    });
    _inFlight[host] = future;
    return future.whenComplete(() => _inFlight.remove(host));
  }

  Future<_DohAnswer?> _lookup(String host) {
    if (endpoints.isEmpty) return Future.value(null);
    final completer = Completer<_DohAnswer?>();
    var remaining = endpoints.length;

    for (final endpoint in endpoints) {
      _query(endpoint, host)
          .then((answer) {
            if (answer != null && !completer.isCompleted) {
              completer.complete(answer);
            }
          })
          .catchError((_) {})
          .whenComplete(() {
            remaining--;
            if (remaining == 0 && !completer.isCompleted) {
              completer.complete(null);
            }
          });
    }

    return completer.future.timeout(timeout * 2, onTimeout: () => null);
  }

  Future<_DohAnswer?> _query(String endpoint, String host) async {
    final client = _clientFactory();
    try {
      final uri = Uri.parse(
        '$endpoint?name=${Uri.encodeQueryComponent(host)}&type=A',
      );
      final response = await client
          .get(uri, headers: {'accept': 'application/dns-json'})
          .timeout(timeout);
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final status = decoded['Status'];
      if (status is int && status != 0) return null;

      final answers = decoded['Answer'];
      if (answers is! List) return null;
      for (final answer in answers) {
        if (answer is! Map || answer['type'] != 1) continue;
        final data = answer['data'];
        if (data is! String) continue;
        final address = InternetAddress.tryParse(data);
        if (address == null) continue;
        final rawTtl = answer['TTL'] ?? answer['ttl'];
        final ttl = rawTtl is int ? rawTtl : _minTtlSeconds;
        return _DohAnswer(address, ttl);
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }
}

class _DohAnswer {
  const _DohAnswer(this.address, this.ttlSeconds);

  final InternetAddress address;
  final int ttlSeconds;
}

class _CacheEntry {
  const _CacheEntry(this.address, this.expiresAt);

  final InternetAddress address;
  final DateTime expiresAt;
}
