import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../domain/local_date.dart';
import '../domain/models.dart';

const int backupFormatVersion = 1;

/// Largest backup import will read, compressed or unpacked. Ten years of
/// heavy logging is ~16 MB of readable JSON.
const int maxBackupBytes = 32 * 1024 * 1024;

const String backupMimeType = 'application/gzip';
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
    'sippyphus-backup-${LocalDate.fromDateTime(now).toIso()}.json.gz';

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
  // Readable JSON inside gzip: compression makes the indentation nearly free,
  // and any unzip tool turns the file back into text you can read.
  return const GZipEncoder().encodeBytes(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
      level: 9);
}

bool _isGzip(Uint8List b) => b.length >= 2 && b[0] == 0x1f && b[1] == 0x8b;

/// Unpacks a gzip backup, refusing one that would grow past [maxBackupBytes].
Uint8List _gunzip(Uint8List bytes) {
  try {
    return const GZipDecoder()
        .decodeBytes(bytes, verify: true, maxOutputSize: maxBackupBytes);
  } on ArchiveLimitException {
    throw BackupFormatException.tooLarge;
  } catch (_) {
    throw BackupFormatException.damaged;
  }
}

/// Reads a backup: gzip (v1.2 on) or the plain JSON earlier versions saved.
BackupData decodeBackup(Uint8List bytes) {
  final json = _isGzip(bytes) ? _gunzip(bytes) : bytes;
  final Object? root;
  try {
    root = jsonDecode(utf8.decode(json));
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
