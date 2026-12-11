import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/string_lights.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

import '../fakes.dart';
import 'helpers.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Future<void> tapShown(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// The lights bar on screen now: its height, and how far from the top it sits.
(double, double) lightsBar(WidgetTester tester) {
  final f = find.byType(StringLightsBar).hitTestable(at: Alignment.topCenter);
  final bars = find.byType(StringLightsBar);
  final shown = f.evaluate().isNotEmpty ? f : bars.last;
  return (tester.getSize(shown).height, tester.getTopLeft(shown).dy);
}

SipTheme themeIn(WidgetTester tester, Finder f) => Theme.of(tester.element(f)).extension<SipTheme>()!;

Color textColour(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text).last).text.style!.color!;

Future<void> pickTime(WidgetTester tester, String hour, String minute, String period) async {
  await tester.tap(find.byKey(const ValueKey('pick-time')));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final fields = find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField));
  await tester.enterText(fields.at(0), hour);
  await tester.enterText(fields.at(1), minute);
  await tester.tap(find.text(period));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);

  for (final lights in StringLights.values) {
    testWidgets('every tab shows the lights at the top when on, none when Off: $lights', (tester) async {
      final h = await Harness.create();
      await h.state.updateSettings(h.state.settings.copyWith(stringLights: lights));
      await h.state.addDrink(500, atLocal: DateTime(2026, 12, 9, 9));
      await pumpApp(tester, h);
      final want = lights == StringLights.off ? 0.0 : 24.0;
      void expectLights(String where) {
        final (height, top) = lightsBar(tester);
        expect(height, want, reason: where);
        expect(top, 0, reason: where);
      }

      expectLights('Today');
      for (final tab in ['History', 'Stats', 'Settings']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expectLights(tab);
      }
      for (final row in ['Drink and reminder sounds', 'Water, people and lights']) {
        await tapShown(tester, find.text(row));
        expectLights(row);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('History').last);
      await tester.pumpAndSettle();
      await tapShown(tester, find.byKey(const ValueKey('day-2026-12-09')));
      expectLights('day detail');
      expect(find.text('Add drink'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('day-2026-12-09')), findsOneWidget);
    });
  }

  for (final look in Look.values) {
    for (final mode in [BrightnessPref.light, BrightnessPref.dark]) {
      testWidgets('the amount dialog and update prompt use the look\'s card colour: $look $mode', (tester) async {
        final h = await Harness.create();
        await h.state.updateSettings(h.state.settings.copyWith(look: look, brightness: mode));
        h.releases.result = fakeRelease();
        await pumpApp(tester, h);
        await tester.pump(const Duration(milliseconds: 300));
        final t = themeIn(tester, find.byType(Dialog));
        Color surface() => tester
            .widget<Material>(find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first)
            .color!;
        expect(surface(), t.card);
        expect(contrast(textColour(tester, 'Later'), t.card), greaterThanOrEqualTo(4.5), reason: 'Later');
        await tester.tap(find.text('Later'));
        await tester.pumpAndSettle();
        await tapShown(tester, find.text('Custom amount'));
        expect(surface(), t.card);
        expect(contrast(textColour(tester, 'Cancel'), t.card), greaterThanOrEqualTo(4.5), reason: 'Cancel');
      });

      testWidgets('custom-time picker still works in every look: $look $mode', (tester) async {
        final h = await Harness.create();
        await h.state.updateSettings(h.state.settings.copyWith(look: look, brightness: mode));
        await pumpApp(tester, h);
        await tapShown(tester, find.text('Custom amount'));
        await tester.enterText(find.byType(TextField), '300');
        await pickTime(tester, '9', '15', 'AM');
        expect(find.text('9:15 AM'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(h.repo.entries.single.localTime, DateTime(2026, 12, 10, 9, 15));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
