import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../backup/backup_codec.dart';
import '../data/water_repository.dart';
import '../domain/daily.dart';
import '../domain/local_date.dart';
import '../domain/models.dart';
import '../domain/sounds.dart';
import '../domain/stats.dart';
import '../reminders/reminder_planner.dart';
import '../reminders/reminder_scheduler.dart';
import '../sounds/sound_player.dart';

/// A restore failed. [dataReplaced] says whether the backup had already been
/// saved over the old data when it failed.
class RestoreException implements Exception {
  const RestoreException({required this.dataReplaced, required this.cause});

  final bool dataReplaced;
  final Object cause;

  @override
  String toString() => 'RestoreException(dataReplaced: $dataReplaced, $cause)';
}

class RestoreResult {
  const RestoreResult({required this.remindersTurnedOff});

  /// The backup had reminders on but notification permission was refused.
  final bool remindersTurnedOff;
}

class AppState extends ChangeNotifier {
  AppState({
    required this._repo,
    required this._reminders,
    SoundPlayer? sounds,
    DateTime Function()? clock,
    int? peopleSeed,
  })  : _sounds = sounds ?? NoopSoundPlayer(),
        _clock = clock ?? DateTime.now,
        peopleSeed = peopleSeed ?? Random().nextInt(1 << 30);

  /// Picks the swimmers' and floaters' colours and routes: new each time the app starts.
  final int peopleSeed;

  static const defaultGoalMl = 2500;
  static const minGoalMl = 250, maxGoalMl = 10000;

  final WaterRepository _repo;
  final ReminderScheduler _reminders;
  final SoundPlayer _sounds;
  final DateTime Function() _clock;

  List<Entry> _entries = [];
  List<GoalChange> _goals = [];
  AppSettings _settings = AppSettings.defaults();
  late LocalDate _today;

  WaterRepository get repository => _repo;
  DateTime now() => _clock();

  LocalDate get today => _today;
  AppSettings get settings => _settings;
  List<GoalChange> get goals => List.unmodifiable(_goals);

  List<Entry> get todayEntries =>
      entriesOn(_today).reversed.toList(growable: false);
  int get todayTotalMl =>
      entriesOn(_today).fold(0, (s, e) => s + e.amountMl);
  int get todayGoalMl => goalForDay(_today, _goals);
  int get currentGoalMl => todayGoalMl;

  LocalDate? get firstDay => _entries.isEmpty
      ? null
      : _entries.map((e) => e.localDate).reduce((a, b) => a < b ? a : b);

  /// Entries on [day], oldest first.
  List<Entry> entriesOn(LocalDate day) =>
      _entries.where((e) => e.localDate == day).toList()
        ..sort((a, b) => a.loggedAtUtc.compareTo(b.loggedAtUtc));

  List<DaySummary> summaries(LocalDate from, LocalDate to) =>
      dailySummaries(_entries, _goals, from, to);

  OverallStats get stats => computeOverallStats(_entries, _goals, _today);

  Future<void> load() async {
    _today = LocalDate.fromDateTime(_clock());
    _goals = await _repo.goalChanges();
    if (_goals.isEmpty) {
      await _repo.setGoal(_today, defaultGoalMl);
      _goals = await _repo.goalChanges();
    }
    _entries = await _repo.allEntries();
    _settings = await _repo.loadSettings();
    await _afterChange();
  }

  /// Re-reads the clock; call when the app resumes.
  /// Called when the app comes back to the foreground: moves Today to the
  /// current date and re-plans reminders, which also picks up a new time
  /// zone if the phone travelled.
  Future<void> refresh() => _afterChange();

  void _checkAmount(int ml) {
    if (ml < AppSettings.minAmountMl || ml > AppSettings.maxAmountMl) {
      throw ArgumentError.value(ml, 'amountMl', 'out of range');
    }
  }

  Future<Entry> addDrink(int amountMl, {DateTime? atLocal}) async {
    _checkAmount(amountMl);
    final wasBelowGoal = todayTotalMl < todayGoalMl;
    final saved = await _repo.addEntry(Entry.at(atLocal ?? _clock(), amountMl));
    // Right after saving, before rescheduling reminders, so the sound keeps
    // up with the tap. Not awaited: logging never waits on the speaker.
    final sound = _settings.drinkSound;
    if (sound != null) unawaited(previewSound(sound));
    _entries = await _repo.allEntries();
    // This drink reached the goal: the party starts, with its chime.
    if (sound != null && wasBelowGoal && todayTotalMl >= todayGoalMl) unawaited(_partyChime());
    await _afterChange();
    return saved;
  }

  /// Plays [sound]. Best effort: a sound that fails to play is ignored.
  Future<void> previewSound(AppSound sound) async {
    try {
      await _sounds.play(sound);
    } catch (_) {}
  }

  Future<void> _partyChime() async {
    try {
      await _sounds.playPartyChime();
    } catch (_) {}
  }

  Future<void> undo(Entry e) => deleteEntry(e);

  /// Puts back a deleted entry exactly as it was (undo for delete).
  Future<void> reinsert(Entry e) async {
    await _repo.addEntry(e);
    _entries = await _repo.allEntries();
    await _afterChange();
  }

  Future<void> editEntry(Entry e, {int? amountMl, DateTime? atLocal}) async {
    if (amountMl != null) _checkAmount(amountMl);
    final updated = atLocal == null
        ? e.copyWith(amountMl: amountMl)
        : Entry.at(atLocal, amountMl ?? e.amountMl, id: e.id);
    await _repo.updateEntry(updated);
    _entries = await _repo.allEntries();
    await _afterChange();
  }

  Future<void> deleteEntry(Entry e) async {
    await _repo.deleteEntry(e.id!);
    _entries = await _repo.allEntries();
    await _afterChange();
  }

  Future<void> setGoal(int goalMl) async {
    if (goalMl < minGoalMl || goalMl > maxGoalMl) {
      throw ArgumentError.value(goalMl, 'goalMl', 'out of range');
    }
    await _repo.setGoal(_today, goalMl);
    _goals = await _repo.goalChanges();
    await _afterChange();
  }

  Future<void> _edits = Future.value();

  /// Applies [change] to the settings as they are once every earlier edit has
  /// saved, so quick taps (a stepper's + twice) each count.
  Future<void> editSettings(AppSettings Function(AppSettings current) change) {
    final next = _edits.then((_) => updateSettings(change(_settings)));
    _edits = next.catchError((Object _) {});
    return next;
  }

  Future<void> updateSettings(AppSettings s) async {
    s.validate();
    await _repo.saveSettings(s);
    _settings = s;
    await _afterChange();
  }

  /// Turning on asks for notification permission first; returns false
  /// (and leaves reminders off) if it is denied.
  Future<bool> setRemindersEnabled(bool on) async {
    if (on && !await _reminders.requestPermission()) return false;
    await updateSettings(
        _settings.copyWith(reminders: _settings.reminders.copyWith(enabled: on)));
    return true;
  }

  BackupData exportData() => BackupData(
        entries: List.of(_entries),
        goals: List.of(_goals),
        settings: _settings,
        exportedAtUtc: _clock().toUtc(),
      );

  /// Replaces all data with [d]. If the backup has reminders on (e.g. a new
  /// phone), asks for notification permission first and turns them off if
  /// it is refused, so the switch never claims reminders that can't show.
  Future<RestoreResult> restore(BackupData d) async {
    var settings = d.settings;
    var turnedOff = false;
    try {
      if (settings.reminders.enabled && !await _reminders.requestPermission()) {
        settings = settings.copyWith(
            reminders: settings.reminders.copyWith(enabled: false));
        turnedOff = true;
      }
      await _repo.replaceAll(d.entries, d.goals, settings);
    } catch (e) {
      throw RestoreException(dataReplaced: false, cause: e);
    }
    try {
      await load();
    } catch (e) {
      throw RestoreException(dataReplaced: true, cause: e);
    }
    return RestoreResult(remindersTurnedOff: turnedOff);
  }

  Future<void> _afterChange() async {
    _today = LocalDate.fromDateTime(_clock());
    await _reminders.apply(planReminders(_settings.reminders,
        nowLocal: _clock(), goalMetToday: todayTotalMl >= todayGoalMl),
        sound: _settings.reminderSound);
    notifyListeners();
  }
}
