import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/sounds.dart';

import 'helpers.dart';

Future<void> openSoundEffects(WidgetTester tester) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
  final f = find.text('Sound & effects');
  await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// [f] inside the 'drink' or 'reminder' sound list.
Finder inList(String list, Finder f) =>
    find.descendant(of: find.byKey(ValueKey('section-$list')), matching: f);

Future<void> tapIn(WidgetTester tester, String list, Finder f) async {
  final target = inList(list, f);
  await tester.scrollUntilVisible(target, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

List<double> rowTops(WidgetTester tester, String list, List<String> names) =>
    [for (final n in names) tester.getTopLeft(inList(list, find.text(n))).dy];

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('the Settings row says what is chosen', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sound & effects'), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text('Plip · Ripple'), findsOneWidget);
  });

  testWidgets('the drink sound list is Off, then the six sounds in order', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    final ys = rowTops(tester, 'drink', ['Off', 'Bloop', 'Drip', 'Glug', 'Gulp', 'Plip', 'Pop']);
    expect(ys, [...ys]..sort());
    expect(inList('drink', find.text('Phone default')), findsNothing);
  });

  testWidgets('the reminder sound list starts with Phone default', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tester.scrollUntilVisible(inList('reminder', find.text('Pop')), 100,
        scrollable: find.byType(Scrollable).first);
    final ys = rowTops(tester, 'reminder', ['Phone default', 'Bloop', 'Drip', 'Glug', 'Gulp', 'Plip', 'Pop']);
    expect(ys, [...ys]..sort());
    expect(inList('reminder', find.text('Off')), findsNothing);
  });

  testWidgets('play previews a sound without choosing it', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tapIn(tester, 'drink', find.byTooltip('Play Glug'));
    expect(h.sounds.played, [AppSound.glug]);
    expect(h.state.settings.drinkSound, AppSound.plip);
  });

  testWidgets('picking a sound plays it and saves it', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tapIn(tester, 'drink', find.text('Pop'));
    expect(h.state.settings.drinkSound, AppSound.pop);
    expect(h.repo.settings.drinkSound, AppSound.pop);
    expect(h.sounds.played, [AppSound.pop]);
  });

  testWidgets('choosing Off turns the drink sound off', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tapIn(tester, 'drink', find.text('Off'));
    expect(h.state.settings.drinkSound, isNull);
    expect(h.sounds.played, isEmpty);
  });

  testWidgets('choosing a reminder sound saves it, plays it and reschedules reminders', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tapIn(tester, 'reminder', find.text('Drip'));
    expect(h.state.settings.reminderSound, AppSound.drip);
    expect(h.sched.lastSound, AppSound.drip);
    expect(h.sounds.played, [AppSound.drip]);
  });

  testWidgets('choosing Phone default goes back to the phone sound', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(reminderSound: AppSound.drip));
    await pumpApp(tester, h);
    await openSoundEffects(tester);
    await tapIn(tester, 'reminder', find.text('Phone default'));
    expect(h.state.settings.reminderSound, isNull);
    expect(h.sched.lastSound, isNull);
  });
}
