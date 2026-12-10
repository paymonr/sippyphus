import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/state/app_state.dart';
import 'package:sippyphus/update/update_controller.dart';
import 'package:sippyphus/update/version.dart';

import '../fakes.dart';

void main() {
  late FakeRepository repo;
  late FakeClock clock;
  late AppState state;
  late FakeReleaseSource source;
  late FakeInstaller installer;
  late UpdateController c;

  setUp(() async {
    repo = FakeRepository();
    clock = FakeClock(DateTime.utc(2026, 12, 10, 12).toLocal());
    state = AppState(repo: repo, reminders: FakeScheduler(), clock: clock.call);
    await state.load();
    source = FakeReleaseSource();
    installer = FakeInstaller();
    c = UpdateController(
        source: source, installer: installer, state: state, current: AppVersion(1, 0, 0));
  });

  test('auto check disabled makes no request', () async {
    await state.updateSettings(state.settings.copyWith(autoUpdateCheck: false));
    await c.autoCheck();
    expect(source.calls, 0);
  });

  test('auto check finds newer release and records the time', () async {
    source.result = fakeRelease();
    await c.autoCheck();
    expect(c.pending!.version.toString(), '1.2.0');
    expect(repo.meta[UpdateController.lastCheckKey], isNotNull);
  });

  test('auto check at most once a day', () async {
    await c.autoCheck();
    clock.now = clock.now.add(const Duration(hours: 23));
    await c.autoCheck();
    expect(source.calls, 1);
    clock.now = clock.now.add(const Duration(hours: 1));
    await c.autoCheck();
    expect(source.calls, 2);
  });

  test('auto check failure is silent and retried next time', () async {
    source.fail = true;
    await c.autoCheck();
    expect(c.pending, isNull);
    expect(repo.meta[UpdateController.lastCheckKey], isNull);
    source.fail = false;
    await c.autoCheck();
    expect(source.calls, 2);
  });

  test('dismissed version is not offered again automatically this session', () async {
    source.result = fakeRelease();
    await c.autoCheck();
    c.dismiss();
    expect(c.pending, isNull);
    repo.meta.clear();
    await c.autoCheck();
    expect(c.pending, isNull);
  });

  test('manual check results', () async {
    expect(await c.checkNow(), ManualCheckResult.upToDate);
    source.result = fakeRelease();
    expect(await c.checkNow(), ManualCheckResult.available);
    expect(c.pending, isNotNull);
    c.dismiss();
    expect(await c.checkNow(), ManualCheckResult.available);
    source.fail = true;
    expect(await c.checkNow(), ManualCheckResult.failed);
  });

  test('install delegates to installer with progress', () async {
    final progress = <double>[];
    await c.install(fakeRelease(), onProgress: progress.add);
    expect(installer.installed!.version.toString(), '1.2.0');
    expect(progress, [0.5]);
  });
}
