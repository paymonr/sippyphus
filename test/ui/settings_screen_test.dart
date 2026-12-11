import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/backup/backup_codec.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';

import 'helpers.dart';

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Uint8List validBackup() => encodeBackup(BackupData(
    entries: [Entry.at(DateTime(2026, 12, 10, 8), 900)],
    goals: [GoalChange(LocalDate(2026, 11, 1), 2000)],
    settings: AppSettings.defaults(),
    exportedAtUtc: DateTime.utc(2026, 12, 9)));

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('export saves a valid backup file', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(700);
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Export backup');
    expect(h.files.savedName, 'sippyphus-backup-2026-12-10.json.gz');
    expect(decodeBackup(h.files.saved!).entries.single.amountMl, 700);
    expect(find.text('Backup saved'), findsOneWidget);
  });

  testWidgets('import valid backup after confirming replaces data', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(700);
    h.files.toPick = validBackup();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    expect(find.text('Replace all data with this backup? Your current data will be lost.'),
        findsOneWidget);
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(h.state.todayTotalMl, 900);
    expect(h.state.todayGoalMl, 2000);
  });

  testWidgets('import cancelled at confirmation leaves data', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(700);
    h.files.toPick = validBackup();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(h.state.todayTotalMl, 700);
  });

  testWidgets('import garbage shows error and leaves data', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(700);
    h.files.toPick = Uint8List.fromList(utf8.encode('not a backup'));
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    expect(find.text("This file isn't a Sippyphus backup."), findsOneWidget);
    expect(h.state.todayTotalMl, 700);
  });

  testWidgets('restore that fails after saving tells the user to reopen', (tester) async {
    final h = await Harness.create();
    h.files.toPick = validBackup();
    await pumpApp(tester, h);
    await openSettings(tester);
    h.repo.failReadsAfterReplace = true;
    await tapText(tester, 'Import backup');
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            "The backup was restored, but Sippyphus couldn't load it. Close and reopen the app."),
        findsOneWidget);
    expect(find.textContaining("Your data hasn't changed"), findsNothing);
  });

  testWidgets('file that fails to open shows an error', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(700);
    h.files.pickError = Exception('cloud provider offline');
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    expect(find.text("Couldn't open that file. Try again, or pick another file."),
        findsOneWidget);
    expect(h.state.todayTotalMl, 700);
  });

  testWidgets('file too big to be a backup shows why', (tester) async {
    final h = await Harness.create();
    h.files.pickError = BackupFormatException.tooLarge;
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    expect(find.text('This file is too big to be a Sippyphus backup.'), findsOneWidget);
  });

  testWidgets('reminders denied stays off with a message', (tester) async {
    final h = await Harness.create();
    h.sched.grant = false;
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Remind me to drink');
    expect(h.state.settings.reminders.enabled, isFalse);
    expect(find.text('Notifications are blocked — allow them in Android settings'),
        findsOneWidget);
    expect(find.text('Every'), findsNothing);
  });

  testWidgets('reminders granted shows schedule options', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Remind me to drink');
    expect(h.state.settings.reminders.enabled, isTrue);
    expect(find.text('Every'), findsOneWidget);
  });

  testWidgets('switching to fl oz changes Today', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tester.tap(find.text('fl oz'));
    await tester.pumpAndSettle();
    expect(h.state.settings.unit, VolumeUnit.flOz);
    await tester.tap(find.text('Today').last);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const ValueKey('today-total'))).data, '0 fl oz');
    expect(find.text('of 84.5 fl oz · 0%'), findsOneWidget);
  });

  testWidgets('daily goal can be changed and is validated', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Daily goal');
    await tester.enterText(find.byType(TextField), '100');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a goal between 250 ml and 10 L'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(h.state.todayGoalMl, 3000);
  });

  testWidgets('quick-add buttons: add up to 4, edit, remove down to 1', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    for (final ml in ['330', '1000']) {
      await tapText(tester, 'Add button');
      await tester.enterText(find.byType(TextField), ml);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }
    expect(h.state.settings.quickAddMl, [250, 500, 330, 1000]);
    expect(find.text('Add button'), findsNothing);

    await tester.scrollUntilVisible(find.byKey(const ValueKey('quick-0')), -100,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byKey(const ValueKey('quick-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quick-0')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '200');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(h.state.settings.quickAddMl.first, 200);

    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(find.byTooltip('Remove button').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove button').first);
      await tester.pumpAndSettle();
    }
    expect(h.state.settings.quickAddMl.length, 1);
    expect(find.byTooltip('Remove button'), findsNothing);
  });

  testWidgets('restoring a backup with reminders on a phone that refuses notifications says so',
      (tester) async {
    final h = await Harness.create();
    h.sched.grant = false;
    h.files.toPick = encodeBackup(BackupData(
        entries: [],
        goals: [GoalChange(LocalDate(2026, 11, 1), 2000)],
        settings: AppSettings.defaults().copyWith(reminders: const ReminderConfig(enabled: true)),
        exportedAtUtc: DateTime.utc(2026, 12, 9)));
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapText(tester, 'Import backup');
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    expect(find.text('Backup restored. Reminders are off until you allow notifications.'),
        findsOneWidget);
  });
}
