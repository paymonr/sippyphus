import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/units.dart';

import 'helpers.dart';

Future<void> openHistory(WidgetTester tester) async {
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
}

/// The page's scroll view (not a dialog's or a picker's).
Finder get page => find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first;

/// Scrolls History until [f] is on screen, then taps it. Day rows are built
/// only as they scroll into view.
Future<void> tapShown(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 300, scrollable: page);
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

void main() {
  testWidgets('lists every day from first entry to today, newest first', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2500, atLocal: DateTime(2026, 12, 8, 9));
    await h.state.addDrink(500, atLocal: DateTime(2026, 12, 10, 9));
    await pumpApp(tester, h);
    await openHistory(tester);

    final d10 = find.byKey(const ValueKey('day-2026-12-10'));
    final d9 = find.byKey(const ValueKey('day-2026-12-09'));
    final d8 = find.byKey(const ValueKey('day-2026-12-08'));
    await tester.scrollUntilVisible(d8, 300, scrollable: page);
    expect(d10, findsOneWidget);
    expect(d9, findsOneWidget);
    expect(d8, findsOneWidget);
    expect(tester.getTopLeft(d10).dy, lessThan(tester.getTopLeft(d8).dy));
    expect(find.descendant(of: d9, matching: find.text('0 ml / 2.5 L')), findsOneWidget);
    expect(find.descendant(of: d8, matching: find.byIcon(Icons.check_circle)), findsOneWidget);
    expect(find.descendant(of: d10, matching: find.byIcon(Icons.check_circle)), findsNothing);
  });

  testWidgets('adding a drink to a past day updates that day only', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(100, atLocal: DateTime(2026, 12, 8, 9));
    await pumpApp(tester, h);
    await openHistory(tester);
    await tapShown(tester, find.byKey(const ValueKey('day-2026-12-08')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add drink'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('600 ml / 2.5 L'), findsOneWidget);
    expect(h.state.todayTotalMl, 0);
    expect(h.state.entriesOn(h.state.today.addDays(-2)).map((e) => e.amountMl), [100, 500]);
  });

  testWidgets('shows a chart and a 7/30 day toggle', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await openHistory(tester);
    expect(find.text('7 days'), findsOneWidget);
    expect(find.text('30 days'), findsOneWidget);
    expect(find.byKey(const ValueKey('history-chart')), findsOneWidget);
    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
  });

  testWidgets('header shows average and goal met for the shown days', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2500, atLocal: DateTime(2026, 12, 8, 9));
    await h.state.addDrink(500, atLocal: DateTime(2026, 12, 10, 9));
    await pumpApp(tester, h);
    await openHistory(tester);
    expect(find.text('Daily average'), findsOneWidget);
    // Dec 8 and 9: nothing before the first drink, and today isn't met yet.
    expect(find.text('1.25 L'), findsOneWidget);
    expect(find.text('Goal met 1 of 2 days'), findsOneWidget);
  });

  testWidgets('switching to 30 days updates the figures', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2500, atLocal: DateTime(2026, 12, 8, 9));
    await h.state.addDrink(500, atLocal: DateTime(2026, 12, 10, 9));
    await pumpApp(tester, h);
    await openHistory(tester);
    await tester.tap(find.text('30 days'));
    await tester.pumpAndSettle();
    expect(find.text('1.25 L'), findsOneWidget);
    expect(find.text('Goal met 1 of 2 days'), findsOneWidget);
  });

  for (final look in Look.values) {
    testWidgets('each look draws its own chart: $look', (tester) async {
      final h = await Harness.create();
      await h.state.updateSettings(h.state.settings.copyWith(look: look));
      await h.state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 9));
      await h.state.addDrink(800, atLocal: DateTime(2026, 12, 8, 9));
      await pumpApp(tester, h);
      await openHistory(tester);
      expect(find.byKey(ValueKey('chart-${look.name}')), findsOneWidget);
      for (final other in Look.values.where((l) => l != look)) {
        expect(find.byKey(ValueKey('chart-${other.name}')), findsNothing);
      }
      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('litre axis', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 9));
    await pumpApp(tester, h);
    await openHistory(tester);
    expect(find.text('1L'), findsOneWidget);
    expect(find.text('2L'), findsOneWidget);
  });

  testWidgets('fl oz axis', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(unit: VolumeUnit.flOz));
    await h.state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 9));
    await pumpApp(tester, h);
    await openHistory(tester);
    expect(find.text('32 oz'), findsOneWidget);
    expect(find.text('64 oz'), findsOneWidget);
    expect(find.textContaining('L'), findsNothing);
    expect(find.textContaining(' ml'), findsNothing);
  });

  testWidgets('a day opens its themed detail', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(look: Look.pool));
    await h.state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 9, 30));
    await pumpApp(tester, h);
    await openHistory(tester);
    await tapShown(tester, find.byKey(const ValueKey('day-2026-12-09')));
    await tester.pumpAndSettle();
    expect(find.text('2.6 L / 2.5 L'), findsOneWidget);
    expect(find.text('Goal met'), findsOneWidget);
    expect(find.byKey(const ValueKey('entry-1')), findsOneWidget);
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
      for (var d = 0; d < 40; d++) {
        await h.state.addDrink(d.isEven ? 3100 : 1200, atLocal: DateTime(2026, 12, 10 - d, 12));
      }
      await pumpApp(tester, h);
      await openHistory(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.fling(find.byType(Scrollable).first, const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.fling(page, const Offset(0, 3000), 3000);
      await tester.pumpAndSettle();
      await tapShown(tester, find.byKey(const ValueKey('day-2026-12-01')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('two years of days build only the rows on screen', (tester) async {
    final h = await Harness.create();
    for (var d = 0; d < 730; d++) {
      await h.state.addDrink(2000, atLocal: DateTime(2026, 12, 10, 12).subtract(Duration(days: d)));
    }
    await pumpApp(tester, h);
    await openHistory(tester);
    final rows = find.byWidgetPredicate(
        (w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('day-'),
        skipOffstage: false);
    expect(rows.evaluate().length, lessThan(40));
    final last = find.byKey(const ValueKey('day-2024-12-11'));
    await tester.scrollUntilVisible(last, 3000, scrollable: page, maxScrolls: 100);
    await tapShown(tester, last);
    await tester.pumpAndSettle();
    expect(find.text('2 L / 2.5 L'), findsOneWidget);
  });
}
