# Month-long sync budget design

Date: 2026-12-01
Status: implementing

## Context

The demo backend is published through a free ngrok tunnel: **20,000 HTTP
requests and 1 GB per month**. Every `SyncNow` cycle is two requests (push,
then pull). The in-app timer runs every 5 minutes and WorkManager every 15
minutes, so with the app open all day one phone can issue roughly 24 requests
an hour — 17,000+ per month on its own. Two or three phones exhaust the tunnel
mid-month, which would break every device at once.

## Requirements

- A full month of operation on several phones must stay inside the free tier.
- Edits must still reach the server without a manual sync, and incoming changes
  must still arrive within a predictable window.
- Manual "Sync now" stays available for an immediate refresh before a demo.

## Decisions

1. **Skip the push request when there is nothing to push.** `PushSync` already
   reads the changed classes, events, and statuses locally before calling the
   gateway. When all three lists are empty there is no ack to apply and no
   cursor to advance, so the POST is redundant. Return success locally instead.
   Idle cycles then cost one request (the pull), not two.
2. **Move both periodic timers to 30 minutes.** WorkManager's minimum is 15
   minutes, so 30 is valid. Both timers remain: the in-app one keeps the app
   responsive when Android delays the OS job; WorkManager survives the app
   being killed. They call the same facade, and duplicate runs are harmless.
3. **Keep immediate sync on the paths that need it:** sign-in, manual
   "Sync now" in Settings, and pull-to-refresh on Home.

## Budget

Worst case, every phone is open 24/7 and both timers fire independently:

- 2 cycles/hour from the in-app timer + 2 from WorkManager = 4 cycles/hour.
- Idle cycle: 1 request. Cycle with local edits: 2 requests.
- 4 × 24 × 30 = **2,880 requests/month/phone** idle,
  **5,760** if every cycle carries an edit.
- Idle: six phones ≈ 17,280 requests. Even in the unrealistic worst case where
  every cycle carries an edit, three phones ≈ 17,280. Login, health checks,
  and token refreshes add only a few dozen per month.

Data volume is far below the 1 GB cap: a pull response for a demo timetable is
a few kilobytes, so even 20,000 cycles are tens of megabytes.

## Verification

- Unit test: an idle push sends no request and reports success.
- Unit test: the cadence constants and the monthly budget arithmetic.
- Full suite, `flutter analyze`, then a CI release installed on the TECNO LJ6.
