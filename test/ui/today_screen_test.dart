import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/scene/party.dart';
import 'package:sippyphus/ui/scene/party_layer.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';

import 'helpers.dart';

void expectTotal(WidgetTester tester, String total) =>
    expect(tester.widget<Text>(find.byKey(const ValueKey('today-total'))).data, total);

/// Scrolls Today until [f] is on screen, then taps it.
Future<void> tapShown(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
}

int bursts(WidgetTester tester) => tester.widget<TodayScene>(find.byType(TodayScene)).burstCount;

void main() {
  testWidgets('shows progress and quick-add adds with undo', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expectTotal(tester, '0 ml');

    await tapShown(tester, find.byKey(const ValueKey('quick-250')));
    await tester.pumpAndSettle();
    expectTotal(tester, '250 ml');
    expect(find.text('Added 250 ml'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expectTotal(tester, '0 ml');
    expect(h.repo.entries, isEmpty);
  });

  testWidgets('shows a button per quick-add amount', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(quickAddMl: [100, 200, 330, 750]));
    await pumpApp(tester, h);
    for (final ml in [100, 200, 330, 750]) {
      expect(find.byKey(ValueKey('quick-$ml')), findsOneWidget);
    }
  });

  testWidgets('custom amount rejects bad input and accepts good input', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tapShown(tester, find.text('Custom amount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount between 1 ml and 5 L'), findsOneWidget);
    expect(h.repo.entries, isEmpty);

    await tester.enterText(find.byType(TextField), '330');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expectTotal(tester, '330 ml');
  });

  testWidgets('delete icon removes an entry', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(500);
    await pumpApp(tester, h);
    expectTotal(tester, '500 ml');
    await tapShown(tester, find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expectTotal(tester, '0 ml');
  });

  testWidgets('tapping an entry edits its amount', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(500);
    await pumpApp(tester, h);
    await tapShown(tester, find.byKey(const ValueKey('entry-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '600');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expectTotal(tester, '600 ml');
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
    await tapShown(tester, find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted 500 ml'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expectTotal(tester, '500 ml');
    expect(h.state.todayEntries.single.localTime, DateTime(2026, 12, 10, 9, 15));
  });

  testWidgets('editing a drink can move it to another day', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(300, atLocal: DateTime(2026, 12, 10, 0, 10));
    await pumpApp(tester, h);
    await tapShown(tester, find.byKey(const ValueKey('entry-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expectTotal(tester, '0 ml');
    final moved = h.state.entriesOn(h.state.today.addDays(-1)).single;
    expect(moved.localTime, DateTime(2026, 12, 9, 0, 10));
  });

  testWidgets('a quick add bumps the effect once and undo does not', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(bursts(tester), 0);
    await tapShown(tester, find.byKey(const ValueKey('quick-250')));
    await tester.pumpAndSettle();
    expect(bursts(tester), 1);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(bursts(tester), 1);
  });

  group('the pool party', () {
    Iterable<PartyPainter> party(WidgetTester tester) =>
        tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((c) => c.painter).whereType<PartyPainter>();

    Future<void> quickAdd(WidgetTester tester) async {
      final button = find.byKey(const ValueKey('quick-250'));
      await tester.ensureVisible(button);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(button);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('a quick add that reaches the goal starts the party with its burst', (tester) async {
      final h = await Harness.create();
      await h.state.addDrink(2400);
      await pumpApp(tester, h, motion: true);
      expect(party(tester), isEmpty);
      await quickAdd(tester);
      expect(party(tester).single.party.burstStart, isNotNull);
      expect(party(tester).single.frame.phase, PartyPhase.burst);
      expect(h.sounds.chimes, 1);
    });

    testWidgets('opening Today with the goal met: the party without a burst', (tester) async {
      final h = await Harness.create();
      await h.state.addDrink(2600);
      await pumpApp(tester, h, motion: true);
      expect(party(tester).single.party.burstStart, isNull);
    });

    testWidgets('undo below the goal ends the party', (tester) async {
      final h = await Harness.create();
      await h.state.addDrink(2400);
      await pumpApp(tester, h, motion: true);
      await quickAdd(tester);
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(party(tester), isEmpty);
    });
  });

  testWidgets('custom amount also bumps the effect', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tapShown(tester, find.text('Custom amount'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '330');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bursts(tester), 1);
  });

  testWidgets('the scene draws the people from the seed picked at startup', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(tester.widget<TodayScene>(find.byType(TodayScene)).seed, h.state.peopleSeed);
  });

  testWidgets('shows the total against the goal and what is left to go', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(1000);
    await pumpApp(tester, h);
    expectTotal(tester, '1 L');
    expect(find.text('of 2.5 L · 40%'), findsOneWidget);
    expect(find.text('1.5 L to go'), findsOneWidget);
  });

  testWidgets('goal met shows the boulder line', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(2600);
    await pumpApp(tester, h);
    expect(find.text('Goal met. The boulder rolls back at midnight.'), findsOneWidget);
  });

  testWidgets('streak chip shows the current streak', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(find.textContaining('day streak'), findsNothing);
    for (var d = 3; d >= 1; d--) {
      await h.state.addDrink(2500, atLocal: DateTime(2026, 12, 10 - d, 12));
    }
    await tester.pumpAndSettle();
    expect(find.text('${h.state.stats.currentStreak}-day streak'), findsOneWidget);
    expect(h.state.stats.currentStreak, greaterThan(0));
  });

  testWidgets('fl oz user sees fl oz on Today', (tester) async {
    final h = await Harness.create();
    await h.state.updateSettings(h.state.settings.copyWith(unit: VolumeUnit.flOz));
    await h.state.addDrink(500);
    await pumpApp(tester, h);
    expectTotal(tester, '16.9 fl oz');
    expect(find.textContaining(' ml'), findsNothing);
  });

  testWidgets('lists every drink logged today', (tester) async {
    final h = await Harness.create();
    for (var i = 0; i < 9; i++) {
      await h.state.addDrink(100 + i, atLocal: DateTime(2026, 12, 10, 1 + i));
    }
    await pumpApp(tester, h);
    for (var i = 1; i <= 9; i++) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('entry-$i')), 200, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(ValueKey('entry-$i')), findsOneWidget);
    }
  });

  for (final look in Look.values) {
    for (final b in [BrightnessPref.light, BrightnessPref.dark]) {
      testWidgets('no overflow at text scale 1.5 on 360x690: $look $b', (tester) async {
        tester.view.physicalSize = const Size(360, 690);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final h = await Harness.create();
        await h.state.updateSettings(h.state.settings
            .copyWith(look: look, brightness: b, unit: VolumeUnit.flOz, quickAddMl: [250, 330, 500, 750]));
        for (var i = 0; i < 4; i++) {
          await h.state.addDrink(750, atLocal: DateTime(2026, 12, 10, 8 + i));
        }
        for (var d = 1; d <= 12; d++) {
          await h.state.addDrink(3000, atLocal: DateTime(2026, 12, 10 - d, 12));
        }
        await pumpApp(tester, h);
        expect(tester.takeException(), isNull);
        await tester.fling(find.byType(Scrollable).first, const Offset(0, -2000), 3000);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('custom amount time', () {
    Future<void> openCustom(WidgetTester tester, String amount) async {
      await tapShown(tester, find.text('Custom amount'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), amount);
    }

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

    testWidgets('starts at the current time, with no date to change', (tester) async {
      final h = await Harness.create();
      await pumpApp(tester, h);
      await openCustom(tester, '300');
      expect(find.byKey(const ValueKey('pick-time')), findsOneWidget);
      expect(find.text('1:00 PM'), findsOneWidget);
      expect(find.byKey(const ValueKey('pick-date')), findsNothing);
    });

    testWidgets('a drink can be logged at an earlier time today', (tester) async {
      final h = await Harness.create();
      await pumpApp(tester, h);
      await openCustom(tester, '300');
      await pickTime(tester, '9', '15', 'AM');
      expect(find.text('9:15 AM'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final e = h.repo.entries.single;
      expect(e.amountMl, 300);
      expect(e.localTime, DateTime(2026, 12, 10, 9, 15));
      expectTotal(tester, '300 ml');
    });

    testWidgets('left at the current time, the drink is logged now', (tester) async {
      final h = await Harness.create();
      await pumpApp(tester, h);
      await openCustom(tester, '300');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(h.repo.entries.single.localTime, DateTime(2026, 12, 10, 13));
    });

    testWidgets('a time later than now is refused', (tester) async {
      final h = await Harness.create();
      await pumpApp(tester, h);
      await openCustom(tester, '300');
      await pickTime(tester, '3', '00', 'PM');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text("Pick a time that has already passed"), findsOneWidget);
      expect(h.repo.entries, isEmpty);
    });
  });

  testWidgets('a drink that fails to save plays no effect and says so', (tester) async {
    final h = await Harness.create();
    h.repo.failAdd = true;
    await pumpApp(tester, h);
    await tapShown(tester, find.byKey(const ValueKey('quick-250')));
    await tester.pumpAndSettle();
    expect(bursts(tester), 0);
    expect(find.text("Couldn't save that drink. Try again."), findsOneWidget);
    expectTotal(tester, '0 ml');
  });

  testWidgets('the Added banner goes away by itself after 3 seconds', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    await tapShown(tester, find.byKey(const ValueKey('quick-250')));
    await tester.pumpAndSettle();
    expect(find.text('Added 250 ml'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('Added 250 ml'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Added 250 ml'), findsNothing);
  });

  testWidgets('the Deleted banner goes away by itself after 4 seconds', (tester) async {
    final h = await Harness.create();
    await h.state.addDrink(250);
    await pumpApp(tester, h);
    await tapShown(tester, find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Deleted 250 ml'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4100));
    await tester.pumpAndSettle();
    expect(find.text('Deleted 250 ml'), findsNothing);
  });
}
