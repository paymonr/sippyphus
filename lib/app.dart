import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'backup/backup_files.dart';
import 'domain/appearance.dart';
import 'state/app_state.dart';
import 'update/update_controller.dart';
import 'ui/history_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/stats_screen.dart';
import 'ui/today_screen.dart';
import 'ui/theme/sip_theme.dart';
import 'ui/update_prompt.dart';
import 'ui/widgets/sip_nav_bar.dart';

const sourceUrl = 'https://github.com/paymonr/sippyphus';

class SippyphusApp extends StatefulWidget {
  const SippyphusApp(
      {super.key, required this.state, required this.backupFiles, required this.updates});

  final AppState state;
  final BackupFiles backupFiles;
  final UpdateController updates;

  @override
  State<SippyphusApp> createState() => _SippyphusAppState();
}

class _SippyphusAppState extends State<SippyphusApp> with WidgetsBindingObserver {
  int _tab = 0;
  final _navigator = GlobalKey<NavigatorState>();
  Object? _promptedFor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.updates.addListener(_maybePrompt);
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.updates.autoCheck());
  }

  @override
  void dispose() {
    widget.updates.removeListener(_maybePrompt);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      widget.state.refresh();
      widget.updates.autoCheck();
    }
  }

  /// Shows the update dialog once per offered release.
  void _maybePrompt() {
    final r = widget.updates.pending;
    final ctx = _navigator.currentContext;
    if (r == null) _promptedFor = null;
    if (r == null || ctx == null || identical(_promptedFor, r)) return;
    _promptedFor = r;
    showUpdateDialog(ctx, widget.updates, r);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final s = widget.state.settings;
        return MaterialApp(
          navigatorKey: _navigator,
          title: 'Sippyphus',
          theme: SipTheme.resolve(s.look, Brightness.light).toThemeData(),
          darkTheme: SipTheme.resolve(s.look, Brightness.dark).toThemeData(),
          themeMode: switch (s.brightness) {
            BrightnessPref.system => ThemeMode.system,
            BrightnessPref.light => ThemeMode.light,
            BrightnessPref.dark => ThemeMode.dark,
          },
          home: Builder(builder: (context) {
          final pages = [
            TodayScreen(state: widget.state),
            HistoryScreen(state: widget.state),
            StatsScreen(state: widget.state),
            SettingsScreen(
                state: widget.state, files: widget.backupFiles, updates: widget.updates),
          ];
          return Scaffold(
            body: pages[_tab],
            bottomNavigationBar: SipNavBar(selected: _tab, onSelected: (i) => setState(() => _tab = i)),
          );
        }),
          // Above every route, so pushed screens get the same bars.
          builder: (context, child) {
            final t = SipTheme.of(context);
            final icons = t.isDark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: icons,
                statusBarBrightness: t.brightness,
                systemNavigationBarColor: t.navBg,
                systemNavigationBarIconBrightness: icons,
                systemNavigationBarDividerColor: Colors.transparent,
              ),
              child: child!,
            );
          },
        );
      },
    );
  }
}
