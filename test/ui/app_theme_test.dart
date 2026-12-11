import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';
import 'package:sippyphus/ui/widgets/sip_nav_bar.dart';

import 'helpers.dart';

SipTheme shown(WidgetTester tester) => SipTheme.of(tester.element(find.byType(SipNavBar)));

void main() {
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.clearPlatformBrightnessTestValue());

  testWidgets('default settings follow the phone: platform dark gives deep dark', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(shown(tester).look, Look.deep);
    expect(shown(tester).brightness, Brightness.dark);
  });

  testWidgets('changing platform brightness while open switches mode', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(shown(tester).brightness, Brightness.light);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(shown(tester).brightness, Brightness.dark);
  });

  testWidgets('choosing Pool and Light shows Pool\'s light theme', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    final h = await Harness.create();
    await pumpApp(tester, h);
    await h.state.updateSettings(h.state.settings.copyWith(look: Look.pool, brightness: BrightnessPref.light));
    await tester.pumpAndSettle();
    expect(shown(tester).look, Look.pool);
    expect(shown(tester).brightness, Brightness.light);
  });

  testWidgets('Dark overrides a light phone', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(look: Look.hill, brightness: BrightnessPref.dark));
    await pumpApp(tester, h);
    expect(shown(tester).look, Look.hill);
    expect(shown(tester).brightness, Brightness.dark);
  });

  testWidgets('the nav bar switches tabs and marks the current one', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    final bar = find.byType(SipNavBar);
    for (final label in ['History', 'Stats', 'Settings', 'Today']) {
      await tester.tap(find.descendant(of: bar, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(tester.widget<SipNavBar>(bar).selected,
          ['Today', 'History', 'Stats', 'Settings'].indexOf(label));
      expect(tester.getSemantics(find.descendant(of: bar, matching: find.text(label))),
          isSemantics(isSelected: true));
    }
  });

  for (final mode in Brightness.values) {
    testWidgets('system bars match the mode on every screen: $mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = mode;
      final h = await Harness.create();
      await pumpApp(tester, h);
      final icons = mode == Brightness.dark ? Brightness.light : Brightness.dark;
      void expectBars(String where) {
        final style = SystemChrome.latestStyle!;
        final t = shownAnywhere(tester);
        expect(style.statusBarIconBrightness, icons, reason: where);
        expect(style.systemNavigationBarIconBrightness, icons, reason: where);
        expect(style.systemNavigationBarColor, t.navBg, reason: where);
      }

      expectBars('Today');
      await tester.tap(find.text('Settings').last);
      await tester.pumpAndSettle();
      for (final row in ['Drink and reminder sounds', 'Water, people and lights']) {
        final f = find.text(row);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
        expectBars(row);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('a settings change that keeps the look leaves the theme alone', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    final before = Theme.of(tester.element(find.byType(SipNavBar)));
    await h.state.updateSettings(h.state.settings.copyWith(swimmers: 4));
    await tester.pump();
    expect(identical(Theme.of(tester.element(find.byType(SipNavBar))), before), isTrue);
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}

SipTheme shownAnywhere(WidgetTester tester) => SipTheme.of(tester.element(find.byType(Scaffold).last));
