# Runtime API endpoint — implementation plan

Spec: `docs/superpowers/specs/2026-12-01-runtime-api-endpoint-design.md`

## Steps

1. **Store** — add `ApiEndpointStore` with normalize/validate/persist and tests.
2. **Policy** — point `AuthApi.baseUrl` at the store; keep the release HTTPS
   guard; add the 20 s timeout and `NETWORK_ERROR` mapping; tests.
3. **Health** — add `checkApiHealth` with mocked-response tests.
4. **Sheet** — add `SyncServerSheet` + `showSyncServerSheet`; widget tests.
5. **Surfaces** — add the `CONNECTION` row in Settings & privacy and the
   server link on the login screen.
6. **Startup** — load the saved endpoint in `main()` before session restore.
7. **DNS resilience** — add `DohResolver` (parallel Cloudflare/Google JSON
   lookups, TTL cache, in-flight dedupe) and `createApiHttpClient` (resolve,
   then TLS with `SecureSocket.secure(host: ...)`); route auth, health, and
   sync through the shared client; tests for resolution, caching, failure
   fallback, and the resolved-IP connection.
8. **Verify** — `flutter analyze`; `flutter test` for the new files plus the
   full suite; install the release build on the TECNO LJ6 and confirm login,
   sync, and import with a fresh tunnel URL entered from the UI.

## Acceptance

- Save `https://<new-host>/klasify-api` on the phone, then sign in without
  reinstalling.
- A saved `http://` address is refused in release builds with a clear message.
- Killing and restarting the tunnel only requires pasting the new address.
- A dead host shows "Can't reach the sync server…" rather than a socket dump.
- Login and sync work on a network whose DNS returns NXDOMAIN for the API host,
  because the app resolves it over DoH like Chrome does.
