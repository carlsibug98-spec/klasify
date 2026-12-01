/// Periodic sync intervals, sized for a month on the free ngrok tunnel.
///
/// The tunnel allows 20,000 HTTP requests per month. An idle `SyncNow` cycle
/// costs one request (pull only — an empty push is skipped); a cycle carrying
/// local edits costs two. Both timers run at 30 minutes, so in the worst case
/// (phone open 24/7, both timers firing independently) one phone uses at most
/// 2,880 idle requests or 5,760 with an edit on every cycle per month. Six
/// phones stay under 20,000.
///
/// The intervals are deliberately identical: the in-app timer keeps a running
/// app fresh when Android delays WorkManager, and WorkManager survives the app
/// being killed. Neither is required for immediacy — sign-in, the Settings
/// "Sync now" button, and pull-to-refresh all sync straight away.
class SyncCadence {
  const SyncCadence._();

  /// Timer that runs while the app is in the foreground.
  static const Duration foreground = Duration(minutes: 30);

  /// WorkManager periodic task, which also runs while the app is stopped.
  static const Duration background = Duration(minutes: 30);

  /// Worst-case requests per phone per 30-day month: both timers at once,
  /// every cycle issuing two requests.
  static const int worstCaseRequestsPerMonthPerPhone = 5760;

  /// Number of phones that fit inside the tunnel's 20,000 request budget.
  static const int maxPhones = 20000 ~/ worstCaseRequestsPerMonthPerPhone;
}
