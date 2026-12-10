import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/backup/backup_codec.dart';
import 'package:sippyphus/domain/local_date.dart';
import 'package:sippyphus/domain/models.dart';
import 'package:sippyphus/domain/sounds.dart';
import 'package:sippyphus/domain/units.dart';

const notBackup = "This file isn't a Sippyphus backup.";
const newer =
    'This backup was made by a newer version of Sippyphus. Update the app and try again.';
const damaged = "This backup file is damaged and can't be restored.";

Uint8List bytesOf(Object json) => Uint8List.fromList(utf8.encode(jsonEncode(json)));

Map<String, dynamic> validJson() => {
      'format': 'sippyphus-backup',
      'version': 1,
      'exportedAt': '2026-12-10T17:00:00.000Z',
      'entries': [
        {
          'loggedAtUtc': '2026-12-10T17:00:00.000Z',
          'localDate': '2026-12-10',
          'utcOffsetMinutes': -480,
          'amountMl': 250
        }
      ],
      'goalChanges': [
        {'effectiveDate': '2026-12-01', 'goalMl': 2500}
      ],
      'settings': {
        'unit': 'ml',
        'quickAddMl': [250, 500],
        'reminders': {
          'enabled': false,
          'intervalHours': 2,
          'start': '08:00',
          'end': '21:00'
        }
      }
    };

Matcher throwsBackup(String msg) => throwsA(
    isA<BackupFormatException>().having((e) => e.userMessage, 'userMessage', msg));

void main() {
  test('round trip', () {
    final data = BackupData(
      entries: [
        Entry(
            loggedAtUtc: DateTime.utc(2026, 12, 11, 7, 30),
            localDate: LocalDate(2026, 12, 10),
            utcOffsetMinutes: -480,
            amountMl: 250),
      ],
      goals: [GoalChange(LocalDate(2026, 12, 1), 2500)],
      settings: AppSettings.defaults().copyWith(unit: VolumeUnit.flOz),
      exportedAtUtc: DateTime.utc(2026, 12, 10, 17),
    );
    final back = decodeBackup(encodeBackup(data));
    expect(back.entries, data.entries);
    expect(back.goals, data.goals);
    expect(back.settings, data.settings);
    expect(back.exportedAtUtc, data.exportedAtUtc);
  });

  test('decodes the documented v1 format', () {
    final d = decodeBackup(bytesOf(validJson()));
    expect(d.entries.single.amountMl, 250);
    expect(d.entries.single.localDate, LocalDate(2026, 12, 10));
    expect(d.goals.single, GoalChange(LocalDate(2026, 12, 1), 2500));
  });

  test('a backup from v1.0, which has no sound settings, restores with the default sounds', () {
    final d = decodeBackup(bytesOf(validJson()));
    expect(d.settings.drinkSound, AppSound.plip);
    expect(d.settings.reminderSound, isNull);
  });

  test('entry ids are not carried in backups', () {
    final d = decodeBackup(bytesOf(validJson()));
    expect(d.entries.single.id, isNull);
  });

  test('a file saved with a UTF-8 byte-order mark still decodes', () {
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...bytesOf(validJson())]);
    expect(decodeBackup(bytes).goals, isNotEmpty);
  });

  test('backupFileName', () {
    expect(backupFileName(DateTime(2026, 12, 10, 9)), 'sippyphus-backup-2026-12-10.json.gz');
  });

  group('compressed backups', () {
    BackupData sample() => BackupData(
          entries: [Entry.at(DateTime(2026, 12, 10, 9), 250)],
          goals: [GoalChange(LocalDate(2026, 12, 1), 2500)],
          settings: AppSettings.defaults(),
          exportedAtUtc: DateTime.utc(2026, 12, 10, 17),
        );

    test('a backup is saved as gzip with readable, indented JSON inside', () {
      final bytes = encodeBackup(sample());
      expect(bytes.sublist(0, 2), [0x1f, 0x8b]);
      final text = utf8.decode(const GZipDecoder().decodeBytes(bytes));
      expect(text, contains('\n  "format": "sippyphus-backup",\n'));
    });

    test('the file type is gzip', () {
      expect(backupMimeType, 'application/gzip');
    });

    test('a plain JSON backup from before compression still restores', () {
      expect(decodeBackup(bytesOf(validJson())).entries.single.amountMl, 250);
    });

    test('a cut-off compressed backup is refused as damaged', () {
      final b = encodeBackup(sample());
      expect(() => decodeBackup(Uint8List.fromList(b.sublist(0, b.length ~/ 2))), throwsBackup(damaged));
    });

    test('a compressed file that unpacks past the size limit is refused as too big', () {
      final bomb = const GZipEncoder().encodeBytes(Uint8List(maxBackupBytes + 1));
      expect(bomb.length, lessThan(1024 * 1024));
      expect(() => decodeBackup(bomb), throwsA(same(BackupFormatException.tooLarge)));
    });
  });

  group('not a backup', () {
    test('binary', () => expect(() => decodeBackup(Uint8List.fromList([0xff, 0xd8, 0xff, 0x00])), throwsBackup(notBackup)));
    test('not json', () => expect(() => decodeBackup(Uint8List.fromList(utf8.encode('hello'))), throwsBackup(notBackup)));
    test('json array', () => expect(() => decodeBackup(bytesOf([1, 2])), throwsBackup(notBackup)));
    test('other format', () => expect(() => decodeBackup(bytesOf(validJson()..['format'] = 'other')), throwsBackup(notBackup)));
    test('format missing', () => expect(() => decodeBackup(bytesOf(validJson()..remove('format'))), throwsBackup(notBackup)));
  });

  test('newer version', () {
    expect(() => decodeBackup(bytesOf(validJson()..['version'] = 2)), throwsBackup(newer));
  });

  group('damaged', () {
    test('truncated json', () {
      final b = utf8.encode(jsonEncode(validJson()));
      expect(() => decodeBackup(Uint8List.fromList(b.sublist(0, b.length ~/ 2))), throwsBackup(notBackup));
    });
    test('version missing', () => expect(() => decodeBackup(bytesOf(validJson()..remove('version'))), throwsBackup(damaged)));
    test('amount zero', () {
      final j = validJson();
      (j['entries'] as List).first['amountMl'] = 0;
      expect(() => decodeBackup(bytesOf(j)), throwsBackup(damaged));
    });
    test('empty goals', () => expect(() => decodeBackup(bytesOf(validJson()..['goalChanges'] = [])), throwsBackup(damaged)));
    test('bad date', () {
      final j = validJson();
      (j['entries'] as List).first['localDate'] = '2026-02-30';
      expect(() => decodeBackup(bytesOf(j)), throwsBackup(damaged));
    });
    test('too many quick-add buttons', () {
      final j = validJson();
      (j['settings'] as Map)['quickAddMl'] = [1, 2, 3, 4, 5, 6, 7];
      expect(() => decodeBackup(bytesOf(j)), throwsBackup(damaged));
    });
    test('entries missing', () => expect(() => decodeBackup(bytesOf(validJson()..remove('entries'))), throwsBackup(damaged)));
  });

  test('autoUpdateCheck defaults to true when absent and round-trips', () {
    expect(decodeBackup(bytesOf(validJson())).settings.autoUpdateCheck, isTrue);
    final j = validJson();
    (j['settings'] as Map)['autoUpdateCheck'] = false;
    expect(decodeBackup(bytesOf(j)).settings.autoUpdateCheck, isFalse);
    final s = AppSettings.defaults().copyWith(autoUpdateCheck: false);
    expect(AppSettings.fromJson(s.toJson()).autoUpdateCheck, isFalse);
    expect(AppSettings.defaults().autoUpdateCheck, isTrue);
  });
}
