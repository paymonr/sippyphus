import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// One ticker for a whole scene. It runs only while [active], while the app is
/// in the foreground, and while the phone allows motion; otherwise time stands still.
class SceneClock extends StatefulWidget {
  const SceneClock({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;

  static final ValueListenable<double> _never = ValueNotifier(0);

  /// Seconds the scene has been moving.
  static ValueListenable<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SceneTime>()?.time ?? _never;

  @override
  State<SceneClock> createState() => _SceneClockState();
}

class _SceneClockState extends State<SceneClock> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((d) => _time.value = _base + d.inMicroseconds / 1e6);
  double _base = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SceneClock old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    _sync();
  }

  void _sync() {
    final run = widget.active && _foreground && !MediaQuery.disableAnimationsOf(context);
    if (run && !_ticker.isActive) {
      _ticker.start();
    } else if (!run && _ticker.isActive) {
      _base = _time.value;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SceneTime(time: _time, child: widget.child);
}

class _SceneTime extends InheritedWidget {
  const _SceneTime({required this.time, required super.child});
  final ValueListenable<double> time;

  @override
  bool updateShouldNotify(_SceneTime old) => old.time != time;
}

/// Rebuilds [builder] on every tick of the enclosing [SceneClock].
class SceneTimeBuilder extends StatelessWidget {
  const SceneTimeBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, double t) builder;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<double>(valueListenable: SceneClock.of(context), builder: (c, t, _) => builder(c, t));
}
