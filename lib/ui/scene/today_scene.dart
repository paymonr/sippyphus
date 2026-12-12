import 'package:material_ui/material_ui.dart';

import '../../domain/appearance.dart';
import '../../domain/models.dart';
import '../../domain/units.dart';
import '../theme/sip_theme.dart';
import 'clear_scene.dart';
import 'deep_scene.dart';
import 'hill_scene.dart';
import 'ocean_scene.dart';
import 'people.dart';
import 'pool_scene.dart';
import 'scene_clock.dart';

/// Today's picture for the current look: Beaker's tank, the Hill, Clear's flask
/// the Pool or the Ocean. [fraction] is today's total over the goal; it can pass 1 (the
/// Clear and Pool percentages show it) but everything is drawn clamped to 0–1.
/// [seed] picks the swimmers' and floaters' colours and routes; [burstCount]
/// going up plays the water effect once.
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
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final effect = s.waterEffect;
    final hasPeople = !_people.isEmpty;
    final fraction = widget.fraction.isFinite ? widget.fraction.clamp(0.0, 10.0) : 0.0;
    final scene = switch (SipTheme.of(context).look) {
      Look.deep => Center(child: DeepScene(fraction: fraction, people: _people, effect: effect, burstCount: widget.burstCount)),
      Look.hill => Center(
          child: HillScene(
              fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
              burstCount: widget.burstCount)),
      Look.clear => Center(child: ClearScene(fraction: fraction, people: _people, effect: effect, burstCount: widget.burstCount)),
      Look.pool => PoolScene(
          fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
          burstCount: widget.burstCount),
      Look.ocean => OceanScene(
          fraction: fraction, goalMl: widget.goalMl, unit: widget.unit, people: _people, effect: effect,
          burstCount: widget.burstCount),
    };
    // Its own layer, so the moving water doesn't repaint the rest of Today.
    return RepaintBoundary(child: SceneClock(active: effect != WaterEffect.still || hasPeople, child: scene));
  }
}
