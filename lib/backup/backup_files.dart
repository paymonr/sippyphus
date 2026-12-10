import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Saving and opening backup files through the system file picker, so the
/// user chooses where they go (a folder, Google Drive, Nextcloud, ...).
abstract class BackupFiles {
  /// Returns false if the user cancelled.
  Future<bool> save(Uint8List bytes, String fileName);

  /// Returns null if the user cancelled.
  Future<Uint8List?> pick();
}

class FilePickerBackupFiles implements BackupFiles {
  @override
  Future<bool> save(Uint8List bytes, String fileName) async {
    final uri = await FilePicker.saveFile(
        fileName: fileName, bytes: bytes, mimeType: 'application/json');
    return uri != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return null;
    return files.first.readAsBytes();
  }
}
