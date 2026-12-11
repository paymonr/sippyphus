import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/app.dart';
import 'package:sippyphus/state/app_state.dart';
import 'package:sippyphus/update/update_controller.dart';
import 'package:sippyphus/update/version.dart';

import '../fakes.dart';

class Harness {
  Harness._(this.repo, this.sched, this.clock, this.sounds, this.state) {
    updates = UpdateController(
        source: releases, installer: installer, state: state, current: AppVersion(1, 0, 0));
  }

  final files = FakeBackupFiles();
  final releases = FakeReleaseSource();
  final installer = FakeInstaller();
  late final UpdateController updates;

  final FakeRepository repo;
  final FakeScheduler sched;
  final FakeClock clock;
  final FakeSoundPlayer sounds;
  final AppState state;

  static Future<Harness> create({DateTime? now}) async {
    final repo = FakeRepository();
    final sched = FakeScheduler();
    final clock = FakeClock(now ?? DateTime(2026, 12, 10, 13));
    final sounds = FakeSoundPlayer();
    final state =
        AppState(repo: repo, reminders: sched, sounds: sounds, clock: clock.call);
    await state.load();
    return Harness._(repo, sched, clock, sounds, state);
  }
}

/// Pumps the app with the phone's reduce-motion setting on, so the scenes and
/// string lights hold still and pumpAndSettle can settle. With [motion] the
/// app animates as on a phone: pump frames by hand, pumpAndSettle won't settle.
Future<void> pumpApp(WidgetTester tester, Harness h, {Widget Function(Harness)? build, bool motion = false}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !motion);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(build?.call(h) ?? SippyphusApp(state: h.state, backupFiles: h.files, updates: h.updates));
  if (motion) {
    await tester.pump(const Duration(seconds: 1));
  } else {
    await tester.pumpAndSettle();
  }
}
