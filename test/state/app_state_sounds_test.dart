import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/sounds.dart';
import 'package:sippyphus/state/app_state.dart';

import '../fakes.dart';

void main() {
  late FakeRepository repo;
  late FakeSoundPlayer sounds;
  late FakeScheduler sched;
  late AppState state;

  setUp(() async {
    repo = FakeRepository();
    sounds = FakeSoundPlayer();
    sched = FakeScheduler();
    state = AppState(
        repo: repo,
        reminders: sched,
        sounds: sounds,
        clock: FakeClock(DateTime(2026, 12, 10, 13)).call);
    await state.load();
  });

  test('logging a drink plays the drink sound, Plip by default', () async {
    await state.addDrink(250);
    expect(sounds.played, [AppSound.plip]);
  });

  test('logging a drink plays the chosen drink sound', () async {
    await state.updateSettings(state.settings.copyWith(drinkSound: AppSound.glug));
    await state.addDrink(250);
    expect(sounds.played, [AppSound.glug]);
  });

  test('with the drink sound off, logging a drink is silent', () async {
    await state.updateSettings(state.settings.copyWith(clearDrinkSound: true));
    await state.addDrink(250);
    expect(sounds.played, isEmpty);
  });

  group('party chime', () {
    test('a drink that reaches the goal plays the drink sound and the party chime', () async {
      await state.addDrink(2000);
      expect(sounds.chimes, 0);
      await state.addDrink(500);
      expect(sounds.played, [AppSound.plip, AppSound.plip]);
      expect(sounds.chimes, 1);
    });

    test('drinks once the goal is met play no chime', () async {
      await state.addDrink(2600);
      await state.addDrink(250);
      expect(sounds.chimes, 1);
    });

    test('with the drink sound off, reaching the goal is silent', () async {
      await state.updateSettings(state.settings.copyWith(clearDrinkSound: true));
      await state.addDrink(2500);
      expect(sounds.chimes, 0);
    });

    test('a chime that fails to play does not stop the drink being logged', () async {
      sounds.fail = true;
      await state.addDrink(2500);
      expect(state.todayTotalMl, 2500);
    });
  });

  test('a sound that fails to play does not stop the drink being logged', () async {
    sounds.fail = true;
    final e = await state.addDrink(250);
    expect(e.amountMl, 250);
    expect(state.todayTotalMl, 250);
  });

  test('editing, deleting and undoing are silent', () async {
    final e = await state.addDrink(250);
    sounds.played.clear();
    final edited = repo.entries.single;
    await state.editEntry(edited, amountMl: 300);
    await state.deleteEntry(repo.entries.single);
    await state.reinsert(e);
    await state.undo(repo.entries.single);
    expect(sounds.played, isEmpty);
  });

  test('previewSound plays the sound without logging anything', () async {
    await state.previewSound(AppSound.pop);
    expect(sounds.played, [AppSound.pop]);
    expect(state.todayTotalMl, 0);
  });

  test('a preview that fails to play is ignored', () async {
    sounds.fail = true;
    await state.previewSound(AppSound.pop);
  });

  test('reminders are scheduled with the phone default sound by default', () {
    expect(sched.applyCount, greaterThan(0));
    expect(sched.lastSound, isNull);
  });

  test('changing the reminder sound reschedules reminders with it', () async {
    final before = sched.applyCount;
    await state.updateSettings(state.settings.copyWith(reminderSound: AppSound.drip));
    expect(sched.applyCount, before + 1);
    expect(sched.lastSound, AppSound.drip);
  });

  test('the drink sound starts before reminders are rescheduled', () async {
    sched.failApply = true;
    await expectLater(state.addDrink(250), throwsStateError);
    expect(repo.entries.single.amountMl, 250);
    expect(sounds.played, [AppSound.plip]);
  });
}
