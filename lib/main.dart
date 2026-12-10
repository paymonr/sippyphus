import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'backup/backup_files.dart';
import 'data/sqlite_water_repository.dart';
import 'reminders/reminder_scheduler.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await SqliteWaterRepository.open();
  final reminders = await LocalNotificationsScheduler.init();
  final state = AppState(repo: repo, reminders: reminders);
  await state.load();
  runApp(SippyphusApp(state: state, backupFiles: FilePickerBackupFiles()));
}
