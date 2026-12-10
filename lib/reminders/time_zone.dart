import 'package:timezone/timezone.dart' as tz;

/// Points `tz.local` at the phone's current zone, so reminders fire at the
/// right local time. Call it before every scheduling pass: the phone may
/// have changed zones since the app started.
///
/// [zoneId] asks the OS for its zone name. If that fails or names a zone the
/// database doesn't know, falls back to a zone whose offset right now is
/// [currentOffset] (the phone's offset), which is right until the next
/// daylight-saving change, instead of UTC. Returns true if the zone was
/// found by name.
Future<bool> syncLocalTimeZone(
  Future<String> Function() zoneId, {
  required Duration currentOffset,
  DateTime? nowUtc,
}) async {
  try {
    tz.setLocalLocation(tz.getLocation(await zoneId()));
    return true;
  } catch (_) {
    final ms = (nowUtc ?? DateTime.now().toUtc()).millisecondsSinceEpoch;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.timeZone(ms).offset == currentOffset) {
        tz.setLocalLocation(loc);
        return false;
      }
    }
    tz.setLocalLocation(tz.UTC);
    return false;
  }
}
