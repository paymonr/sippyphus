import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/local_date.dart';

void main() {
  test('addDays across US DST change', () {
    expect(LocalDate(2026, 3, 8).addDays(1), LocalDate(2026, 3, 9));
  });
  test('addDays across year end', () {
    expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
  });
  test('addDays negative', () {
    expect(LocalDate(2026, 3, 1).addDays(-1), LocalDate(2026, 2, 28));
  });
  test('daysUntil', () {
    expect(LocalDate(2026, 1, 1).daysUntil(LocalDate(2026, 3, 1)), 59);
  });
  test('iso round trip', () {
    expect(LocalDate.parse('2026-12-10').toIso(), '2026-12-10');
    expect(LocalDate(2026, 1, 5).toIso(), '2026-01-05');
  });
  test('parse rejects invalid', () {
    expect(() => LocalDate.parse('2026-13-01'), throwsFormatException);
    expect(() => LocalDate.parse('2026-02-30'), throwsFormatException);
    expect(() => LocalDate.parse('nope'), throwsFormatException);
  });
  test('fromDateTime uses wall-clock date', () {
    expect(LocalDate.fromDateTime(DateTime(2026, 12, 10, 23, 59)), LocalDate(2026, 12, 10));
  });
  test('ordering', () {
    expect(LocalDate(2026, 1, 2).compareTo(LocalDate(2026, 1, 1)), greaterThan(0));
    expect(LocalDate(2026, 1, 1) < LocalDate(2026, 1, 2), isTrue);
  });
}
