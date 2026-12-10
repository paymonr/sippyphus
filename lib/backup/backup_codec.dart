import 'dart:convert';
import 'dart:typed_data';

import '../domain/local_date.dart';
import '../domain/models.dart';

const int backupFormatVersion = 1;
const String _formatTag = 'sippyphus-backup';

class BackupFormatException implements Exception {
  BackupFormatException(this.userMessage);

  final String userMessage;

  static final notBackup =
      BackupFormatException("This file isn't a Sippyphus backup.");
  static final newer = BackupFormatException(
      'This backup was made by a newer version of Sippyphus. Update the app and try again.');
  static final tooLarge =
      BackupFormatException('This file is too big to be a Sippyphus backup.');
  static final damaged =
      BackupFormatException("This backup file is damaged and can't be restored.");

  @override
  String toString() => 'BackupFormatException: $userMessage';
}

class BackupData {
  BackupData({
    required this.entries,
    required this.goals,
    required this.settings,
    required this.exportedAtUtc,
  });

  final List<Entry> entries;
  final List<GoalChange> goals;
  final AppSettings settings;
  final DateTime exportedAtUtc;
}

String backupFileName(DateTime now) =>
    'sippyphus-backup-${LocalDate.fromDateTime(now).toIso()}.json';

Uint8List encodeBackup(BackupData d) {
  final json = {
    'format': _formatTag,
    'version': backupFormatVersion,
    'exportedAt': d.exportedAtUtc.toUtc().toIso8601String(),
    'entries': [
      for (final e in d.entries)
        {
          'loggedAtUtc': e.loggedAtUtc.toUtc().toIso8601String(),
          'localDate': e.localDate.toIso(),
          'utcOffsetMinutes': e.utcOffsetMinutes,
          'amountMl': e.amountMl,
        }
    ],
    'goalChanges': [
      for (final g in d.goals)
        {'effectiveDate': g.effectiveDate.toIso(), 'goalMl': g.goalMl}
    ],
    'settings': d.settings.toJson(),
  };
  return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(json)));
}

BackupData decodeBackup(Uint8List bytes) {
  final Object? root;
  try {
    root = jsonDecode(utf8.decode(bytes));
  } catch (_) {
    throw BackupFormatException.notBackup;
  }
  if (root is! Map<String, dynamic> || root['format'] != _formatTag) {
    throw BackupFormatException.notBackup;
  }
  final version = root['version'];
  if (version is int && version > backupFormatVersion) {
    throw BackupFormatException.newer;
  }
  try {
    if (version != backupFormatVersion) throw const FormatException('version');
    final entries = [
      for (final raw in root['entries'] as List)
        _entry(raw as Map<String, dynamic>)
    ];
    final goals = [
      for (final raw in root['goalChanges'] as List)
        _goal(raw as Map<String, dynamic>)
    ];
    if (goals.isEmpty) throw const FormatException('no goals');
    return BackupData(
      entries: entries,
      goals: goals,
      settings: AppSettings.fromJson(root['settings']),
      exportedAtUtc: DateTime.parse(root['exportedAt'] as String).toUtc(),
    );
  } catch (_) {
    throw BackupFormatException.damaged;
  }
}

Entry _entry(Map<String, dynamic> m) {
  final amount = m['amountMl'] as int;
  if (amount < AppSettings.minAmountMl || amount > AppSettings.maxAmountMl) {
    throw const FormatException('amount');
  }
  final offset = m['utcOffsetMinutes'] as int;
  if (offset.abs() > 18 * 60) throw const FormatException('offset');
  return Entry(
    loggedAtUtc: DateTime.parse(m['loggedAtUtc'] as String).toUtc(),
    localDate: LocalDate.parse(m['localDate'] as String),
    utcOffsetMinutes: offset,
    amountMl: amount,
  );
}

GoalChange _goal(Map<String, dynamic> m) {
  final goal = m['goalMl'] as int;
  if (goal <= 0) throw const FormatException('goal');
  return GoalChange(LocalDate.parse(m['effectiveDate'] as String), goal);
}
