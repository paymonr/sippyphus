import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> openHistory(WidgetTester tester) async {
  await tester.tap(find.text('History'));
  await tester.pumpAndSettle();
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
    await tester.tap(find.byKey(const ValueKey('day-2026-12-08')));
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
}
