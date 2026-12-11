import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sippyphus/domain/appearance.dart';
import 'package:sippyphus/domain/daily.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/units.dart';
import 'package:sippyphus/ui/charts/history_chart.dart';
import 'package:sippyphus/ui/theme/sip_theme.dart';

final today = LocalDate(2026, 12, 10);

Future<void> pumpChart(WidgetTester tester, List<DaySummary> days, {Look look = Look.pool, VolumeUnit unit = VolumeUnit.ml}) =>
    tester.pumpWidget(MaterialApp(
      theme: SipTheme.resolve(look, Brightness.light).toThemeData(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(40),
          child: HistoryChart(key: const ValueKey('chart'), days: days, unit: unit, today: today),
        ),
      ),
    ));

/// The y of [label]'s middle, from the top of the plot.
double labelMiddle(WidgetTester tester, String label) =>
    tester.getCenter(find.text(label)).dy - tester.getTopLeft(find.byKey(const ValueKey('chart'))).dy;

void main() {
  testWidgets('Pool\'s tubes sit on the axis labels\' scale', (tester) async {
    final days = [for (var i = 6; i >= 0; i--) DaySummary(today.addDays(-i), 1000, 2000)];
    await pumpChart(tester, days);
    const top = 2240; // the tallest tube (2 L) plus 12% headroom
    expect(poolTubeTop(days.first, top, HistoryChart.plotHeight), moreOrLessEquals(labelMiddle(tester, '2L'), epsilon: .5));
  });

  testWidgets('a wide fl oz label stays inside the chart', (tester) async {
    final days = [for (var i = 6; i >= 0; i--) DaySummary(today.addDays(-i), 4000, 4000)];
    await pumpChart(tester, days, look: Look.deep, unit: VolumeUnit.flOz);
    expect(find.text('128 oz'), findsOneWidget);
    expect(tester.getTopLeft(find.text('128 oz')).dx,
        greaterThanOrEqualTo(tester.getTopLeft(find.byKey(const ValueKey('chart'))).dx));
  });
}
