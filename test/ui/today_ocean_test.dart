import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/scene/today_scene.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';
import 'package:sippyphus/ui/today_screen.dart';
import 'package:sippyphus/ui/widgets/themed.dart';

import 'helpers.dart';

Future<Harness> ocean({int drunk = 0, BrightnessPref mode = BrightnessPref.light}) async {
  final h = await Harness.create();
  await h.state.updateSettings(h.state.settings.copyWith(look: Look.ocean, brightness: mode));
  if (drunk > 0) await h.state.addDrink(drunk);
  return h;
}

const buoy = ValueKey('ocean-buoy');
const intake = ValueKey('ocean-intake');

void main() {
  testWidgets('the seaside fills the screen behind the cards', (tester) async {
    await pumpApp(tester, await ocean());
    final scene = tester.getRect(find.byType(TodayScene));
    expect(scene, tester.getRect(find.byType(TodayScreen)));
    // The cards are drawn on top of it.
    expect(tester.getRect(find.byKey(intake)).top, greaterThan(scene.top));
  });

  testWidgets('the red buoy shows the percentage just under the Daily intake card', (tester) async {
    await pumpApp(tester, await ocean(drunk: 1000));
    expect(find.descendant(of: find.byKey(buoy), matching: find.text('40%')), findsOneWidget);
    final gap = tester.getRect(find.byKey(buoy)).top - tester.getRect(find.byKey(intake)).bottom;
    expect(gap, inInclusiveRange(0, 12));
    final box = tester.widget<Container>(find.byKey(buoy)).decoration! as BoxDecoration;
    expect(box.color, const Color(0xFFB4462F));
    expect((box.border! as Border).top, const BorderSide(color: Color(0xFFFFFFFF), width: 2));
    final text = tester.widget<Text>(find.text('40%'));
    expect(text.style!.color, const Color(0xFFFFFFFF));
    expect(text.style!.fontFamily, 'ZillaSlab');
    expect(text.style!.fontSize, 14);
  });

  testWidgets('the buoy stays put when the sea rises: it does not ride the water', (tester) async {
    final h = await ocean(drunk: 500);
    await pumpApp(tester, h);
    final before = tester.getRect(find.byKey(buoy));
    await h.state.addDrink(1500);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(buoy), matching: find.text('80%')), findsOneWidget);
    expect(tester.getRect(find.byKey(buoy)), before);
  });

  testWidgets('below the goal: what is left to high tide, a teal bar and a "% full" pill', (tester) async {
    await pumpApp(tester, await ocean(drunk: 1000));
    expect(find.text('1.5 L to high tide'), findsOneWidget);
    expect(find.text('40% full'), findsOneWidget);
    final bar = tester.widget<ColoredBox>(find.byKey(const ValueKey('ocean-bar')));
    expect(bar.color, const Color(0xFF0E8A9A));
  });

  testWidgets('at the goal: high tide, a coral bar and a "High tide" pill', (tester) async {
    await pumpApp(tester, await ocean(drunk: 2600));
    expect(find.text('High tide reached. The sea resets at midnight.'), findsOneWidget);
    expect(find.text('High tide'), findsOneWidget);
    expect(find.textContaining('boulder'), findsNothing);
    final bar = tester.widget<ColoredBox>(find.byKey(const ValueKey('ocean-bar')));
    expect(bar.color, const Color(0xFFB4462F));
  });

  testWidgets('nothing logged yet: low tide awaits', (tester) async {
    await pumpApp(tester, await ocean());
    await tester.scrollUntilVisible(find.text('Nothing yet today. Low tide awaits.'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Nothing yet today. Low tide awaits.'), findsOneWidget);
  });

  testWidgets('the other looks keep their own words', (tester) async {
    final h = await Harness.create();
    await pumpApp(tester, h);
    expect(find.text('Nothing yet today. The boulder waits.'), findsOneWidget);
    expect(find.byKey(buoy), findsNothing);
  });

  testWidgets('Today\'s Ocean cards are sea glass', (tester) async {
    await pumpApp(tester, await ocean());
    final box = tester.widget<Container>(find.byKey(intake)).decoration;
    expect(box, SipCard.decoration(SipTheme.resolve(Look.ocean, Brightness.light)));
    expect(box, isA<SeaGlassDecoration>());
  });

  for (final b in Brightness.values) {
    test('Ocean cards are soft sea-glass panels with no hard shadow: $b', () {
      final t = SipTheme.resolve(Look.ocean, b);
      final d = SipCard.decoration(t) as SeaGlassDecoration;
      expect(d.radius, 18);
      expect(d.fill.a, lessThan(1), reason: 'translucent');
      expect(d.fill.withValues(alpha: 1), t.card);
      expect(d.edge.r, 1, reason: 'a white edge');
      final shadow = d.shadow;
      expect(shadow.blurRadius, 30);
      expect(shadow.spreadRadius, -16);
      expect(shadow.offset, const Offset(0, 14));
    });
  }

  test('light Ocean cards match the mockup', () {
    final d = SipCard.decoration(SipTheme.resolve(Look.ocean, Brightness.light)) as SeaGlassDecoration;
    expect(d.fill, const Color.fromRGBO(255, 251, 244, .86));
    expect(d.edge, const Color.fromRGBO(255, 255, 255, .7));
    expect(d.shadow.color, const Color.fromRGBO(18, 50, 74, .5));
  });

  testWidgets('the soft shadow falls only outside the glass, so it never shows through it', (tester) async {
    final d = SipCard.decoration(SipTheme.resolve(Look.ocean, Brightness.light)) as SeaGlassDecoration;
    await tester.pumpWidget(Center(child: Container(key: const ValueKey('glass'), width: 200, height: 100, decoration: d)));
    final panel = RRect.fromRectAndRadius(Offset.zero & const Size(200, 100), const Radius.circular(18));
    expect(
        tester.renderObject(find.byKey(const ValueKey('glass'))),
        paints
          ..clipPath(pathMatcher: isPathThat(includes: [panel.outerRect.bottomCenter + const Offset(0, 20)], excludes: [panel.center]))
          ..rrect(color: d.shadow.color)
          ..rrect(rrect: panel, color: d.fill));
  });

  testWidgets('the buoy is a small pill, as wide as its number', (tester) async {
    await pumpApp(tester, await ocean(drunk: 1000));
    expect(tester.getSize(find.byKey(buoy)).width, lessThan(90));
  });

  testWidgets('quick-add buttons are pale sea green with a fine border', (tester) async {
    await pumpApp(tester, await ocean());
    final m = tester.widget<Material>(
        find.ancestor(of: find.byKey(const ValueKey('quick-250')), matching: find.byType(Material)).first);
    expect(m.color, const Color(0xFFEEF5F2));
    expect((m.shape! as RoundedRectangleBorder).side.color, const Color.fromRGBO(18, 50, 74, .14));
  });

  testWidgets('the nav marks the current tab with a coral bar on top, on a warm white bar', (tester) async {
    await pumpApp(tester, await ocean());
    final t = SipTheme.resolve(Look.ocean, Brightness.light);
    final bar = tester.widget<Container>(find.byKey(const ValueKey('nav-indicator')));
    expect((bar.decoration! as BoxDecoration).color, t.navActive);
    final nav = tester.widget<Container>(find.byKey(const ValueKey('nav-bar')));
    expect((nav.decoration! as BoxDecoration).color, const Color(0xFFFFF9EF));
    expect((nav.decoration! as BoxDecoration).boxShadow, isNotEmpty);
  });

  testWidgets('Beaker keeps its chip for the current tab', (tester) async {
    await pumpApp(tester, await Harness.create());
    expect(find.byKey(const ValueKey('nav-indicator')), findsNothing);
  });
}
