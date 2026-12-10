import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/data/sqlite_water_repository.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late SqliteWaterRepository repo;

  setUp(() async {
    repo = await SqliteWaterRepository.open(
        path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });
  tearDown(() => repo.close());

  final e1 = Entry(
      loggedAtUtc: DateTime.utc(2026, 12, 11, 7, 30),
      localDate: LocalDate(2026, 12, 10),
      utcOffsetMinutes: -480,
      amountMl: 250);

  test('add returns entry with id and round-trips all fields', () async {
    final saved = await repo.addEntry(e1);
    expect(saved.id, isNotNull);
    expect(await repo.allEntries(), [saved]);
    expect(saved.copyWith(id: null).localDate, e1.localDate);
  });

  test('allEntries ascending by time', () async {
    final later = Entry.at(DateTime(2026, 12, 12, 9), 500);
    await repo.addEntry(later);
    await repo.addEntry(e1);
    final all = await repo.allEntries();
    expect(all.map((e) => e.amountMl), [250, 500]);
  });

  test('update and delete', () async {
    final saved = await repo.addEntry(e1);
    await repo.updateEntry(saved.copyWith(amountMl: 300));
    expect((await repo.allEntries()).single.amountMl, 300);
    await repo.deleteEntry(saved.id!);
    expect(await repo.allEntries(), isEmpty);
  });

  test('setGoal upserts by date', () async {
    await repo.setGoal(LocalDate(2026, 12, 10), 2000);
    await repo.setGoal(LocalDate(2026, 12, 10), 3000);
    await repo.setGoal(LocalDate(2026, 12, 1), 2500);
    final goals = await repo.goalChanges();
    expect(goals.toSet(), {
      GoalChange(LocalDate(2026, 12, 10), 3000),
      GoalChange(LocalDate(2026, 12, 1), 2500),
    });
  });

  test('settings default then round-trip', () async {
    expect(await repo.loadSettings(), AppSettings.defaults());
    final s = AppSettings.defaults().copyWith(
        unit: VolumeUnit.flOz,
        quickAddMl: [100, 200, 300],
        reminders: const ReminderConfig(
            enabled: true, intervalHours: 3, startMinutes: 420, endMinutes: 1320));
    await repo.saveSettings(s);
    expect(await repo.loadSettings(), s);
  });

  test('replaceAll swaps everything', () async {
    await repo.addEntry(e1);
    await repo.setGoal(LocalDate(2026, 12, 1), 2000);
    final newEntry = Entry.at(DateTime(2026, 11, 1, 8), 750);
    final s = AppSettings.defaults().copyWith(unit: VolumeUnit.flOz);
    await repo.replaceAll([newEntry], [GoalChange(LocalDate(2026, 11, 1), 1800)], s);
    final all = await repo.allEntries();
    expect(all.single.amountMl, 750);
    expect(await repo.goalChanges(), [GoalChange(LocalDate(2026, 11, 1), 1800)]);
    expect(await repo.loadSettings(), s);
  });

  test('replaceAll rolls back on failure', () async {
    await repo.addEntry(e1);
    await repo.setGoal(LocalDate(2026, 12, 1), 2000);
    final bad = Entry.at(DateTime(2026, 11, 1, 8), 0); // violates CHECK
    await expectLater(
        repo.replaceAll([Entry.at(DateTime(2026, 11, 1, 7), 100), bad],
            [GoalChange(LocalDate(2026, 11, 1), 1800)], AppSettings.defaults()),
        throwsA(anything));
    expect((await repo.allEntries()).single.amountMl, 250);
    expect(await repo.goalChanges(), [GoalChange(LocalDate(2026, 12, 1), 2000)]);
  });

  test('meta values round-trip and are separate from user data', () async {
    expect(await repo.getMeta('lastUpdateCheck'), isNull);
    await repo.setMeta('lastUpdateCheck', 'x');
    await repo.replaceAll([], [GoalChange(LocalDate(2026, 1, 1), 2000)], AppSettings.defaults());
    expect(await repo.getMeta('lastUpdateCheck'), 'x');
  });
}
