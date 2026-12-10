import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    expect(find.descendant(of: card('best'), matching: find.text('5 days')), findsOneWidget);
  });

  testWidgets('singular day', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2500);
    await pumpApp(tester, h);
    await openStats(tester);
    expect(find.descendant(of: card('current'), matching: find.text('1 day')), findsOneWidget);
  });
}
