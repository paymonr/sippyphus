import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/backup/backup_codec.dart';
import 'package:sippyphus/backup/backup_files.dart';

Stream<Uint8List> chunks(List<int> sizes) =>
    Stream.fromIterable([for (final n in sizes) Uint8List(n)]);

void main() {
  test('reads a stream within the limit', () async {
    final bytes = await readLimited(chunks([3, 4]), maxBytes: 7);
    expect(bytes.length, 7);
  });

  test('stops reading and rejects a stream over the limit', () async {
    var pulled = 0;
    final stream =
        Stream<Uint8List>.fromIterable(
          List.generate(1000, (_) => Uint8List(10)),
        ).map((c) {
          pulled++;
          return c;
        });
    await expectLater(
      readLimited(stream, maxBytes: 25),
      throwsA(same(BackupFormatException.tooLarge)),
    );
    expect(pulled, lessThan(10));
  });

  test('limit allows ten years of heavy logging', () {
    // ~20 drinks a day for 10 years at ~130 bytes each is about 10 MB.
    expect(maxBackupBytes, greaterThanOrEqualTo(20 * 1024 * 1024));
  });
}
