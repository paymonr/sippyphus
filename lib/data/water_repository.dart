import '../domain/local_date.dart';
import '../domain/models.dart';

abstract class WaterRepository {
  /// Ascending by logged time.
  Future<List<Entry>> allEntries();
  Future<Entry> addEntry(Entry e);
  Future<void> updateEntry(Entry e);
  Future<void> deleteEntry(int id);
  Future<List<GoalChange>> goalChanges();
  Future<void> setGoal(LocalDate effective, int goalMl);
  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings s);

  /// Replaces all data in one transaction: on failure nothing changes.
  Future<void> replaceAll(
      List<Entry> entries, List<GoalChange> goals, AppSettings s);

  /// Free-form local values that are not user data (never backed up).
  Future<String?> getMeta(String key);
  Future<void> setMeta(String key, String value);
}
