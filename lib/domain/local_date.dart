/// A calendar date with no time or zone. Arithmetic goes through UTC so
/// daylight-saving changes can never skew it.
class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day);

  factory LocalDate.fromDateTime(DateTime dt) =>
      LocalDate(dt.year, dt.month, dt.day);

  static LocalDate parse(String iso) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
    if (m == null) throw FormatException('Not a date', iso);
    final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
    final check = DateTime.utc(y, mo, d);
    if (check.year != y || check.month != mo || check.day != d) {
      throw FormatException('Invalid date', iso);
    }
    return LocalDate(y, mo, d);
  }

  final int year, month, day;

  DateTime get _utc => DateTime.utc(year, month, day);

  String toIso() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  LocalDate addDays(int n) =>
      LocalDate.fromDateTime(_utc.add(Duration(days: n)));

  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  /// Midnight at the start of this date in the device's local zone.
  DateTime toLocalDateTime([int hour = 0, int minute = 0]) =>
      DateTime(year, month, day, hour, minute);

  bool operator <(LocalDate o) => compareTo(o) < 0;
  bool operator <=(LocalDate o) => compareTo(o) <= 0;
  bool operator >(LocalDate o) => compareTo(o) > 0;
  bool operator >=(LocalDate o) => compareTo(o) >= 0;

  @override
  int compareTo(LocalDate o) => _utc.compareTo(o._utc);

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}
