import 'package:flutter_test/flutter_test.dart';
import 'package:klasify/features/sync/application/sync_cadence.dart';

void main() {
  test('both periodic timers use the month-long budget interval', () {
    expect(SyncCadence.foreground, const Duration(minutes: 30));
    expect(SyncCadence.background, const Duration(minutes: 30));
  });

  test('the budget covers an idle month and an all-edits month', () {
    // Worst case: phone open 24/7 and both timers fire independently.
    const cyclesPerHour = 4;
    const days = 30;
    const cyclesPerMonth = cyclesPerHour * 24 * days;

    expect(cyclesPerMonth, 2880);
    expect(cyclesPerMonth * 2, SyncCadence.worstCaseRequestsPerMonthPerPhone);

    // An idle cycle skips the push, so six phones stay under 20,000. If every
    // cycle carried an edit, three still fit.
    expect(cyclesPerMonth * 6, lessThan(20000));
    expect(SyncCadence.maxPhones, 3);
    expect(SyncCadence.maxPhones * SyncCadence.worstCaseRequestsPerMonthPerPhone,
        lessThan(20000));
  });
}
