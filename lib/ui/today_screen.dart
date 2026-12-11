import 'package:material_ui/material_ui.dart';

import '../domain/appearance.dart';
import '../domain/models.dart';
import '../domain/units.dart';
import '../state/app_state.dart';
import 'scene/string_lights.dart';
import 'scene/today_scene.dart';
import 'theme/sip_theme.dart';
import 'widgets/amount_dialog.dart';
import 'widgets/entry_tile.dart';

const goalMetLine = 'Goal met. The boulder rolls back at midnight.';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  /// Goes up once per logged drink; the scene plays its effect each time.
  int _bursts = 0;

  AppState get state => widget.state;

  Future<void> _add(BuildContext context, int ml, {DateTime? atLocal}) async {
    final messenger = ScaffoldMessenger.of(context);
    final Entry entry;
    try {
      entry = await state.addDrink(ml, atLocal: atLocal);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text("Couldn't save that drink. Try again.")));
      return;
    }
    // Saved: the level is changing now, so the water reacts now.
    if (mounted) setState(() => _bursts++);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        // A banner with an action stays up by default; this one is a nudge.
        persist: false,
        duration: const Duration(seconds: 3),
        content: Text('Added ${formatVolume(ml, state.settings.unit)}'),
        action: SnackBarAction(label: 'Undo', onPressed: () => state.undo(entry)),
      ));
  }

  Future<void> _custom(BuildContext context) async {
    // Starts at now; the time of day can be moved back to log a drink from earlier today.
    final r = await showAmountDialog(context,
        unit: state.settings.unit, initialTime: state.now(), withTime: true, withDate: false, now: state.now);
    if (r != null && context.mounted) {
      await _add(context, r.ml, atLocal: r.time);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final s = state.settings;
    final total = state.todayTotalMl, goal = state.todayGoalMl;
    final scene = TodayScene(
      fraction: goal > 0 ? total / goal : 0,
      goalMl: goal,
      unit: s.unit,
      settings: s,
      burstCount: _bursts,
      seed: state.peopleSeed,
    );
    final pool = t.look == Look.pool;
    final sections = <Widget>[
      _Header(date: state.now(), streak: state.stats.currentStreak),
      ..._summary(context, t, scene, total, goal),
      _QuickAdd(
        amounts: s.quickAddMl,
        unit: s.unit,
        onAdd: (ml) => _add(context, ml),
        onCustom: () => _custom(context),
      ),
      _Drinks(state: state),
    ];
    // A plain scroll view: a day's drinks are few, and everything stays built.
    final list = SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final w in sections)
          w is _FullBleed ? w : Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 8), child: w),
      ]),
    );
    final column = SafeArea(
      bottom: false,
      child: Column(children: [
        StringLightsBar(setting: s.stringLights, brightness: t.brightness),
        Expanded(child: list),
      ]),
    );
    return Scaffold(
      backgroundColor: t.background.colors.first,
      body: pool
          ? Stack(children: [Positioned.fill(child: scene), column])
          : DecoratedBox(decoration: BoxDecoration(gradient: t.background), child: column),
    );
  }

  List<Widget> _summary(BuildContext context, SipTheme t, Widget scene, int total, int goal) {
    final unit = state.settings.unit;
    final pct = goal > 0 ? (total * 100 / goal).round() : 0;
    final totalText = formatVolume(total, unit);
    final ofText = 'of ${formatVolume(goal, unit)} · $pct%';
    final status = total >= goal ? goalMetLine : '${formatVolume(goal - total, unit)} to go';
    Widget totalLine(double size) => Text(totalText,
        key: const ValueKey('today-total'),
        textAlign: TextAlign.center,
        style: t.display(size).copyWith(height: 1, letterSpacing: -1, fontFeatures: const [FontFeature.tabularFigures()]));
    Widget statusLine({Color? colour}) => Text(status,
        textAlign: TextAlign.center, style: t.body(13, weight: FontWeight.w600, color: colour ?? t.accent));
    final centred = Column(children: [
      totalLine(46),
      const SizedBox(height: 6),
      Text(ofText, textAlign: TextAlign.center, style: t.body(14, color: t.muted)),
      const SizedBox(height: 4),
      statusLine(),
    ]);
    switch (t.look) {
      case Look.deep:
        return [centred, Center(child: scene)];
      case Look.hill:
        return [centred, _FullBleed(child: scene)];
      case Look.clear:
        return [
          Center(child: scene),
          Column(children: [
            totalLine(26),
            const SizedBox(height: 4),
            Text(ofText, textAlign: TextAlign.center, style: t.body(14, color: t.muted)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: total >= goal ? t.streakBg : t.chip, borderRadius: BorderRadius.circular(999)),
              child: statusLine(colour: total >= goal ? t.streakFg : t.onChip),
            ),
          ]),
        ];
      case Look.pool:
        return [
          _PoolCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('DAILY INTAKE',
                        style: t.body(11, weight: FontWeight.w700, color: t.muted).copyWith(letterSpacing: .9))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: total >= goal ? t.highlight : t.chip,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: t.cardBorder, width: 1.5),
                  ),
                  child: Text('$pct%', style: t.body(12, weight: FontWeight.w800, color: t.onChip)),
                ),
              ]),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: totalLine(46)),
              const SizedBox(height: 4),
              Text(ofText, style: t.body(14, weight: FontWeight.w600, color: t.muted)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 12,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: t.chip,
                    border: Border.all(color: t.cardBorder, width: 2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: goal > 0 ? (total / goal).clamp(0.0, 1.0) : 0,
                    child: ColoredBox(color: total >= goal ? t.highlight : t.waterStops.first),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(status, style: t.body(13, weight: FontWeight.w700, color: t.text)),
            ]),
          ),
          // Room to see the pool between the cards.
          const SizedBox(height: 140),
        ];
    }
  }
}

/// A section that runs edge to edge (the Hill).
class _FullBleed extends StatelessWidget {
  const _FullBleed({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: child);
}

/// Pool's chunky white cards.
class _PoolCard extends StatelessWidget {
  const _PoolCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.cardBorder, width: 2),
        boxShadow: [BoxShadow(offset: const Offset(0, 5), color: t.cardBorder)],
      ),
      child: child,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.date, required this.streak});
  final DateTime date;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final pool = t.look == Look.pool;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(MaterialLocalizations.of(context).formatMediumDate(date),
              style: t.body(12, weight: FontWeight.w600, color: t.muted).copyWith(letterSpacing: .5)),
          const SizedBox(height: 2),
          Text('Today', style: t.display(pool ? 32 : 28, weight: pool ? FontWeight.w800 : FontWeight.w700)),
        ]),
      ),
      if (streak > 0)
        Flexible(
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: t.streakBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: pool ? t.text : t.streakFg.withValues(alpha: .4), width: pool ? 2 : 1),
              boxShadow: pool ? [BoxShadow(offset: const Offset(0, 3), color: t.text)] : null,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.water_drop, size: 14, color: t.streakFg),
              const SizedBox(width: 6),
              Flexible(
                child: Text('$streak-day streak',
                    overflow: TextOverflow.ellipsis,
                    style: t.body(13, weight: pool ? FontWeight.w800 : FontWeight.w600, color: t.streakFg)),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _QuickAdd extends StatelessWidget {
  const _QuickAdd({required this.amounts, required this.unit, required this.onAdd, required this.onCustom});
  final List<int> amounts;
  final VolumeUnit unit;
  final ValueChanged<int> onAdd;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // With large text the button drops below the label rather than overflowing.
      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
        _SectionLabel('Quick add'),
        TextButton.icon(
          onPressed: onCustom,
          style: TextButton.styleFrom(
            foregroundColor: t.accent,
            minimumSize: const Size(44, 44),
            textStyle: t.body(13, weight: FontWeight.w600),
          ),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('Custom amount'),
        ),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        for (var i = 0; i < amounts.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _QuickTile(ml: amounts[i], unit: unit, onTap: () => onAdd(amounts[i]))),
        ],
      ]),
    ]);
    return t.look == Look.pool ? _PoolCard(child: body) : body;
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Semantics(
      header: true,
      child: Text(text.toUpperCase(), style: t.body(12, weight: FontWeight.w700, color: t.muted).copyWith(letterSpacing: 1)),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.ml, required this.unit, required this.onTap});
  final int ml;
  final VolumeUnit unit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final label = formatVolume(ml, unit);
    final radius = BorderRadius.circular(t.cardRadius);
    return Semantics(
      button: true,
      label: 'Add $label',
      excludeSemantics: true,
      child: Material(
        color: t.card,
        shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: t.cardBorder, width: t.borderWidth)),
        child: InkWell(
          key: ValueKey('quick-$ml'),
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 76),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                CustomPaint(
                  size: Size(22, (15 + ml / 60).clamp(16.0, 30.0)),
                  painter: _GlassIcon(stroke: t.accent, fill: t.accent.withValues(alpha: .22)),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      maxLines: 1,
                      style: t.display(14).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A tumbler, half full; taller for bigger amounts.
class _GlassIcon extends CustomPainter {
  _GlassIcon({required this.stroke, required this.fill});
  final Color stroke, fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 20, size.height / 26);
    canvas.drawPath(
        Path()
          ..moveTo(4.2, 12)
          ..lineTo(15.8, 12)
          ..lineTo(14.7, 23.5)
          ..lineTo(5.3, 23.5)
          ..close(),
        Paint()..color = fill);
    final line = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
        Path()
          ..moveTo(3, 2)
          ..lineTo(17, 2)
          ..lineTo(15, 24)
          ..lineTo(5, 24)
          ..close(),
        line);
    canvas.drawLine(const Offset(4.2, 12), const Offset(15.8, 12), line..color = stroke.withValues(alpha: .75));
  }

  @override
  bool shouldRepaint(_GlassIcon old) => old.stroke != stroke || old.fill != fill;
}

class _Drinks extends StatelessWidget {
  const _Drinks({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    final entries = state.todayEntries;
    final card = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (entries.isEmpty)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Nothing yet today. The boulder waits.', style: t.body(14, color: t.muted)),
        )
      else
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) Divider(height: 1, color: t.cardBorder.withValues(alpha: .5)),
          EntryTile(entry: entries[i], state: state),
        ],
    ]);
    final pool = t.look == Look.pool;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!pool) ...[_SectionLabel("Today's drinks"), const SizedBox(height: 6)],
      pool
          ? _PoolCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _SectionLabel("Today's drinks"),
              card,
            ]))
          : Container(
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(t.cardRadius),
                border: Border.all(color: t.cardBorder, width: t.borderWidth),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(type: MaterialType.transparency, child: card),
            ),
    ]);
  }
}
