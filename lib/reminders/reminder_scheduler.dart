import 'reminder_planner.dart';

abstract class ReminderScheduler {
  /// Asks the OS for notification permission; true if granted.
  Future<bool> requestPermission();

  /// Cancels previously scheduled reminders and schedules [plan].
  Future<void> apply(List<PlannedReminder> plan);
}

class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> apply(List<PlannedReminder> plan) async {}
}
