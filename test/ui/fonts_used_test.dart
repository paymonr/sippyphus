import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';

import 'helpers.dart';

/// Family → bundled weights, read from pubspec.yaml (all upright).
Map<String, Set<int>> bundledFonts() {
  final fonts = <String, Set<int>>{};
  String? family;
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    final f = RegExp(r'^\s*- family: (\w+)').firstMatch(line);
    if (f != null) family = f.group(1);
    final w = RegExp(r'^\s*weight: (\d+)').firstMatch(line);
    if (w != null && family != null) fonts.putIfAbsent(family, () => {}).add(int.parse(w.group(1)!));
    if (RegExp(r'^\s*style: italic').hasMatch(line)) fail('italic fonts: extend this reader');
  }
  return fonts;
}

/// Every (family, weight, style) the text on screen asks for.
Set<String> fontsOnScreen(WidgetTester tester) {
  final used = <String>{};
  for (final e in find.byType(RichText, skipOffstage: false).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    p.text.visitChildren((span) {
      final s = span.style;
      if (s == null || (span is TextSpan && (span.text ?? '').trim().isEmpty)) return true;
      final family = s.fontFamily ?? 'Inter';
      if (family == 'MaterialIcons') return true;
      used.add('$family ${(s.fontWeight ?? FontWeight.w400).value} ${s.fontStyle ?? FontStyle.normal}');
      return true;
    });
  }
  return used;
}

void main() {
  final bundled = bundledFonts();

  for (final look in Look.values) {
    for (final mode in [BrightnessPref.light, BrightnessPref.dark]) {
      testWidgets('every font on every screen is bundled, not synthesised: $look $mode', (tester) async {
        final h = await Harness.create();
        await h.state.updateSettings(h.state.settings.copyWith(look: look, brightness: mode));
        await h.state.addDrink(2600, atLocal: DateTime(2026, 12, 9, 9));
        await h.state.addDrink(500, atLocal: DateTime(2026, 12, 10, 9));
        await pumpApp(tester, h);
        final used = <String>{...fontsOnScreen(tester)};
        for (final tab in ['History', 'Stats', 'Settings']) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
          used.addAll(fontsOnScreen(tester));
        }
        for (final row in ['Drink and reminder sounds', 'Water, people and lights']) {
          final se = find.text(row);
          await tester.ensureVisible(se);
          await tester.pumpAndSettle();
          await tester.tap(se);
          await tester.pumpAndSettle();
          used.addAll(fontsOnScreen(tester));
          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();
        }

        final wrong = [
          for (final u in used)
            if (!(bundled[u.split(' ')[0]]?.contains(int.parse(u.split(' ')[1])) ?? false) ||
                !u.endsWith('FontStyle.normal'))
              u,
        ];
        expect(wrong, isEmpty, reason: 'bundled: $bundled');
      });
    }
  }
}
