import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Color firstStop(SipTheme t) => t.background.colors.first;

void main() {
  final all = [for (final l in Look.values) for (final b in Brightness.values) SipTheme.resolve(l, b)];

  test('all eight look and mode pairs resolve', () {
    expect(all.length, 8);
    for (final t in all) {
      expect(t.waterStops.length, greaterThanOrEqualTo(2));
    }
    expect(all.map((t) => '${t.look}/${t.brightness}').toSet().length, 8);
  });

  test('dark themes have a dark background and light text', () {
    for (final t in all.where((t) => t.brightness == Brightness.dark)) {
      expect(firstStop(t).computeLuminance(), lessThan(0.2), reason: '${t.look}');
      expect(t.text.computeLuminance(), greaterThan(0.7), reason: '${t.look}');
    }
  });

  test('light themes have a light background and dark text', () {
    for (final t in all.where((t) => t.brightness == Brightness.light)) {
      expect(firstStop(t).computeLuminance(), greaterThan(0.6), reason: '${t.look}');
      expect(t.text.computeLuminance(), lessThan(0.1), reason: '${t.look}');
    }
  });

  test('each look uses its display font', () {
    expect(SipTheme.resolve(Look.deep, Brightness.dark).displayFont, 'SpaceGrotesk');
    expect(SipTheme.resolve(Look.hill, Brightness.light).displayFont, 'Fraunces');
    expect(SipTheme.resolve(Look.clear, Brightness.light).displayFont, 'PlusJakartaSans');
    expect(SipTheme.resolve(Look.pool, Brightness.dark).displayFont, 'BricolageGrotesque');
    for (final t in all) {
      expect(t.bodyFont, 'Inter');
    }
  });

  test('text has 4.5:1 contrast on the primary button, cards and chips', () {
    for (final t in all) {
      final who = '${t.look}/${t.brightness}';
      expect(contrast(t.primary, t.onPrimary), greaterThanOrEqualTo(4.5), reason: 'primary $who');
      expect(contrast(t.card, t.text), greaterThanOrEqualTo(4.5), reason: 'card $who');
      expect(contrast(t.card, t.muted), greaterThanOrEqualTo(4.5), reason: 'muted $who');
      expect(contrast(t.streakBg, t.streakFg), greaterThanOrEqualTo(4.5), reason: 'streak $who');
    }
  });

  test('toThemeData carries the extension and the brightness', () {
    for (final t in all) {
      final data = t.toThemeData();
      expect(data.extension<SipTheme>(), same(t));
      expect(data.brightness, t.brightness);
      expect(data.colorScheme.primary, t.primary);
      expect(data.textTheme.bodyMedium?.fontFamily, 'Inter');
      expect(data.textTheme.headlineMedium?.fontFamily, t.displayFont);
    }
  });

  testWidgets('SipTheme.of finds the theme in the tree', (tester) async {
    final t = SipTheme.resolve(Look.pool, Brightness.light);
    late SipTheme found;
    await tester.pumpWidget(MaterialApp(
        theme: t.toThemeData(),
        home: Builder(builder: (c) {
          found = SipTheme.of(c);
          return const SizedBox();
        })));
    expect(found.look, Look.pool);
  });

  test('selected controls and text buttons stand out on the card', () {
    for (final t in all) {
      final d = t.toThemeData();
      final radio = d.radioTheme.fillColor!.resolve({WidgetState.selected})!;
      expect(contrast(radio, t.card), greaterThanOrEqualTo(3), reason: '${t.look} ${t.brightness} radio');
      final button = d.textButtonTheme.style!.foregroundColor!.resolve({})!;
      expect(contrast(button, t.card), greaterThanOrEqualTo(4.5), reason: '${t.look} ${t.brightness} text button');
    }
  });

  test('the banner after a drink reads clearly: its words and its Undo at 4.5:1', () {
    for (final t in all) {
      final snack = t.toThemeData().snackBarTheme;
      final who = '${t.look} ${t.brightness}';
      expect(contrast(snack.contentTextStyle!.color!, snack.backgroundColor!), greaterThanOrEqualTo(4.5), reason: '$who words');
      expect(contrast(snack.actionTextColor!, snack.backgroundColor!), greaterThanOrEqualTo(4.5), reason: '$who Undo');
    }
  });
}
