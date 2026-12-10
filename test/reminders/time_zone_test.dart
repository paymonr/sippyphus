import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/reminders/time_zone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  final now = DateTime.utc(2026, 12, 10, 12);
  Duration offsetOfLocal() =>
      tz.local.timeZone(now.millisecondsSinceEpoch).offset;

  test('uses the zone the phone reports', () async {
    final named = await syncLocalTimeZone(
      () async => 'Europe/Paris',
      currentOffset: const Duration(hours: 1),
      nowUtc: now,
    );
    expect(named, isTrue);
    expect(tz.local.name, 'Europe/Paris');
  });

  test('follows the phone to a new zone on the next sync', () async {
    await syncLocalTimeZone(
      () async => 'Europe/Paris',
      currentOffset: const Duration(hours: 1),
      nowUtc: now,
    );
    await syncLocalTimeZone(
      () async => 'Asia/Tokyo',
      currentOffset: const Duration(hours: 9),
      nowUtc: now,
    );
    expect(tz.local.name, 'Asia/Tokyo');
  });

  test(
    'unknown zone name falls back to a zone with the current offset, not UTC',
    () async {
      final named = await syncLocalTimeZone(
        () async => 'Not/AZone',
        currentOffset: const Duration(hours: 5, minutes: 30),
        nowUtc: now,
      );
      expect(named, isFalse);
      expect(offsetOfLocal(), const Duration(hours: 5, minutes: 30));
    },
  );

  test('failed lookup falls back to a zone with the current offset', () async {
    await syncLocalTimeZone(
      () async => throw Exception('no zone'),
      currentOffset: const Duration(hours: -7),
      nowUtc: now,
    );
    expect(offsetOfLocal(), const Duration(hours: -7));
  });
}
