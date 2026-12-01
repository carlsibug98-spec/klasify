import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Thrown when a server address cannot be saved.
class ApiEndpointException implements Exception {
  const ApiEndpointException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Owns the API base URL this device talks to.
///
/// The address used to be a build-time constant, so every tunnel restart
/// forced a new APK. The store keeps an optional device-scoped override in
/// shared preferences; [AuthApi] reads [current] for every request, so a save
/// takes effect without a restart.
///
/// Release builds still require HTTPS. That rule is enforced twice: here at
/// save time, and again in [AuthApi.baseUrl] in case a stored value is
/// corrupted or written by a debug build.
class ApiEndpointStore extends ChangeNotifier {
  ApiEndpointStore({
    String? defaultUrl,
    Future<SharedPreferences> Function()? preferences,
  }) : _defaultUrl = defaultUrl ?? buildTimeBaseUrl,
       _preferences = preferences ?? SharedPreferences.getInstance;

  /// The single store the app reads at request time.
  static final ApiEndpointStore instance = ApiEndpointStore();

  /// Build-time fallback. Debug builds default to the XAMPP LAN address;
  /// release CI passes the public HTTPS tunnel through `--dart-define`.
  static const String buildTimeBaseUrl = String.fromEnvironment(
    'KLASIFY_API_URL',
    defaultValue: 'http://192.168.1.67/klasify-api',
  );

  /// Preferences key holding the override. Absent means "use the default".
  static const String preferencesKey = 'klasify_api_url';

  static const String _apiPath = '/klasify-api';

  final String _defaultUrl;
  final Future<SharedPreferences> Function() _preferences;

  String? _saved;

  /// The address requests should use right now.
  String get current => _saved ?? _defaultUrl;

  /// The address compiled into this build.
  String get defaultUrl => _defaultUrl;

  /// True when the user saved an address on this device.
  bool get isCustom => _saved != null;

  /// The host part of [current], for compact row subtitles.
  String get hostLabel {
    final uri = Uri.tryParse(current);
    final host = uri?.host ?? '';
    return host.isEmpty ? current : host;
  }

  /// Reads the saved override. Safe to call before `runApp`; a broken
  /// preferences store leaves the build-time default in force.
  Future<void> load() async {
    try {
      final prefs = await _preferences();
      final saved = prefs.getString(preferencesKey)?.trim();
      if (saved == null || saved.isEmpty) return;
      if (validationError(saved) != null) {
        // A value that no longer passes policy (for example plain HTTP saved
        // by a debug build, then opened in a release build) is dropped so the
        // app can still start and the user can enter a valid address.
        await prefs.remove(preferencesKey);
        return;
      }
      _saved = normalize(saved);
    } catch (_) {
      // Missing or corrupt preferences: the default stands.
    } finally {
      notifyListeners();
    }
  }

  /// Validates, normalizes, persists, and broadcasts [raw].
  ///
  /// Throws [ApiEndpointException] with a user-facing message when the address
  /// is unusable. Callers normally validate first for inline feedback.
  Future<void> save(String raw) async {
    final error = validationError(raw);
    if (error != null) throw ApiEndpointException(error);
    final value = normalize(raw);
    try {
      final prefs = await _preferences();
      await prefs.setString(preferencesKey, value);
    } catch (_) {
      // Persistence is best effort: the in-memory value still applies for
      // this session, and the next launch falls back to the default.
    }
    _saved = value;
    notifyListeners();
  }

  /// Drops the override and returns to the build-time default.
  Future<void> reset() async {
    try {
      final prefs = await _preferences();
      await prefs.remove(preferencesKey);
    } catch (_) {
      // Same fail-open rule as [save].
    }
    _saved = null;
    notifyListeners();
  }

  /// Trims the input, drops trailing slashes, and adds the API path when the
  /// user pasted only a host (the common tunnel case).
  static String normalize(String raw) {
    var text = raw.trim();
    while (text.endsWith('/')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.isEmpty) return text;
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return text;
    if (uri.path.isEmpty) return '$text$_apiPath';
    return text;
  }

  /// Returns a user-facing problem with [raw], or null when it is usable.
  ///
  /// [requireHttps] defaults to [kReleaseMode] so the release policy is
  /// testable without switching build modes.
  static String? validationError(String raw, {bool? requireHttps}) {
    final text = raw.trim();
    if (text.isEmpty) return 'Enter the server address.';
    final uri = Uri.tryParse(text);
    if (uri == null) return 'That does not look like a web address.';
    if (!uri.hasScheme) return 'Start the address with https://.';
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return 'Use an http:// or https:// address.';
    }
    if (uri.host.isEmpty) {
      return 'Add the server name, for example '
          'https://example.ngrok-free.app/klasify-api.';
    }
    if (uri.hasQuery || uri.hasFragment) {
      return 'Remove the ? and # parts of the address.';
    }
    if ((requireHttps ?? kReleaseMode) && scheme != 'https') {
      return 'Release builds can only connect over https://.';
    }
    return null;
  }
}
