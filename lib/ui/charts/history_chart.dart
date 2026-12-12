import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/daily.dart';
import '../../domain/local_date.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';

/// Gridlines for the History chart: every litre, or every 32 fl oz, doubling
/// until there are at most four below [topMl].
List<int> chartTicks(int topMl, VolumeUnit unit) {
  var step = switch (unit) { VolumeUnit.ml => 1000.0, VolumeUnit.flOz => 32 * mlPerFlOz };
  while (topMl / step > 4) {
    step *= 2;
  }
  return [for (var i = 1; i * step <= topMl; i++) (i * step).round()];
}

/// Where [ml] sits in a plot [height] px tall whose top is [top] ml: the one
/// scale the axis labels and every look's painter share.
double chartY(num ml, int top, double height) => height - math.min(ml / top, 1) * height;

/// The top of a Pool tube: as tall as that day's goal, or its total if higher.
double poolTubeTop(DaySummary d, int top, double height) => chartY(math.max(d.goalMl, d.totalMl), top, height);

/// The top of an Ocean tide column: that day's total.
double oceanTideTop(DaySummary d, int top, double height) => chartY(d.totalMl, top, height);

String tickLabel(int ml, VolumeUnit unit) => switch (unit) {
      VolumeUnit.ml => '${(ml / 1000).toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '')}L',
      VolumeUnit.flOz => '${(ml / mlPerFlOz).round()} oz',
    };

/// Each day against its goal, drawn in the look's own style: Deep bars, Hill
/// peaks with flags, Clear's striped short days, Pool's tubes with badges,
/// Ocean's tide columns with a buoy on the days that reached high tide.
class HistoryChart extends StatelessWidget {
  const HistoryChart({super.key, required this.days, required this.unit, required this.today});
  final List<DaySummary> days;
  final VolumeUnit unit;
  final LocalDate today;

  static const plotHeight = 140.0, axisWidth = 34.0;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final loc = MaterialLocalizations.of(context);
    final peak = days.fold<int>(0, (m, d) => math.max(m, math.max(d.totalMl, d.goalMl)));
    final top = math.max(1, (peak * 1.12).round());
    final ticks = chartTicks(top, unit);
    final week = days.length <= 7;
    final axisStyle = t.body(10, weight: FontWeight.w600, color: t.muted);
    // Wide enough for the widest label ('128 oz'), so none spills out.
    final axis = ticks.fold<double>(axisWidth, (w, ml) {
      final p = TextPainter(text: TextSpan(text: tickLabel(ml, unit), style: axisStyle), textDirection: TextDirection.ltr)
        ..layout();
      final need = p.width + 8;
      p.dispose();
      return math.max(w, need);
    });
    return Column(key: ValueKey('chart-${t.look.name}'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: plotHeight,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: axis,
            child: Stack(clipBehavior: Clip.none, children: [
              for (final ml in ticks)
                Positioned(
                  right: 6,
                  bottom: plotHeight - chartY(ml, top, plotHeight) - 7,
                  child: Text(tickLabel(ml, unit), style: axisStyle, textScaler: TextScaler.noScaling),
                ),
            ]),
          ),
          Expanded(
            child: CustomPaint(
              painter: switch (t.look) {
                Look.deep => _DeepBars(days, top, ticks, t),
                Look.hill => _HillPeaks(days, top, ticks, t),
                Look.clear => _ClearBars(days, top, ticks, t),
                Look.pool => _PoolTubes(days, top, ticks, t),
                Look.ocean => OceanTides(days, top, ticks, t),
              },
            ),
          ),
        ]),
      ),
      const SizedBox(height: 6),
      Padding(
        padding: EdgeInsets.only(left: axis),
        child: week
            ? Row(children: [
                for (final d in days)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        d.date == today ? 'Today' : loc.narrowWeekdays[d.date.toLocalDateTime().weekday % 7],
                        style: t.body(12,
                            weight: d.date == today ? FontWeight.w700 : FontWeight.w500,
                            color: d.date == today ? t.text : t.muted),
                      ),
                    ),
                  ),
              ])
            : Row(children: [
                if (days.isNotEmpty)
                  Flexible(
                    child: Text(loc.formatShortMonthDay(days.first.date.toLocalDateTime()),
                        overflow: TextOverflow.ellipsis, style: t.body(11, color: t.muted)),
                  ),
                const Spacer(),
                Text('Today', style: t.body(11, weight: FontWeight.w700, color: t.text)),
              ]),
      ),
    ]);
  }
}

/// Shared geometry: one slot per day, y from the top value.
abstract class _ChartPainter extends CustomPainter {
  _ChartPainter(this.days, this.top, this.ticks, this.t);
  final List<DaySummary> days;
  final int top;
  final List<int> ticks;
  final SipTheme t;

  late Size size;
  bool get week => days.length <= 7;
  double get slot => size.width / math.max(1, days.length);
  double cx(int i) => (i + .5) * slot;
  double y(num ml) => chartY(ml, top, size.height);

  Paint fill(Color c) => Paint()..color = c;
  Paint line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  void dashed(Canvas c, Offset a, Offset b, Paint p, {double on = 4, double off = 3}) {
    final len = (b - a).distance, dir = (b - a) / len;
    for (var d = 0.0; d < len; d += on + off) {
      c.drawLine(a + dir * d, a + dir * math.min(d + on, len), p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    this.size = size;
    draw(canvas);
  }

  void draw(Canvas c);

  @override
  bool shouldRepaint(_ChartPainter old) => old.days != days || old.top != top || old.t != t;
}

class _DeepBars extends _ChartPainter {
  _DeepBars(super.days, super.top, super.ticks, super.t);

  @override
  void draw(Canvas c) {
    final grid = line(t.muted.withValues(alpha: .22), 1);
    for (final ml in ticks) {
      dashed(c, Offset(0, y(ml)), Offset(size.width, y(ml)), grid);
    }
    c.drawLine(Offset(0, size.height), Offset(size.width, size.height), line(t.muted.withValues(alpha: .26), 1));
    final w = slot * (week ? .62 : .7);
    final r = Radius.circular(week ? 8 : 2);
    for (var i = 0; i < days.length; i++) {
      final d = days[i];
      final x0 = cx(i) - w / 2;
      final track = RRect.fromLTRBAndCorners(x0, y(d.goalMl), x0 + w, size.height, topLeft: r, topRight: r);
      c.drawRRect(track, fill(t.chip));
      if (d.totalMl > 0) {
        final bar = RRect.fromLTRBAndCorners(x0, y(d.totalMl), x0 + w, size.height, topLeft: r, topRight: r);
        if (d.goalMet) {
          c.drawRRect(bar.inflate(1), fill(t.chartMet.withValues(alpha: .35))..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
        }
        c.drawRRect(bar, fill(d.goalMet ? t.chartMet : t.chartShort));
      }
      // That day's goal.
      c.drawLine(Offset(x0, y(d.goalMl)), Offset(x0 + w, y(d.goalMl)), line(t.muted.withValues(alpha: .6), 2)..strokeCap = StrokeCap.butt);
    }
  }
}

class _HillPeaks extends _ChartPainter {
  _HillPeaks(super.days, super.top, super.ticks, super.t);

  @override
  void draw(Canvas c) {
    for (final ml in ticks) {
      c.drawLine(Offset(0, y(ml)), Offset(size.width, y(ml)), line(t.cardBorder.withValues(alpha: .7), 1));
    }
    final base = size.height;
    final hw = week ? slot * .45 : slot * .78;
    final met = Path(), short = Path();
    for (var i = 0; i < days.length; i++) {
      final d = days[i], x = cx(i), top = y(d.totalMl), k = hw * .45;
      final peak = Path()
        ..moveTo(x - hw, base)
        ..cubicTo(x - hw + k, base, x - k, top, x, top)
        ..cubicTo(x + k, top, x + hw - k, base, x + hw, base)
        ..close();
      (d.goalMet ? met : short).addPath(peak, Offset.zero);
    }
    c.drawPath(short, fill(t.chartShort));
    c.drawPath(short, line(t.chartMet, 1.4)..strokeJoin = StrokeJoin.round);
    c.drawPath(met, fill(t.chartMet));
    c.drawPath(met, line(Color.lerp(t.chartMet, t.text, .3)!, 1)..strokeJoin = StrokeJoin.round);
    c.drawLine(Offset(0, base), Offset(size.width, base), line(t.cardBorder, 2));
    final goal = line(t.text.withValues(alpha: .8), 1.5)..strokeCap = StrokeCap.butt;
    for (var i = 0; i < days.length; i++) {
      final d = days[i], x = cx(i), gw = week ? hw * .75 : slot * .48;
      dashed(c, Offset(x - gw, y(d.goalMl)), Offset(x + gw, y(d.goalMl)), goal, on: 3, off: 2);
      if (d.goalMet) {
        final pole = week ? 12.0 : 8.0, fw = week ? 9.0 : 5.0, top = y(d.totalMl);
        final flagTop = math.max(top - pole, 0.0);
        c.drawLine(Offset(x, top), Offset(x, flagTop), line(t.text.withValues(alpha: .85), 1.5));
        c.drawPath(
            Path()
              ..moveTo(x, flagTop)
              ..relativeLineTo(fw, fw * .35)
              ..relativeLineTo(-fw, fw * .35)
              ..close(),
            fill(t.primary));
      }
    }
    if (days.isNotEmpty) c.drawCircle(Offset(cx(days.length - 1), base), 3, fill(t.primary));
  }
}

class _ClearBars extends _ChartPainter {
  _ClearBars(super.days, super.top, super.ticks, super.t);

  @override
  void draw(Canvas c) {
    for (final ml in ticks) {
      c.drawLine(Offset(0, y(ml)), Offset(size.width, y(ml)), line(t.cardBorder, 1));
    }
    final w = slot * (week ? .64 : .78);
    final rTop = Radius.circular(week ? 10 : 2), rBottom = Radius.circular(week ? 4 : 0);
    for (var i = 0; i < days.length; i++) {
      final d = days[i], x0 = cx(i) - w / 2;
      if (d.totalMl > 0) {
        final bar = RRect.fromLTRBAndCorners(x0, y(d.totalMl), x0 + w, size.height,
            topLeft: rTop, topRight: rTop, bottomLeft: rBottom, bottomRight: rBottom);
        if (d.goalMet) {
          c.drawRRect(
              bar,
              Paint()
                ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.chartMet, t.primary],
                ).createShader(bar.outerRect));
        } else {
          // Short days are striped.
          c.save();
          c.clipRRect(bar);
          c.drawRRect(bar, fill(t.card));
          final stripe = line(t.chartShort, 4)..strokeCap = StrokeCap.butt;
          for (var s = -bar.height; s < w + bar.height; s += 8) {
            c.drawLine(Offset(x0 + s, size.height), Offset(x0 + s + bar.height, y(d.totalMl)), stripe);
          }
          c.restore();
          c.drawRRect(bar.deflate(.75), line(t.chartMet, 1.5));
        }
      }
      final gy = y(d.goalMl) - 1;
      c.drawLine(Offset(x0 - 2, gy), Offset(x0 + w + 2, gy), line(t.text.withValues(alpha: .55), 2));
    }
  }
}

class _PoolTubes extends _ChartPainter {
  _PoolTubes(super.days, super.top, super.ticks, super.t);

  @override
  void draw(Canvas c) {
    final w = slot * (week ? .66 : .8);
    final rTop = Radius.circular(week ? 10 : 3), rBottom = Radius.circular(week ? 6 : 3);
    final border = week ? 2.0 : 1.0;
    for (var i = 0; i < days.length; i++) {
      final d = days[i], x0 = cx(i) - w / 2;
      // Each tube is as tall as that day's goal, or the total if higher.
      final tube = RRect.fromLTRBAndCorners(x0, poolTubeTop(d, top, size.height), x0 + w, size.height,
          topLeft: rTop, topRight: rTop, bottomLeft: rBottom, bottomRight: rBottom);
      c.drawRRect(tube, fill(t.card));
      c.save();
      c.clipRRect(tube);
      if (d.totalMl > 0) c.drawRect(Rect.fromLTRB(x0, y(d.totalMl), x0 + w, size.height), fill(d.goalMet ? t.chartMet : t.chartShort));
      final gy = y(d.goalMl);
      c.drawLine(Offset(x0, gy), Offset(x0 + w, gy),
          line(d.goalMet ? const Color.fromRGBO(255, 255, 255, .95) : t.text, week ? 2 : 1)..strokeCap = StrokeCap.butt);
      c.restore();
      c.drawRRect(tube.deflate(border / 2), line(t.text, border));
      if (d.goalMet) {
        final r = week ? 8.5 : 3.5;
        final centre = Offset(cx(i), tube.top);
        c.drawCircle(centre, r, fill(t.highlight));
        c.drawCircle(centre, r, line(t.text, week ? 1.5 : 1));
      }
    }
  }
}

/// Ocean: each day a column of sea with a small wave on top, teal when short
/// of the goal and the look's coral when it reached high tide, where a buoy
/// floats. That day's goal is a dashed line.
class OceanTides extends _ChartPainter {
  OceanTides(super.days, super.top, super.ticks, super.t);

  @override
  void draw(Canvas c) {
    for (final ml in ticks) {
      dashed(c, Offset(0, y(ml)), Offset(size.width, y(ml)), line(t.muted.withValues(alpha: .25), 1), on: 2, off: 4);
    }
    final w = slot * (week ? .6 : .74);
    final r = Radius.circular(week ? 9 : 2);
    for (var i = 0; i < days.length; i++) {
      final d = days[i], x0 = cx(i) - w / 2;
      if (d.totalMl > 0) {
        final top = oceanTideTop(d, this.top, size.height);
        final column = RRect.fromLTRBAndCorners(x0, top, x0 + w, size.height, topLeft: r, topRight: r);
        final colour = d.goalMet ? t.chartMet : t.chartShort;
        c.drawRRect(
            column,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [colour, Color.lerp(colour, t.waterStops.last, .45)!],
              ).createShader(column.outerRect));
        if (week && column.height > 6) {
          // A small crest along the top.
          c.drawPath(
              Path()
                ..moveTo(x0 + 3, top + 4)
                ..quadraticBezierTo(x0 + w / 4, top + 1.5, x0 + w / 2, top + 4)
                ..quadraticBezierTo(x0 + w * 3 / 4, top + 6.5, x0 + w - 3, top + 4),
              line(const Color.fromRGBO(255, 255, 255, .6), 1.5));
        }
      }
      dashed(c, Offset(x0 - 2, y(d.goalMl)), Offset(x0 + w + 2, y(d.goalMl)), line(t.goalLine, 1.5)..strokeCap = StrokeCap.butt,
          on: 3, off: 2);
      if (d.goalMet) {
        final centre = Offset(cx(i), oceanTideTop(d, top, size.height));
        final rad = week ? 5.0 : 2.5;
        c.drawCircle(centre, rad + (week ? 1.5 : .8), fill(t.card));
        c.drawCircle(centre, rad, fill(t.chartMet));
      }
    }
  }
}
