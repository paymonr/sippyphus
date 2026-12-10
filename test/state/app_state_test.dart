import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/backup/backup_codec.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/state/app_state.dart';

import '../fakes.dart';

void main() {
  late FakeRepository repo;
  late FakeScheduler sched;
  late FakeClock clock;
  late AppState state;
  final dec10 = LocalDate(2026, 12, 10);

  setUp(() async {
    repo = FakeRepository();
    sched = FakeScheduler();
    clock = FakeClock(DateTime(2026, 12, 10, 13));
    state = AppState(repo: repo, reminders: sched, clock: clock.call);
    await state.load();
  });

  test('first load creates goal 2500 effective today', () {
    expect(repo.goals, {dec10: 2500});
    expect(state.todayGoalMl, 2500);
    expect(state.today, dec10);
    expect(state.todayTotalMl, 0);
  });

  test('second load does not add another goal', () async {
    clock.now = DateTime(2026, 12, 12, 9);
    final s2 = AppState(repo: repo, reminders: sched, clock: clock.call);
    await s2.load();
    expect(repo.goals.length, 1);
  });

  test('addDrink persists, totals and reschedules', () async {
    final before = sched.applyCount;
    var notified = 0;
    state.addListener(() => notified++);
    await state.addDrink(250);
    expect(state.todayTotalMl, 250);
    expect(repo.entries.single.amountMl, 250);
    expect(sched.applyCount, greaterThan(before));
    expect(notified, greaterThan(0));
  });

  test('todayEntries newest first', () async {
    await state.addDrink(100, atLocal: DateTime(2026, 12, 10, 9));
    await state.addDrink(200, atLocal: DateTime(2026, 12, 10, 11));
    expect(state.todayEntries.map((e) => e.amountMl), [200, 100]);
  });

  test('reaching goal leaves no reminder firing today', () async {
    await state.updateSettings(state.settings.copyWith(
        reminders: state.settings.reminders.copyWith(enabled: true)));
    expect(sched.lastPlan!.any((r) => r.firstFireLocal.day == 10), isTrue);
    await state.addDrink(2500);
    expect(sched.lastPlan!.any((r) => r.firstFireLocal.day == 10), isFalse);
  });

  test('out-of-range drinks rejected, nothing saved', () async {
    expect(() => state.addDrink(0), throwsArgumentError);
    expect(() => state.addDrink(5001), throwsArgumentError);
    expect(repo.entries, isEmpty);
  });

  test('out-of-range goal rejected', () {
    expect(() => state.setGoal(100), throwsArgumentError);
    expect(() => state.setGoal(10001), throwsArgumentError);
    expect(repo.goals, {dec10: 2500});
  });

  test('undo removes the drink', () async {
    final e = await state.addDrink(250);
    await state.undo(e);
    expect(state.todayTotalMl, 0);
    expect(repo.entries, isEmpty);
  });

  test('midnight: refresh moves today and notifies', () async {
    await state.addDrink(500);
    clock.now = DateTime(2026, 12, 11, 0, 5);
    var notified = 0;
    state.addListener(() => notified++);
    await state.refresh();
    expect(state.today, LocalDate(2026, 12, 11));
    expect(state.todayTotalMl, 0);
    expect(notified, greaterThan(0));
  });

  test('edit across midnight moves entry to the new day', () async {
    final e = await state.addDrink(300, atLocal: DateTime(2026, 12, 10, 23, 50));
    await state.editEntry(e, atLocal: DateTime(2026, 12, 11, 0, 10));
    expect(state.entriesOn(LocalDate(2026, 12, 11)).single.amountMl, 300);
    expect(state.entriesOn(dec10), isEmpty);
  });

  test('edit amount keeps time and day', () async {
    final e = await state.addDrink(300, atLocal: DateTime(2026, 12, 10, 9));
    await state.editEntry(e, amountMl: 400);
    final edited = state.entriesOn(dec10).single;
    expect(edited.amountMl, 400);
    expect(edited.localTime, DateTime(2026, 12, 10, 9));
    expect(() => state.editEntry(edited, amountMl: 0), throwsArgumentError);
  });

  test('deleteEntry', () async {
    final e = await state.addDrink(300);
    await state.deleteEntry(e);
    expect(state.todayEntries, isEmpty);
  });

  test('reminders: permission denied keeps them off', () async {
    sched.grant = false;
    expect(await state.setRemindersEnabled(true), isFalse);
    expect(state.settings.reminders.enabled, isFalse);
    expect(sched.lastPlan, isEmpty);
  });

  test('reminders: permission granted turns them on', () async {
    expect(await state.setRemindersEnabled(true), isTrue);
    expect(state.settings.reminders.enabled, isTrue);
    expect(sched.lastPlan, isNotEmpty);
    expect(await state.setRemindersEnabled(false), isTrue);
    expect(sched.lastPlan, isEmpty);
  });

  test('raising goal today leaves yesterday judged at old goal', () async {
    await repo.setGoal(LocalDate(2026, 12, 1), 2500);
    await state.load();
    await state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 12));
    await state.setGoal(3000);
    final s = state.summaries(LocalDate(2026, 12, 9), dec10);
    expect(s.first.goalMl, 2500);
    expect(s.first.goalMet, isTrue);
    expect(s.last.goalMl, 3000);
    expect(state.currentGoalMl, 3000);
  });

  test('updateSettings validates', () {
    expect(() => state.updateSettings(state.settings.copyWith(quickAddMl: [])),
        throwsArgumentError);
    expect(() => state.updateSettings(state.settings.copyWith(quickAddMl: [1, 2, 3, 4, 5])),
        throwsArgumentError);
  });

  test('updateSettings persists unit', () async {
    await state.updateSettings(state.settings.copyWith(unit: VolumeUnit.flOz));
    expect(repo.settings.unit, VolumeUnit.flOz);
  });

  test('export and restore', () async {
    await state.addDrink(700);
    final data = state.exportData();
    expect(data.entries.single.amountMl, 700);
    await state.restore(BackupData(
        entries: [Entry.at(DateTime(2026, 12, 10, 8), 900)],
        goals: [GoalChange(LocalDate(2026, 11, 1), 2000)],
        settings: AppSettings.defaults().copyWith(unit: VolumeUnit.flOz),
        exportedAtUtc: DateTime.utc(2026)));
    expect(state.todayTotalMl, 900);
    expect(state.todayGoalMl, 2000);
    expect(state.settings.unit, VolumeUnit.flOz);
  });

  test('failed restore leaves state unchanged', () async {
    await state.addDrink(700);
    repo.failReplace = true;
    await expectLater(
        state.restore(BackupData(
            entries: [],
            goals: [GoalChange(dec10, 2000)],
            settings: AppSettings.defaults(),
            exportedAtUtc: DateTime.utc(2026))),
        throwsA(isA<RestoreException>()
            .having((e) => e.dataReplaced, 'dataReplaced', isFalse)));
    expect(state.todayTotalMl, 700);
  });

  test('restore that fails after saving says the data was replaced', () async {
    repo.failReadsAfterReplace = true;
    await expectLater(
        state.restore(BackupData(
            entries: [],
            goals: [GoalChange(dec10, 2000)],
            settings: AppSettings.defaults(),
            exportedAtUtc: DateTime.utc(2026))),
        throwsA(isA<RestoreException>()
            .having((e) => e.dataReplaced, 'dataReplaced', isTrue)));
  });

  test('restore whose permission request fails leaves data unchanged', () async {
    await state.addDrink(700);
    sched.failPermission = true;
    await expectLater(
        state.restore(BackupData(
            entries: [],
            goals: [GoalChange(dec10, 2000)],
            settings: AppSettings.defaults().copyWith(
                reminders: AppSettings.defaults().reminders.copyWith(enabled: true)),
            exportedAtUtc: DateTime.utc(2026))),
        throwsA(isA<RestoreException>()
            .having((e) => e.dataReplaced, 'dataReplaced', isFalse)));
    expect(state.todayTotalMl, 700);
  });

  test('refresh on the same day still reschedules reminders', () async {
    // After the phone's time zone changes, reminders must be re-planned on
    // resume even though the date is unchanged.
    final before = sched.applyCount;
    clock.now = DateTime(2026, 12, 10, 15);
    await state.refresh();
    expect(sched.applyCount, before + 1);
  });

  test('stats reflect entries', () async {
    await state.addDrink(2500);
    expect(state.stats.currentStreak, 1);
    expect(state.firstDay, dec10);
  });

  test('drink logged after midnight without resume moves Today to the new day', () async {
    await state.addDrink(500);
    clock.now = DateTime(2026, 12, 11, 0, 30);
    await state.addDrink(250);
    expect(state.today, LocalDate(2026, 12, 11));
    expect(state.todayTotalMl, 250);
  });

  BackupData withReminders() => BackupData(
      entries: [],
      goals: [GoalChange(dec10, 2000)],
      settings: AppSettings.defaults().copyWith(
          reminders: const ReminderConfig(enabled: true)),
      exportedAtUtc: DateTime.utc(2026));

  test('restore with reminders on asks for permission; denied turns them off', () async {
    sched.grant = false;
    final result = await state.restore(withReminders());
    expect(sched.permissionRequests, 1);
    expect(state.settings.reminders.enabled, isFalse);
    expect(repo.settings.reminders.enabled, isFalse);
    expect(sched.lastPlan, isEmpty);
    expect(result.remindersTurnedOff, isTrue);
  });

  test('restore with reminders on and permission granted keeps them', () async {
    final result = await state.restore(withReminders());
    expect(state.settings.reminders.enabled, isTrue);
    expect(sched.lastPlan, isNotEmpty);
    expect(result.remindersTurnedOff, isFalse);
  });
}
