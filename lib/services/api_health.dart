import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_http_client.dart';

/// Outcome of a reachability check against a candidate API address.
class ApiHealthResult {
  const ApiHealthResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}

/// Calls `GET <baseUrl>/health` and turns the answer into one short line the
/// server sheet can show.
///
/// The check deliberately does not authenticate: it answers "is the Klasify
/// PHP API reachable at this address", which is the usual failure after a
/// tunnel restart or a forgotten `/klasify-api` suffix.
Future<ApiHealthResult> checkApiHealth(
  String baseUrl, {
  http.Client? client,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final base = baseUrl.trim().replaceFirst(RegExp(r'/+$'), '');
  final uri = Uri.tryParse('$base/health');
  if (uri == null || uri.host.isEmpty) {
    return const ApiHealthResult(
      ok: false,
      message: 'That is not a valid address.',
    );
  }

  final owned = client == null;
  final http.Client httpClient = client ?? createApiHttpClient();
  try {
    final res = await httpClient.get(uri).timeout(timeout);
    if (res.statusCode == 404) {
      return const ApiHealthResult(
        ok: false,
        message: 'No /health at this address. It usually ends with /klasify-api.',
      );
    }
    if (res.statusCode != 200) {
      return ApiHealthResult(
        ok: false,
        message: 'The server answered HTTP ${res.statusCode}.',
      );
    }

    Object? decoded;
    try {
      decoded = jsonDecode(res.body);
    } catch (_) {
      return const ApiHealthResult(
        ok: false,
        message: 'The server answered, but not like the Klasify API.',
      );
    }
    if (decoded is Map && decoded['status'] == 'ok') {
      final version = decoded['version'];
      return ApiHealthResult(
        ok: true,
        message: version is String
            ? 'Connected · Klasify $version'
            : 'Connected.',
      );
    }
    return const ApiHealthResult(
      ok: false,
      message: 'The server answered, but not like the Klasify API.',
    );
  } on TimeoutException {
    return const ApiHealthResult(
      ok: false,
      message: 'The server did not answer in time.',
    );
  } catch (_) {
    return const ApiHealthResult(
      ok: false,
      message: 'Could not reach the server. Check the address and your connection.',
    );
  } finally {
    if (owned) httpClient.close();
  }
}
