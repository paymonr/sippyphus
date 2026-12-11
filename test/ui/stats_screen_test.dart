import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/units.dart';

import 'helpers.dart';

Future<void> openStats(WidgetTester tester) async {
  await tester.tap(find.text('Stats'));
  await tester.pumpAndSettle();
}

Finder card(String key) => find.byKey(ValueKey('stat-$key'));

void main() {
  testWidgets('empty state', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openStats(tester);
    expect(find.text('Log your first drink to see stats.'), findsOneWidget);
  });

  testWidgets('shows computed values', (tester) async {
    final h = await Harness.create();
    // 2500 goal; met on Dec 6..9, today (Dec 10) met too, Dec 5 not met.
    await h.state.addDrink(1000, atLocal: DateTime(2026, 12, 5, 9));
    for (var d = 6; d <= 10; d++) {
      await h.state.addDrink(2500, atLocal: DateTime(2026, 12, d, 9));
    }
    await pumpApp(tester, h);
    await openStats(tester);
    final s = h.state.stats;
    expect(s.daysTracked, 6);
    expect(find.descendant(of: card('total'), matching: find.text('13.5 L')), findsOneWidget);
    expect(find.descendant(of: card('average'), matching: find.text('2.25 L')), findsOneWidget);
    expect(find.descendant(of: card('goal'), matching: find.text('83%')), findsOneWidget);
    expect(find.descendant(of: card('current'), matching: find.text('5 days')), findsOneWidget);
    await tester.scrollUntilVisible(card('best'), 100);
    expect(find.descendant(of: card('best'), matching: find.text('Best: 5 days')), findsOneWidget);
  });

  testWidgets('singular day', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2500);
    await pumpApp(tester, h);
    await openStats(tester);
    expect(find.descendant(of: card('current'), matching: find.text('1 day')), findsOneWidget);
  });

  Future<Harness> sixDays() async {
    final h = await Harness.create();
    await h.state.addDrink(1000, atLocal: DateTime(2026, 12, 5, 9));
    for (var d = 6; d <= 10; d++) {
      await h.state.addDrink(2500, atLocal: DateTime(2026, 12, d, 9));
    }
    return h;
  }

  Future<void> expectIn(WidgetTester tester, String key, String text) async {
    await tester.scrollUntilVisible(card(key), 100);
    expect(find.descendant(of: card(key), matching: find.text(text)), findsOneWidget, reason: '$key: $text');
  }

  testWidgets('tiles show real figures', (tester) async {
    final h = await sixDays();
    await pumpApp(tester, h);
    await openStats(tester);
    await expectIn(tester, 'total', 'About 27 bottles');
    await expectIn(tester, 'average', 'Last 30 days: 2.25 L');
    await expectIn(tester, 'goal', '5 of 6 days');
    await expectIn(tester, 'bestday', '2.5 L');
    await expectIn(tester, 'bestday', 'Sun, Dec 6');
    await expectIn(tester, 'tracked', '6');
    await expectIn(tester, 'tracked', 'Since Dec 5');
    await expectIn(tester, 'drinks', '6');
    await expectIn(tester, 'drinks', 'Most often 2.5 L');
  });

  testWidgets('empty history shows zeros without errors', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openStats(tester);
    expect(tester.takeException(), isNull);
    await expectIn(tester, 'current', '0 days');
    await expectIn(tester, 'total', '0 ml');
    await expectIn(tester, 'goal', '0%');
    await expectIn(tester, 'goal', '0 of 0 days');
    await expectIn(tester, 'tracked', '0');
    await expectIn(tester, 'drinks', '0');
  });

  testWidgets('fl oz', (tester) async {
    final h = await sixDays();
    await h.state.updateSettings(h.state.settings.copyWith(unit: VolumeUnit.flOz));
    await pumpApp(tester, h);
    await openStats(tester);
    await expectIn(tester, 'total', formatVolume(13500, VolumeUnit.flOz));
    await expectIn(tester, 'bestday', formatVolume(2500, VolumeUnit.flOz));
    await expectIn(tester, 'drinks', 'Most often ${formatVolume(2500, VolumeUnit.flOz)}');
    expect(find.textContaining(RegExp(r'\d L\b')), findsNothing);
    expect(find.textContaining(' ml'), findsNothing);
  });

  testWidgets('quote is shown', (tester) async {
    final h = await sixDays();
    await pumpApp(tester, h);
    await openStats(tester);
    await tester.scrollUntilVisible(find.text('Not quite Camus'), 100);
    expect(find.text('“One must imagine Sisyphus hydrated.”'), findsOneWidget);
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
      for (var d = 0; d < 400; d++) {
        await h.state.addDrink(d.isEven ? 3150 : 1250, atLocal: DateTime(2026, 12, 10).subtract(Duration(days: d)).add(const Duration(hours: 12)));
      }
      await pumpApp(tester, h);
      await openStats(tester);
      expect(tester.takeException(), isNull);
      await tester.fling(find.byType(Scrollable).first, const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
