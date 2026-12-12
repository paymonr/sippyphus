import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/models.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';
import 'clear_scene.dart';
import 'deep_scene.dart';
import 'hill_scene.dart';
import 'party.dart';
import 'ocean_scene.dart';
import 'people.dart';
import 'pool_scene.dart';
import 'scene_clock.dart';

/// Today's picture for the current look: Beaker's tank, the Hill, Clear's flask
/// the Pool or the Ocean. [fraction] is today's total over the goal; it can pass 1 (the
/// Clear and Pool percentages show it) but everything is drawn clamped to 0–1.
/// [seed] picks the swimmers' and floaters' colours and routes; [burstCount]
/// going up plays the water effect once.
///
/// At or over the goal the pool party is on. When a drink takes [fraction]
/// from below 1 to 1 or more ([burstCount] goes up in the same update, as
/// Today logs the drink and bumps it together) the party opens with a burst.
class TodayScene extends StatefulWidget {
  const TodayScene({super.key, required this.fraction, required this.goalMl, required this.unit,
      required this.settings, required this.burstCount, required this.seed});
  final double fraction;
  final int goalMl;
  final VolumeUnit unit;
  final AppSettings settings;
  final int burstCount, seed;

  @override
  State<TodayScene> createState() => _TodaySceneState();
}

class _TodaySceneState extends State<TodayScene> {
  late People _people = _make();
  late bool _partyOn = partyCue(after: widget.fraction) != PartyCue.off;

  /// When the burst began on the scene clock; null for a party without one.
  double? _burstStart;

  /// A drink just crossed the goal; the burst starts at the clock's next reading.
  bool _burstDue = false;

  People _make() =>
      generatePeople(
      seed: widget.seed, swimmers: widget.settings.swimmers, floaters: widget.settings.floaters, fish: widget.settings.fish);

  @override
  void didUpdateWidget(TodayScene old) {
    super.didUpdateWidget(old);
    if (old.seed != widget.seed ||
        old.settings.swimmers != widget.settings.swimmers ||
        old.settings.floaters != widget.settings.floaters ||
        old.settings.fish != widget.settings.fish) {
      _people = _make();
    }
    switch (partyCue(before: old.fraction, after: widget.fraction, drank: old.burstCount != widget.burstCount)) {
      case PartyCue.off:
        _partyOn = _burstDue = false;
        _burstStart = null;
      case PartyCue.burst:
        _partyOn = _burstDue = true;
      case PartyCue.party:
        _partyOn = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final effect = s.waterEffect;
    final hasPeople = !_people.isEmpty;
    final fraction = widget.fraction.isFinite ? widget.fraction.clamp(0.0, 10.0) : 0.0;
    final look = SipTheme.of(context).look;
    Widget scene(Party party) => switch (look) {
          Look.deep => Center(
              child: DeepScene(
                  fraction: fraction, people: _people, effect: effect, burstCount: widget.burstCount, party: party)),
          Look.hill => Center(
              child: HillScene(
                  fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
                  burstCount: widget.burstCount, party: party)),
          Look.clear => Center(
              child: ClearScene(
                  fraction: fraction, people: _people, effect: effect, burstCount: widget.burstCount, party: party)),
          Look.pool => PoolScene(
              fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
              burstCount: widget.burstCount, party: party),
          Look.ocean => OceanScene(
              fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
              burstCount: widget.burstCount, party: party),
        };
    // Its own layer, so the moving water doesn't repaint the rest of Today.
    return RepaintBoundary(
      child: SceneClock(
        active: effect != WaterEffect.still || hasPeople || _partyOn,
        child: Builder(builder: (context) {
          if (_burstDue) {
            _burstDue = false;
            // Under reduced motion there is no burst: the party just stands there.
            if (!MediaQuery.disableAnimationsOf(context)) _burstStart = SceneClock.of(context).value;
          }
          return scene(_partyOn ? Party(on: true, burstStart: _burstStart, seed: widget.seed) : Party.off);
        }),
      ),
    );
  }
}
