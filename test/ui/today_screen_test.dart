import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('shows progress and quick-add adds with undo', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(find.text('0 ml / 2.5 L'), findsOneWidget);

    await tester.tap(find.text('+250 ml'));
    await tester.pumpAndSettle();
    expect(find.text('250 ml / 2.5 L'), findsOneWidget);
    expect(find.text('Added 250 ml'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('0 ml / 2.5 L'), findsOneWidget);
    expect(h.repo.entries, isEmpty);
  });

  testWidgets('shows a button per quick-add amount', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(quickAddMl: [100, 200, 330, 750]));
    await pumpApp(tester, h);
    for (final t in ['+100 ml', '+200 ml', '+330 ml', '+750 ml']) {
      expect(find.text(t), findsOneWidget);
    }
  });

  testWidgets('custom amount rejects bad input and accepts good input', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount between 1 ml and 5 L'), findsOneWidget);
    expect(h.repo.entries, isEmpty);

    await tester.enterText(find.byType(TextField), '330');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('330 ml / 2.5 L'), findsOneWidget);
  });

  testWidgets('delete icon removes an entry', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(500);
    await pumpApp(tester, h);
    expect(find.text('500 ml / 2.5 L'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('0 ml / 2.5 L'), findsOneWidget);
  });

  testWidgets('tapping an entry edits its amount', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(500);
    await pumpApp(tester, h);
    await tester.tap(find.byKey(const ValueKey('entry-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '600');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('600 ml / 2.5 L'), findsOneWidget);
  });

  testWidgets('has bottom navigation', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    for (final t in ['Today', 'History', 'Stats', 'Settings']) {
      expect(find.text(t), findsWidgets);
    }
  });

  testWidgets('deleting can be undone', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(500, atLocal: DateTime(2026, 12, 10, 9, 15));
    await pumpApp(tester, h);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted 500 ml'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('500 ml / 2.5 L'), findsOneWidget);
    expect(h.state.todayEntries.single.localTime, DateTime(2026, 12, 10, 9, 15));
  });

  testWidgets('editing a drink can move it to another day', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(300, atLocal: DateTime(2026, 12, 10, 0, 10));
    await pumpApp(tester, h);
    await tester.tap(find.byKey(const ValueKey('entry-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('0 ml / 2.5 L'), findsOneWidget);
    final moved = h.state.entriesOn(h.state.today.addDays(-1)).single;
    expect(moved.localTime, DateTime(2026, 12, 9, 0, 10));
  });
}
