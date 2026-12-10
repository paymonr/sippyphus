import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/sounds.dart';

import 'helpers.dart';

Future<void> openSoundSetting(WidgetTester tester, String title) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
  final f = find.text(title);
  await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder inDialog(Finder f) => find.descendant(of: find.byType(Dialog), matching: f);

String subtitleOf(WidgetTester tester, String title) {
  final tile = tester.widget<ListTile>(
      find.ancestor(of: find.text(title), matching: find.byType(ListTile)).first);
  return (tile.subtitle! as Text).data!;
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('Sounds shows Plip and Phone default by default', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Reminder sound'), 100,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Sounds'), findsOneWidget);
    expect(subtitleOf(tester, 'Drink sound'), 'Plip');
    expect(subtitleOf(tester, 'Reminder sound'), 'Phone default');
  });

  testWidgets('the drink sound list is Off, then the six sounds in order', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Drink sound');
    final names = ['Off', 'Bloop', 'Drip', 'Glug', 'Gulp', 'Plip', 'Pop'];
    final ys = [for (final n in names) tester.getTopLeft(inDialog(find.text(n))).dy];
    expect(ys, [...ys]..sort());
    expect(inDialog(find.text('Phone default')), findsNothing);
  });

  testWidgets('the reminder sound list starts with Phone default', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Reminder sound');
    final names = ['Phone default', 'Bloop', 'Drip', 'Glug', 'Gulp', 'Plip', 'Pop'];
    final ys = [for (final n in names) tester.getTopLeft(inDialog(find.text(n))).dy];
    expect(ys, [...ys]..sort());
    expect(inDialog(find.text('Off')), findsNothing);
  });

  testWidgets('play previews a sound without choosing it', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Drink sound');
    await tester.tap(find.byTooltip('Play Glug'));
    await tester.pumpAndSettle();
    expect(h.sounds.played, [AppSound.glug]);
    expect(h.state.settings.drinkSound, AppSound.plip);
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('choosing a drink sound saves it, plays it and closes the list', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Drink sound');
    await tester.tap(inDialog(find.text('Pop')));
    await tester.pumpAndSettle();
    expect(h.state.settings.drinkSound, AppSound.pop);
    expect(h.repo.settings.drinkSound, AppSound.pop);
    expect(h.sounds.played, [AppSound.pop]);
    expect(find.byType(Dialog), findsNothing);
    expect(subtitleOf(tester, 'Drink sound'), 'Pop');
  });

  testWidgets('choosing Off turns the drink sound off', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Drink sound');
    await tester.tap(inDialog(find.text('Off')));
    await tester.pumpAndSettle();
    expect(h.state.settings.drinkSound, isNull);
    expect(h.sounds.played, isEmpty);
    expect(subtitleOf(tester, 'Drink sound'), 'Off');
  });

  testWidgets('choosing a reminder sound saves it and reschedules reminders', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Reminder sound');
    await tester.tap(inDialog(find.text('Drip')));
    await tester.pumpAndSettle();
    expect(h.state.settings.reminderSound, AppSound.drip);
    expect(h.sched.lastSound, AppSound.drip);
    expect(subtitleOf(tester, 'Reminder sound'), 'Drip');
  });

  testWidgets('choosing Phone default goes back to the phone sound', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(reminderSound: AppSound.drip));
    await pumpApp(tester, h);
    await openSoundSetting(tester, 'Reminder sound');
    await tester.tap(inDialog(find.text('Phone default')));
    await tester.pumpAndSettle();
    expect(h.state.settings.reminderSound, isNull);
    expect(h.sched.lastSound, isNull);
  });
}
