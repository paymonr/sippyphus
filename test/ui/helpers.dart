import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/app.dart';
import 'package:sippyphus/state/app_state.dart';

import '../fakes.dart';

class Harness {
  Harness._(this.repo, this.sched, this.clock, this.state);

  final files = FakeBackupFiles();

  final FakeRepository repo;
  final FakeScheduler sched;
  final FakeClock clock;
  final AppState state;

  static Future<Harness> create({DateTime? now}) async {
    final repo = FakeRepository();
    final sched = FakeScheduler();
    final clock = FakeClock(now ?? DateTime(2026, 12, 10, 13));
    final state = AppState(repo: repo, reminders: sched, clock: clock.call);
    await state.load();
    return Harness._(repo, sched, clock, state);
  }
}

Future<void> pumpApp(WidgetTester tester, Harness h, {Widget Function(Harness)? build}) async {
  await tester.pumpWidget(build?.call(h) ?? SippyphusApp(state: h.state, backupFiles: h.files));
  await tester.pumpAndSettle();
}
