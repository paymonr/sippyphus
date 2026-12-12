import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/appearance.dart';
import '../domain/models.dart';
import '../domain/sounds.dart';
import '../state/app_state.dart';
import 'scene/people.dart';
import 'scene/scene_clock.dart';
import 'scene/effects.dart';
import 'scene/string_lights.dart';
import 'scene/waves.dart';
import 'theme/sip_theme.dart';
import 'widgets/sound_picker.dart';
import 'widgets/themed.dart';

const _effectDescriptions = {
  WaterEffect.tide: 'The waterline rises with a soft glow',
  WaterEffect.ripple: 'Rings spread across the surface',
  WaterEffect.bubbles: 'Bubbles rise to the top',
  WaterEffect.splash: 'A drop falls in and splashes',
  WaterEffect.wavePool: 'A set of swells rolls in, each bigger than the last, and everyone rides them',
  WaterEffect.still: 'No motion',
};

const _lightDescriptions = {
  StringLights.colourful: 'Amber, coral, mint, blue and pink',
  StringLights.warmYellow: 'One cosy golden glow',
  StringLights.off: 'No lights',
};

/// The sound when you log a drink and the sound of each reminder.
class SoundsScreen extends StatelessWidget {
  const SoundsScreen({super.key, required this.state});

  final AppState state;

  Future<void> _pickDrinkSound(AppSound? sound) async {
    final s = state.settings;
    await state.updateSettings(sound == null ? s.copyWith(clearDrinkSound: true) : s.copyWith(drinkSound: sound));
    if (sound != null) await state.previewSound(sound);
  }

  Future<void> _pickReminderSound(AppSound? sound) async {
    final s = state.settings;
    await state.updateSettings(sound == null ? s.copyWith(clearReminderSound: true) : s.copyWith(reminderSound: sound));
    if (sound != null) await state.previewSound(sound);
  }


  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final t = SipTheme.of(context);
        final s = state.settings;
        return ThemedPage(
          lights: StringLightsBar(setting: s.stringLights, brightness: t.brightness),
          children: [
            const BackHeader(title: 'Sounds', subtitle: 'When you drink & when it reminds you'),
            _Section(
              id: 'drink',
              icon: Icons.local_drink_outlined,
              title: 'Drink sound',
              note: 'Plays when you log a drink.',
              child: SoundList(
                noneLabel: 'Off',
                noneDescription: 'Silent',
                current: s.drinkSound,
                onPick: _pickDrinkSound,
                onPlay: state.previewSound,
              ),
            ),
            _Section(
              id: 'reminder',
              icon: Icons.notifications_active_outlined,
              title: 'Reminder sound',
              note: 'Plays with each drink reminder, at your phone’s notification volume.',
              child: SoundList(
                noneLabel: 'Phone default',
                noneDescription: 'Your notification sound',
                current: s.reminderSound,
                onPick: _pickReminderSound,
                onPlay: state.previewSound,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// What the water does, the people in it and the string lights.
class EffectsScreen extends StatelessWidget {
  const EffectsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final t = SipTheme.of(context);
        final s = state.settings;
        return ThemedPage(
          lights: StringLightsBar(setting: s.stringLights, brightness: t.brightness),
          children: [
            const BackHeader(title: 'Effects', subtitle: 'Water, people & lights'),
            _Section(
              id: 'effect',
              icon: Icons.waves_rounded,
              title: 'Water effect',
              note: 'What the water does when you log a drink. Still also turns off the moving waves.',
              child: RadioGroup<WaterEffect>(
                groupValue: s.waterEffect,
                onChanged: (e) => state.updateSettings(state.settings.copyWith(waterEffect: e)),
                child: Column(children: [
                  for (final e in WaterEffect.values)
                    RadioListTile<WaterEffect>(
                      value: e,
                      title: Text(e.displayName),
                      subtitle: Text(_effectDescriptions[e]!),
                      secondary: EffectPreview(effect: e),
                    ),
                ]),
              ),
            ),
            _Section(
              id: 'people',
              icon: Icons.pool_rounded,
              title: 'People in the water',
              note: 'Tiny people keep you company in the water. Everyone gets random colours each time you open the app.',
              child: Column(children: [
                _CountSlider(
                  id: 'swimmers',
                  name: 'Swimmers',
                  description: 'Doing laps along the waterline',
                  value: s.swimmers,
                  onChanged: (n) => state.editSettings((c) => c.copyWith(swimmers: n)),
                ),
                Divider(height: 1, color: t.cardBorder.withValues(alpha: .5)),
                _CountSlider(
                  id: 'floaters',
                  name: 'Floaters',
                  description: 'Lounging in tubes, on floats and in arm floaties',
                  value: s.floaters,
                  onChanged: (n) => state.editSettings((c) => c.copyWith(floaters: n)),
                ),
                Divider(height: 1, color: t.cardBorder.withValues(alpha: .5)),
                _CountSlider(
                  id: 'fish',
                  name: 'Fish',
                  description: 'Swimming under the surface',
                  value: s.fish,
                  onChanged: (n) => state.editSettings((c) => c.copyWith(fish: n)),
                ),
              ]),
            ),
            _Section(
              id: 'lights',
              icon: Icons.light_outlined,
              title: 'String lights',
              note: 'A strand of little lights along the top of the screen. They glow in dark mode; in light mode the bulbs are off.',
              child: RadioGroup<StringLights>(
                groupValue: s.stringLights,
                onChanged: (l) => state.updateSettings(state.settings.copyWith(stringLights: l)),
                child: Column(children: [
                  for (final l in StringLights.values)
                    RadioListTile<StringLights>(
                      value: l,
                      title: Text(l.displayName),
                      subtitle: Text(_lightDescriptions[l]!),
                      secondary: _BulbSample(l),
                    ),
                ]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.id, required this.icon, required this.title, required this.note, required this.child});
  final String id, title, note;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Column(key: ValueKey('section-$id'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Icon(icon, size: 18, color: t.accent),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(header: true, child: Text(title, style: t.display(18, weight: FontWeight.w600))),
        ),
      ]),
      const SizedBox(height: 4),
      Text(note, style: t.body(13, color: t.muted)),
      const SizedBox(height: 8),
      SipCard(padding: const EdgeInsets.symmetric(vertical: 4), child: child),
    ]);
  }
}

/// A count from [AppSettings.minPeople] to [AppSettings.maxPeople], one notch per step.
class _CountSlider extends StatelessWidget {
  const _CountSlider(
      {required this.id, required this.name, required this.description, required this.value, required this.onChanged});
  final String id, name, description;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: t.body(15, weight: FontWeight.w600)),
              Text(description, style: t.body(12, color: t.muted)),
            ]),
          ),
          ExcludeSemantics(
            child: SizedBox(width: 28, child: Text('$value', textAlign: TextAlign.center, style: t.display(20))),
          ),
        ]),
        Slider(
          key: ValueKey('people-$id'),
          min: AppSettings.minPeople.toDouble(),
          max: AppSettings.maxPeople.toDouble(),
          divisions: AppSettings.maxPeople - AppSettings.minPeople,
          value: value.toDouble(),
          label: '$value',
          semanticFormatterCallback: (v) => '$name: ${v.round()}',
          activeColor: t.strong,
          inactiveColor: t.cardBorder,
          onChanged: (v) {
            if (v.round() != value) onChanged(v.round());
          },
        ),
      ]),
    );
  }
}

/// Five sample bulbs, lit as the strand would be in dark mode.
class _BulbSample extends StatelessWidget {
  const _BulbSample(this.lights);
  final StringLights lights;

  @override
  Widget build(BuildContext context) {
    if (lights == StringLights.off) return const SizedBox(width: 62);
    final colours = lights == StringLights.warmYellow ? warmBulbs : colourfulBulbs;
    return ExcludeSemantics(
      child: SizedBox(
        width: 62,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colours[i % colours.length].bulb,
                boxShadow: [BoxShadow(color: colours[i % colours.length].glow, blurRadius: 5)],
              ),
            ),
        ]),
      ),
    );
  }
}

/// Flask's waves, with wave pool swells small enough for the 44 px tile.
const _previewStyle = WaveStyle(perWidth: 2, backHeight: 14, frontHeight: 12, backOpacity: .68, wavePoolAmp: 9);

/// A small tank of water showing [effect] every few seconds.
class EffectPreview extends StatefulWidget {
  const EffectPreview({super.key, required this.effect});
  final WaterEffect effect;

  @override
  State<EffectPreview> createState() => _EffectPreviewState();
}

class _EffectPreviewState extends State<EffectPreview> {
  Timer? _timer;
  int _bursts = 0;
  bool _motion = false;
  AppLifecycleState? _app = WidgetsBinding.instance.lifecycleState;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onStateChange: (s) {
    _app = s;
    _sync();
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lifecycle; // Starts listening.
    _motion = !MediaQuery.disableAnimationsOf(context) && widget.effect != WaterEffect.still;
    _sync();
  }

  /// Runs the timer only while there is motion to show and the app is on screen.
  void _sync() {
    final shown = _app != AppLifecycleState.paused && _app != AppLifecycleState.hidden;
    if (_motion && shown) {
      _timer ??= Timer(const Duration(milliseconds: 2600), _drink);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Logs a pretend drink, and the next one 2.6 s later or once this one has played out.
  void _drink() {
    setState(() => _bursts++);
    final next = math.max(2600, (effectSeconds(widget.effect) * 1000).ceil() + 400);
    _timer = Timer(Duration(milliseconds: next), _drink);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = SipTheme.of(context);
    return ExcludeSemantics(
      child: Container(
        width: 56,
        height: 44,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: t.chip,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: t.cardBorder, width: t.borderWidth),
        ),
        child: RepaintBoundary(
          child: SceneClock(
          active: widget.effect != WaterEffect.still,
          child: WaterLayers(
            level: .55,
            style: _previewStyle,
            people: const People(swimmers: [], floaters: []),
            effect: widget.effect,
            burstCount: _bursts,
          ),
        ),
        ),
      ),
    );
  }
}
