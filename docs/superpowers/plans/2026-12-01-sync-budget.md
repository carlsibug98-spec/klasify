# Month-long sync budget — implementation plan

Spec: `docs/superpowers/specs/2026-12-01-sync-budget-design.md`

## Steps

1. **Cadence constants** — add `SyncCadence` with the two 30-minute intervals
   and the budget comment; use it in `sync_controller.dart` and
   `background_sync.dart`.
2. **Idle push** — in `PushSync.call()`, return success before the HTTP POST
   when the three changed-row lists are empty; add a test.
3. **Budget test** — lock the cadence and worst-case monthly request count so
   a future "make sync snappier" change cannot silently blow the free tier.
4. **Verify** — `flutter analyze`; full suite; push to `main` so CI publishes
   the release; install on the TECNO LJ6 and confirm login/sync still work.

## Acceptance

- An idle sync cycle issues one request (pull only).
- Both periodic timers are 30 minutes; manual sync remains immediate.
- Worst-case monthly budget for six phones is under 20,000 requests.
- Login and sync work on the installed release build without DNS changes.
