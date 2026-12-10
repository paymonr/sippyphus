import 'package:material_ui/material_ui.dart';

import 'backup/backup_files.dart';
import 'state/app_state.dart';
import 'update/update_controller.dart';
import 'ui/history_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/stats_screen.dart';
import 'ui/today_screen.dart';
import 'ui/update_prompt.dart';

const sourceUrl = 'https://github.com/paymonr/sippyphus';
const seedColor = Color(0xFF1E88E5);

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
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: seedColor, brightness: b),
          useMaterial3: true,
        );
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Sippyphus',
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final pages = [
            TodayScreen(state: widget.state),
            HistoryScreen(state: widget.state),
            StatsScreen(state: widget.state),
            SettingsScreen(
                state: widget.state, files: widget.backupFiles, updates: widget.updates),
          ];
          return Scaffold(
            body: pages[_tab],
            bottomNavigationBar: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.water_drop_outlined), selectedIcon: Icon(Icons.water_drop), label: 'Today'),
                NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'History'),
                NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Stats'),
                NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
              ],
            ),
          );
        },
      ),
    );
  }
}
