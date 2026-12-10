import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'backup_codec.dart';

export 'backup_codec.dart' show maxBackupBytes;

/// Saving and opening backup files through the system file picker, so the
/// user chooses where they go (a folder, Google Drive, Nextcloud, ...).
abstract class BackupFiles {
  /// Returns false if the user cancelled.
  Future<bool> save(Uint8List bytes, String fileName);

  /// Returns null if the user cancelled. Throws
  /// [BackupFormatException.tooLarge] for files over [maxBackupBytes].
  Future<Uint8List?> pick();
}

/// Collects [stream], giving up with [BackupFormatException.tooLarge] as soon
/// as it passes [maxBytes] instead of reading the rest into memory.
Future<Uint8List> readLimited(
  Stream<Uint8List> stream, {
  required int maxBytes,
}) async {
  final out = BytesBuilder(copy: false);
  await for (final chunk in stream) {
    if (out.length + chunk.length > maxBytes) {
      throw BackupFormatException.tooLarge;
    }
    out.add(chunk);
  }
  return out.takeBytes();
}

class FilePickerBackupFiles implements BackupFiles {
  @override
  Future<bool> save(Uint8List bytes, String fileName) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: backupMimeType,
    );
    return uri != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return null;
    final file = files.first;
    if ((file.lengthSync() ?? 0) > maxBackupBytes) {
      throw BackupFormatException.tooLarge;
    }
    return readLimited(file.readAsByteStream(), maxBytes: maxBackupBytes);
  }
}
