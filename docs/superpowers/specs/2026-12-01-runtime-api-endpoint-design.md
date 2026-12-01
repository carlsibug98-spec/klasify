# Runtime API endpoint design

Date: 2026-12-01
Status: implementing

## Context

`KLASIFY_API_URL` is compiled into the APK at build time. The demo backend runs
on the defense laptop and is published through a quick Cloudflare tunnel whose
hostname changes on every restart, so each new address required a new signed
APK, a new GitHub Release, and a reinstall on every phone. A dead baked URL
surfaced to users as a raw `SocketException` / `ClientException` string.

Two product needs follow:

1. Changing the server address must never require a rebuild.
2. A release build must still refuse to send credentials over plain HTTP.

## Requirements

- The device stores an optional API base URL and uses it for every auth and
  sync request.
- Precedence: tested override (non-release only) > saved device URL >
  build-time `KLASIFY_API_URL` default.
- Release builds reject non-HTTPS saved URLs at save time and at request time.
- Saving a URL normalizes it (trim, trailing slash, missing `/klasify-api`).
- A "Test connection" check reports reachability before saving.
- The address is editable while signed out (login screen) and signed in
  (Settings & privacy).
- Network failures surface as an actionable message, not a raw socket dump.
- No backend, schema, or sync-protocol change.

Out of scope: auto-discovery/mDNS, per-account endpoints, QR pairing, and
hosting the PHP backend off the laptop.

## Design

### Store

`lib/services/api_endpoint_store.dart` — a `ChangeNotifier` singleton
backed by `SharedPreferences` key `klasify_api_url`.

- `current` returns the saved URL or `buildTimeBaseUrl`.
- `normalize` trims, drops trailing slashes, and appends `/klasify-api` when the
  pasted address has no path. Pasting a bare tunnel host is the common case.
- `validationError(raw, {requireHttps})` is pure and returns a friendly message:
  missing scheme, non-http(s) scheme, missing host, query/fragment, or plain
  HTTP when HTTPS is required. `requireHttps` defaults to `kReleaseMode` so the
  policy is testable without switching build modes.
- `save` validates, persists, notifies; `reset` removes the key. Both fail open:
  a broken preferences store leaves the build-time default in force.

`AuthApi.baseUrl` reads the store at request time. `HttpSyncGateway` already
takes `() => AuthService.baseUrl`, so sync picks up the change without a
restart. The existing release guard stays and now checks the effective URL.

### Network errors

`AuthApi._attempt` wraps the HTTP call in a 20-second timeout and maps transport
failures to `AuthApiException(code: 'NETWORK_ERROR' | 'NETWORK_TIMEOUT')` with
copy that tells the user to check the connection or the server address.

### Health check

`lib/services/api_health.dart` — `checkApiHealth(baseUrl)` calls
`GET <base>/health`, accepts `200` with `{"status":"ok"}`, and returns a short
result the sheet can show. 404 gets a path-specific hint because a forgotten
`/klasify-api` is the most likely mistake.

### UI

`lib/widgets/sync_server_sheet.dart` — one modal sheet used by both surfaces:

- Settings & privacy gains a `CONNECTION` group with a "Sync server" row that
  shows the current host (always visible, signed in or not).
- The login screen gains a quiet footer link showing the current host, so a
  dead address is fixable at the exact moment login fails.

The sheet shows the current address, inline validation, "Test connection",
"Save address", and "Use default address" when a custom URL is active. Save is
the only write; "Use default" only fills the field.

## Testing

- Unit: normalization, HTTPS policy, persistence, reset, notifier.
- Unit: health check success, 404, non-Klasify 200, transport failure.
- Unit: transport failure maps to `NETWORK_ERROR`.
- Widget: sheet validates, saves, and pops; default fill does not persist.
- Existing 609-test suite stays green; `flutter analyze` clean.
