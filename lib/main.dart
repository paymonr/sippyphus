import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app.dart';
import 'backup/backup_files.dart';
import 'data/sqlite_water_repository.dart';
import 'fonts.dart';
import 'reminders/reminder_scheduler.dart';
import 'sounds/sound_player.dart';
import 'state/app_state.dart';
import 'update/update_controller.dart';
import 'update/update_wiring.dart';
import 'update/version.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicences();
  final repo = await SqliteWaterRepository.open();
  final reminders = await LocalNotificationsScheduler.init();
  final state = AppState(
      repo: repo, reminders: reminders, sounds: AudioplayersSoundPlayer());
  await state.load();
  final info = await PackageInfo.fromPlatform();
  final current = AppVersion.tryParse(info.version) ?? AppVersion(0, 0, 0);
  final updates = UpdateController(
    source: githubReleaseSource(current),
    installer: OtaUpdateInstaller(),
    state: state,
    current: current,
  );
  runApp(SippyphusApp(
      state: state, backupFiles: FilePickerBackupFiles(), updates: updates));
}
