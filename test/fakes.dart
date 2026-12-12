import 'dart:typed_data';

import 'package:sippyphus/backup/backup_files.dart';
import 'package:sippyphus/update/release_info.dart';
import 'package:sippyphus/update/update_checker.dart';
import 'package:sippyphus/update/update_controller.dart';
import 'package:sippyphus/update/version.dart';
import 'package:sippyphus/data/water_repository.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/reminders/reminder_planner.dart';
import 'package:sippyphus/reminders/reminder_scheduler.dart';
import 'package:sippyphus/domain/sounds.dart';
import 'package:sippyphus/sounds/sound_player.dart';

class FakeRepository implements WaterRepository {
  final entries = <Entry>[];
  final goals = <LocalDate, int>{};
  AppSettings settings = AppSettings.defaults();
  final meta = <String, String>{};
  var _nextId = 1;
  bool failReplace = false;

  /// Saving a drink fails.
  bool failAdd = false;

  /// After a successful replaceAll, reading entries back fails.
  bool failReadsAfterReplace = false;
  bool _replaced = false;

  @override
  Future<List<Entry>> allEntries() async {
    if (failReadsAfterReplace && _replaced) throw StateError('read failed');
    return [...entries]..sort((a, b) => a.loggedAtUtc.compareTo(b.loggedAtUtc));
  }

  @override
  Future<Entry> addEntry(Entry e) async {
    if (failAdd) throw StateError('save failed');
    final saved = Entry(
        id: _nextId++,
        loggedAtUtc: e.loggedAtUtc,
        localDate: e.localDate,
        utcOffsetMinutes: e.utcOffsetMinutes,
        amountMl: e.amountMl);
    entries.add(saved);
    return saved;
  }

  @override
  Future<void> updateEntry(Entry e) async {
    final i = entries.indexWhere((x) => x.id == e.id);
    entries[i] = e;
  }

  @override
  Future<void> deleteEntry(int id) async => entries.removeWhere((e) => e.id == id);

  @override
  Future<List<GoalChange>> goalChanges() async =>
      [for (final g in goals.entries) GoalChange(g.key, g.value)];

  @override
  Future<void> setGoal(LocalDate effective, int goalMl) async => goals[effective] = goalMl;

  @override
  Future<AppSettings> loadSettings() async => settings;

  @override
  Future<void> saveSettings(AppSettings s) async => settings = s;

  @override
  Future<void> replaceAll(List<Entry> e, List<GoalChange> g, AppSettings s) async {
    if (failReplace) throw StateError('replace failed');
    _replaced = true;
    entries.clear();
    goals.clear();
    for (final x in e) {
      await addEntry(x);
    }
    for (final x in g) {
      goals[x.effectiveDate] = x.goalMl;
    }
    settings = s;
  }

  @override
  Future<String?> getMeta(String key) async => meta[key];

  @override
  Future<void> setMeta(String key, String value) async => meta[key] = value;
}

class FakeScheduler implements ReminderScheduler {
  bool grant = true;
  bool failPermission = false;
  int permissionRequests = 0;
  List<PlannedReminder>? lastPlan;
  int applyCount = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (failPermission) throw StateError('permission failed');
    return grant;
  }

  AppSound? lastSound;

  bool failApply = false;

  @override
  Future<void> apply(List<PlannedReminder> plan, {AppSound? sound}) async {
    if (failApply) throw StateError('scheduling failed');
    applyCount++;
    lastPlan = plan;
    lastSound = sound;
  }
}

class FakeClock {
  FakeClock(this.now);
  DateTime now;
  DateTime call() => now;
}

class FakeBackupFiles implements BackupFiles {
  Uint8List? saved;
  String? savedName;
  bool saveResult = true;
  Uint8List? toPick;
  Object? pickError;

  @override
  Future<bool> save(Uint8List bytes, String fileName) async {
    saved = bytes;
    savedName = fileName;
    return saveResult;
  }

  @override
  Future<Uint8List?> pick() async {
    if (pickError != null) throw pickError!;
    return toPick;
  }
}

class FakeReleaseSource implements ReleaseSource {
  ReleaseInfo? result;
  bool fail = false;
  int calls = 0;

  @override
  Future<ReleaseInfo?> check() async {
    calls++;
    if (fail) throw UpdateCheckException('offline');
    return result;
  }
}

class FakeInstaller implements UpdateInstaller {
  ReleaseInfo? installed;
  UpdateInstallException? error;

  @override
  Future<void> downloadAndInstall(ReleaseInfo r, {void Function(double)? onProgress}) async {
    onProgress?.call(0.5);
    if (error != null) throw error!;
    installed = r;
  }
}

ReleaseInfo fakeRelease([String v = '1.2.0']) => ReleaseInfo(AppVersion.tryParse(v)!,
    'Better streaks.', Uri.parse('https://github.com/paymonr/sippyphus/releases/download/v$v/sippyphus-v$v.apk'), 'ab' * 32);

class FakeSoundPlayer implements SoundPlayer {
  final played = <AppSound>[];
  int chimes = 0;
  bool fail = false;

  @override
  Future<void> playPartyChime() async {
    if (fail) throw StateError('audio failed');
    chimes++;
  }

  @override
  Future<void> play(AppSound sound) async {
    if (fail) throw StateError('audio failed');
    played.add(sound);
  }
}
