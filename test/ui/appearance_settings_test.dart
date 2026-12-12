import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/settings_screen.dart';
import 'package:sippyphus/ui/sound_effects_screen.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

import 'helpers.dart';

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
}

Future<void> tapShown(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 100, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> openEffects(WidgetTester tester) async {
  await openSettings(tester);
  await tapShown(tester, find.text('Water, people and lights'));
}

SipTheme themeOf(WidgetTester tester, Type screen) =>
    Theme.of(tester.element(find.byType(screen))).extension<SipTheme>()!;

IconButton buttonOf(WidgetTester tester, Finder tooltip) =>
    tester.widget<IconButton>(find.ancestor(of: tooltip, matching: find.byType(IconButton)));

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  testWidgets('picking Hill changes the look', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tapShown(tester, find.byKey(const ValueKey('look-hill')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.state.settings.look, Look.hill);
    expect(h.repo.settings.look, Look.hill);
    expect(themeOf(tester, SettingsScreen).look, Look.hill);
    expect(tester.getSemantics(find.byKey(const ValueKey('look-hill'))), isSemantics(isSelected: true));
  });

  testWidgets('picking Dark forces dark', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    expect(themeOf(tester, SettingsScreen).isDark, isFalse);
    await tapShown(tester, find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.state.settings.brightness, BrightnessPref.dark);
    expect(themeOf(tester, SettingsScreen).isDark, isTrue);
  });

  testWidgets('water effect choice is saved', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openEffects(tester);
    expect(find.text('What the water does when you log a drink. Still also turns off the moving waves.'),
        findsOneWidget);
    await tapShown(tester, find.text('Bubbles'));
    expect(h.state.settings.waterEffect, WaterEffect.bubbles);
    expect(h.repo.settings.waterEffect, WaterEffect.bubbles);
  });

  testWidgets('Wave pool can be chosen, with its description and preview', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openEffects(tester);
    final tile = find.widgetWithText(RadioListTile<WaterEffect>, 'Wave pool');
    await tester.scrollUntilVisible(tile, 100, scrollable: find.byType(Scrollable).first);
    expect(find.descendant(of: tile, matching: find.text('A set of swells rolls in, each bigger than the last, and everyone rides them')),
        findsOneWidget);
    expect(tester.widget<EffectPreview>(find.descendant(of: tile, matching: find.byType(EffectPreview))).effect,
        WaterEffect.wavePool);
    await tapShown(tester, find.text('Wave pool'));
    expect(h.state.settings.waterEffect, WaterEffect.wavePool);
    expect(h.repo.settings.waterEffect, WaterEffect.wavePool);
  });

  for (final (key, name) in [('swimmers', 'Swimmers'), ('floaters', 'Floaters'), ('fish', 'Fish')]) {
    testWidgets('$name is a slider from 0 to 9 and the choice is saved', (tester) async {
      final h = await Harness.create();
      await pumpApp(tester, h);
      await openEffects(tester);
      final finder = find.byKey(ValueKey('people-$key'));
      await tester.scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      final slider = tester.widget<Slider>(finder);
      expect(slider.min, 0);
      expect(slider.max, 9);
      expect(slider.divisions, 9);
      expect(slider.value, 3);
      expect(find.text(name), findsOneWidget);
      // All the way right is 9.
      await tester.drag(finder, const Offset(600, 0));
      await tester.pumpAndSettle();
      int now(AppSettings s) => switch (key) { 'swimmers' => s.swimmers, 'floaters' => s.floaters, _ => s.fish };
      expect(now(h.state.settings), 9);
      expect(now(h.repo.settings), 9);
      // All the way left is 0.
      await tester.drag(finder, const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(now(h.state.settings), 0);
      expect(now(h.repo.settings), 0);
    });
  }

  testWidgets('string lights choice is saved and the note is shown', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openEffects(tester);
    await tapShown(tester, find.text('Warm yellow'));
    expect(h.state.settings.stringLights, StringLights.warmYellow);
    expect(h.repo.settings.stringLights, StringLights.warmYellow);
    expect(find.textContaining('in light mode the bulbs are off'), findsOneWidget);
  });

  testWidgets('every v1 setting is still reachable', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    for (final text in ['Daily goal', 'fl oz', 'Add button', 'Remind me to drink', 'Export backup',
        'Import backup', 'Check for updates automatically', 'Check for updates']) {
      await tester.scrollUntilVisible(find.text(text), 100, scrollable: find.byType(Scrollable).first);
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.scrollUntilVisible(find.textContaining('Version '), 100, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('GNU GPL'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Drink and reminder sounds'), -100, scrollable: find.byType(Scrollable).first);
    await tapShown(tester, find.text('Drink and reminder sounds'));
    expect(find.byType(SoundsScreen), findsOneWidget);
    expect(find.text('Drink sound'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reminder sound'), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text('Reminder sound'), findsOneWidget);
  });

  for (final look in Look.values) {
    testWidgets('no overflow at text scale 1.5: $look', (tester) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await Harness.create();
      await h.state.updateSettings(h.state.settings.copyWith(look: look, unit: VolumeUnit.flOz));
      await h.state.setRemindersEnabled(true);
      await pumpApp(tester, h);
      await openSettings(tester);
      expect(tester.takeException(), isNull);
      await tester.fling(find.byType(Scrollable).first, const Offset(0, -6000), 3000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.fling(find.byType(Scrollable).first, const Offset(0, 6000), 3000);
      await tester.pumpAndSettle();
      for (final row in ['Drink and reminder sounds', 'Water, people and lights']) {
        await tapShown(tester, find.text(row));
        expect(tester.takeException(), isNull);
        await tester.fling(find.byType(Scrollable).first, const Offset(0, -6000), 3000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: row);
        await tester.fling(find.byType(Scrollable).first, const Offset(0, 6000), 3000);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('the theme swatches show the short names', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('look-deep')), 100, scrollable: find.byType(Scrollable).first);
    for (final look in Look.values) {
      expect(tester.getSemantics(find.byKey(ValueKey('look-${look.name}'))).label, look.displayName);
    }
    expect(find.text('Beaker'), findsOneWidget);
    expect(find.text('Deep'), findsNothing);
    expect(find.text('Hill'), findsOneWidget);
    expect(find.text('Flask'), findsOneWidget);
  });

  testWidgets('Settings has a Sounds section and an Effects section, each with its own page', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('SOUNDS'), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text('SOUNDS'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('EFFECTS'), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text('EFFECTS'), findsOneWidget);
    expect(find.text('Sound & effects'), findsNothing);

    await tapShown(tester, find.text('Water, people and lights'));
    expect(find.byType(EffectsScreen), findsOneWidget);
    for (final id in ['effect', 'people', 'lights']) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('section-$id')), 100, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(ValueKey('section-$id')), findsOneWidget, reason: id);
    }
    expect(find.byKey(const ValueKey('section-drink')), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tapShown(tester, find.text('Drink and reminder sounds'));
    expect(find.byType(SoundsScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('section-drink')), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('section-reminder')), 100, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('section-effect')), findsNothing);
    expect(find.byKey(const ValueKey('section-people')), findsNothing);
  });

  testWidgets('the Effects row says the water effect and how many people are in the water', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(swimmers: 1, floaters: 4, fish: 1, waterEffect: WaterEffect.bubbles));
    await pumpApp(tester, h);
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('Water, people and lights'), 100, scrollable: find.byType(Scrollable).first);
    expect(find.text('Bubbles · 1 swimmer, 4 floaters, 1 fish'), findsOneWidget);
  });
}
