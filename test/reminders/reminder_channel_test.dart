import 'package:flutter_test/flutter_test.dart';
import 'package:sippyphus/domain/sounds.dart';
import 'package:sippyphus/reminders/reminder_scheduler.dart';

void main() {
  test('the phone default keeps the original reminders channel', () {
    final c = reminderChannelFor(null);
    expect(c.id, 'reminders');
    expect(c.name, 'Drink reminders');
    expect(c.rawSound, isNull);
  });

  test('each sound has its own channel using its raw resource', () {
    final c = reminderChannelFor(AppSound.glug);
    expect(c.id, 'reminders_glug');
    expect(c.name, 'Drink reminders (Glug)');
    expect(c.rawSound, 'glug');
  });

  test('there is one channel per choice and no duplicates', () {
    expect(allReminderChannelIds, hasLength(7));
    expect(allReminderChannelIds.toSet(), hasLength(7));
    expect(allReminderChannelIds, contains('reminders'));
    for (final s in AppSound.values) {
      expect(allReminderChannelIds, contains(reminderChannelFor(s).id));
    }
  });
}
