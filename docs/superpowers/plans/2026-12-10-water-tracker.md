# Sippyphus Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.
> **TDD is mandatory** (owner's global rule): every code change gets a failing test first, watched fail, then minimal code. Exceptions must be named: toolchain/config (Task 1 setup steps), release signing config (Task 13).

**Goal:** A private, GPL-3.0 Flutter water tracker for Android (iOS-ready) with daily goal, quick logging, history, overall stats, local reminders, file-based backup/restore, and self-update from GitHub Releases.

**Architecture:** Pure-Dart domain logic (`lib/domain`, `lib/backup/backup_codec.dart`, `lib/reminders/reminder_planner.dart`) holds all rules and is unit tested without Flutter plugins. A SQLite repository persists data. One `AppState` `ChangeNotifier` (no state-management package) owns the in-memory model, takes an injected clock, repository and reminder scheduler, and is what screens listen to. Plugins (sqflite, file_picker, flutter_local_notifications) sit behind thin classes so tests use fakes.

**Tech Stack:** Flutter stable (latest at setup time), Dart 3, `sqflite` (+ `sqflite_common_ffi` dev, for tests on Linux), `flutter_local_notifications`, `timezone`, `flutter_timezone`, `file_picker` (v12+ static API: `FilePicker.saveFile(fileName:, bytes:, mimeType:)`, `FilePicker.pickFiles()` → `PlatformFile.readAsBytes()`), `fl_chart`. Add packages with `flutter pub add` to get current versions.

**Spec:** `docs/superpowers/specs/2026-12-10-water-app-design.md`

## Global Constraints

- Network: only the updater (Task 13) may make requests, only to `api.github.com` and the release-asset URL GitHub returns. Until Task 13, the main manifest has no `INTERNET`; Task 13 adds `INTERNET` + `REQUEST_INSTALL_PACKAGES` and updates the guard test.
- No analytics, crash reporting, ads, Firebase, or Google Play Services — including transitively. All networking code lives under `lib/update/`; nothing else imports an HTTP client. Every new dependency must be open source.
- License: GPL-3.0-or-later (`LICENSE` file, `pubspec.yaml` has no `publish_to` change needed; set `publish_to: none`).
- Storage is always integer ml. Units are display only. fl oz = US fl oz = 29.5735 ml; oz input rounds to whole ml.
- A drink belongs to the local calendar date where and when it was logged (stored `localDate`), never re-projected into the current time zone.
- Each day is judged against the goal in effect that day (latest `GoalChange` with `effectiveDate <= day`; for days before the first change, the earliest change's goal).
- Defaults: goal 2500 ml, quick-add [250, 500] ml, unit ml, reminders off, interval 2 h, window 08:00–21:00.
- Reminders: local only, `AndroidScheduleMode.inexactAllowWhileIdle`, no `SCHEDULE_EXACT_ALARM`, survive reboot, permission requested only when the user turns reminders on; skip today's remaining reminders once today's goal is met.
- Backup import replaces all data after confirmation, atomically; files with unknown or newer `version` are rejected with a clear message.
- Input bounds (my call, see Review Focus): drink amount 1–5000 ml; goal 250–10000 ml; quick-add amounts 1–5000 ml, 1–4 buttons; reminder interval 1–6 h.
- App name: **Sippyphus** (owner's choice). Dart package `sippyphus`. Application id: `io.github.paymonr.sippyphus` (never change after first release). Repo: public `github.com/paymonr/sippyphus`.

## Review Focus

1. **Importing a bad file** (a photo, a truncated JSON, a backup from a newer app version) → clear error message, existing data untouched. Tests: Task 6 (codec errors), Task 5 (`replaceAll` rolls back on failure).
2. **Silly input** (custom amount 0, negative, "abc", 99999; goal 0) → rejected with inline error, nothing saved. Tests: Task 2 (`parseAmountInput`), Task 8 (AppState rejects out-of-range).
3. **App left open across midnight** → on resume, Today shows the new day with 0 and streak math uses the new date. Test: Task 8 (`refresh` after clock advances).
4. **Reminder window that doesn't fit** (end before start, interval longer than the window) → still exactly one reminder at the start time, never zero or a crash. Test: Task 7.
5. **Editing an old drink's time across midnight** (e.g. 23:50 → 00:10 next day) → it moves to that day's total and stats update. Test: Task 8 (`editEntry` changes `localDate`).

---

## File Structure

```
lib/
  main.dart                         app bootstrap, wiring real implementations
  app.dart                          MaterialApp + bottom navigation (Today / History / Stats / Settings)
  domain/
    units.dart                      VolumeUnit, formatVolume, parseAmountInput, conversions
    local_date.dart                 LocalDate value type (y/m/d), from DateTime, iso string, +days
    models.dart                     Entry, GoalChange, ReminderConfig, AppSettings
    daily.dart                      goalForDay, dailyTotals, DaySummary
    stats.dart                      OverallStats, computeOverallStats
  data/
    water_repository.dart           abstract WaterRepository
    sqlite_water_repository.dart    sqflite implementation + schema
  backup/
    backup_codec.dart               BackupData, encodeBackup, decodeBackup, BackupFormatException
    backup_files.dart               file_picker glue (export/import bytes)
  reminders/
    reminder_planner.dart           planReminders (pure)
    reminder_scheduler.dart         abstract ReminderScheduler + LocalNotificationsScheduler
  state/
    app_state.dart                  AppState ChangeNotifier
  ui/
    today_screen.dart
    history_screen.dart
    day_detail_screen.dart
    stats_screen.dart
    settings_screen.dart
    widgets/entry_tile.dart, widgets/amount_dialog.dart, widgets/progress_ring.dart
test/  (mirrors lib/)  + test/fakes.dart, test/manifest_test.dart
```

---

### Task 1: Toolchain, project scaffold, guards

**Files:**
- Create: Flutter project in repo root, `LICENSE`, `README.md` (stub), `test/manifest_test.dart`
- Modify: `pubspec.yaml`, `.gitignore`

**Interfaces:** Produces: a building Flutter project with package name `sippyphus`.

Setup steps are toolchain/config (TDD exception: pure config).

- [ ] **Step 1: Install toolchain (user-space, no sudo)**
  - JDK 17 (Temurin tarball) → `~/.local/jdk-17`; Flutter stable via `git clone -b stable https://github.com/flutter/flutter.git ~/development/flutter`; Android cmdline-tools → `~/Android/Sdk/cmdline-tools/latest`; `sdkmanager "platform-tools" "platforms;android-<latest>" "build-tools;<latest>"`; accept licenses.
  - Add `JAVA_HOME`, `ANDROID_HOME`, and PATH entries to `~/.bashrc`.
  - `flutter config --no-analytics` and `dart --disable-analytics` (consistent with the project's ethos).
  - Run: `flutter doctor` — Expected: Flutter and Android toolchain ✓ (Chrome/Linux desktop missing is fine).
- [ ] **Step 2: Scaffold** — `flutter create --org io.github.paymonr --project-name sippyphus --platforms android,ios .` ; set `publish_to: none`, description; add GPL-3.0 `LICENSE` text; `.gitignore` adds `android/key.properties`, `*.jks`, `*.keystore`.
- [ ] **Step 3: Write the guard test** `test/manifest_test.dart`:

```dart
test('main manifest does not request INTERNET', () {
  final xml = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  expect(xml.contains('android.permission.INTERNET'), isFalse);
});
```

- [ ] **Step 4:** `flutter test test/manifest_test.dart` — Expected: PASS (template's main manifest has no INTERNET). Then temporarily add the permission to confirm it fails, and remove it. Delete the template's `test/widget_test.dart` counter test.
- [ ] **Step 5:** `flutter build apk --debug` — Expected: builds.
- [ ] **Step 6: Commit** `chore: scaffold Flutter project, GPL-3.0, no-INTERNET guard`

---

### Task 2: Units

**Files:** Create `lib/domain/units.dart`, Test `test/domain/units_test.dart`

**Interfaces — Produces:**
- `enum VolumeUnit { ml, flOz }` with `String get storageName` (`'ml'`, `'floz'`) and `static VolumeUnit fromStorageName(String)` (throws `ArgumentError` on unknown).
- `const double mlPerFlOz = 29.5735;`
- `String formatVolume(int ml, VolumeUnit unit)` 
- `int? parseAmountInput(String text, VolumeUnit unit, {required int minMl, required int maxMl})` — returns ml or null if not a number / out of range.

- [ ] **Step 1: Failing tests**

```dart
expect(formatVolume(250, VolumeUnit.ml), '250 ml');
expect(formatVolume(1000, VolumeUnit.ml), '1 L');
expect(formatVolume(1250, VolumeUnit.ml), '1.25 L');
expect(formatVolume(2500, VolumeUnit.ml), '2.5 L');
expect(formatVolume(250, VolumeUnit.flOz), '8.5 fl oz');
expect(formatVolume(2366, VolumeUnit.flOz), '80 fl oz');
expect(parseAmountInput('8', VolumeUnit.flOz, minMl: 1, maxMl: 5000), 237);
expect(parseAmountInput('300', VolumeUnit.ml, minMl: 1, maxMl: 5000), 300);
expect(parseAmountInput(' 2,5 ', VolumeUnit.flOz, minMl: 1, maxMl: 5000), 74); // comma decimal accepted
for (final bad in ['', 'abc', '0', '-5', '99999']) {
  expect(parseAmountInput(bad, VolumeUnit.ml, minMl: 1, maxMl: 5000), isNull);
}
expect(VolumeUnit.fromStorageName('floz'), VolumeUnit.flOz);
```

Rules: ml < 1000 → `"<n> ml"`; ≥ 1000 → litres, up to 2 decimals, trailing zeros trimmed. fl oz → 1 decimal, trailing `.0` trimmed.
- [ ] **Step 2:** `flutter test test/domain/units_test.dart` — Expected: FAIL (undefined).
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run — Expected: PASS.
- [ ] **Step 5: Commit** `feat: volume units and parsing`

---

### Task 3: Models, LocalDate, goal-per-day, daily totals

**Files:** Create `lib/domain/local_date.dart`, `lib/domain/models.dart`, `lib/domain/daily.dart`; Tests `test/domain/local_date_test.dart`, `test/domain/daily_test.dart`

**Interfaces — Produces:**
- `class LocalDate implements Comparable<LocalDate>` — `final int year, month, day;` `LocalDate(y,m,d)`; `factory LocalDate.fromDateTime(DateTime local)`; `static LocalDate parse(String iso)` (`YYYY-MM-DD`, throws `FormatException`); `String toIso()`; `LocalDate addDays(int n)`; `int daysUntil(LocalDate other)`; value equality + `hashCode`. Implement day arithmetic via `DateTime.utc` so DST never skews it.
- `class Entry` — `final int? id; final DateTime loggedAtUtc; final LocalDate localDate; final int utcOffsetMinutes; final int amountMl;` `factory Entry.at(DateTime localDateTime, int amountMl, {int? id})` derives the other fields from `localDateTime` (`.toUtc()`, `.timeZoneOffset.inMinutes`); `DateTime get localTime` = `loggedAtUtc.add(Duration(minutes: utcOffsetMinutes))` as a wall-clock value for display; `copyWith`.
- `class GoalChange` — `final LocalDate effectiveDate; final int goalMl;`
- `class ReminderConfig` — `final bool enabled; final int intervalHours; final int startMinutes; final int endMinutes;` (minutes since midnight), defaults per Global Constraints.
- `class AppSettings` — `final VolumeUnit unit; final List<int> quickAddMl; final ReminderConfig reminders;` + `AppSettings.defaults()`, `copyWith`.
- `int goalForDay(LocalDate day, List<GoalChange> changes)` — `changes` non-empty, any order.
- `class DaySummary { final LocalDate date; final int totalMl; final int goalMl; bool get goalMet => totalMl >= goalMl; }`
- `List<DaySummary> dailySummaries(List<Entry> entries, List<GoalChange> goals, LocalDate from, LocalDate to)` — one per day inclusive, ascending, zero-total days included.

- [ ] **Step 1: Failing tests**

```dart
// local_date
expect(LocalDate(2026, 3, 8).addDays(1), LocalDate(2026, 3, 9)); // US DST day
expect(LocalDate(2026, 12, 31).addDays(1), LocalDate(2027, 1, 1));
expect(LocalDate(2026, 1, 1).daysUntil(LocalDate(2026, 3, 1)), 59);
expect(LocalDate.parse('2026-12-10').toIso(), '2026-12-10');
expect(() => LocalDate.parse('2026-13-01'), throwsFormatException);
// Entry.at keeps the day where it was logged
final e = Entry.at(DateTime(2026, 12, 10, 23, 30), 250);
expect(e.localDate, LocalDate(2026, 12, 10));
// goalForDay
final goals = [GoalChange(LocalDate(2026,12,5), 3000), GoalChange(LocalDate(2026,12,1), 2000)];
expect(goalForDay(LocalDate(2026,11,20), goals), 2000); // before first change → earliest
expect(goalForDay(LocalDate(2026,12,4), goals), 2000);
expect(goalForDay(LocalDate(2026,12,5), goals), 3000);
// dailySummaries
final s = dailySummaries([Entry.at(DateTime(2026,12,1,9), 1500), Entry.at(DateTime(2026,12,1,15), 600),
                          Entry.at(DateTime(2026,12,3,9), 500)], goals, LocalDate(2026,12,1), LocalDate(2026,12,3));
expect(s.map((d) => d.totalMl), [2100, 0, 500]);
expect(s.map((d) => d.goalMet), [true, false, false]);
```

Also: an `Entry` constructed directly with `localDate: LocalDate(2026,12,10)` and a `loggedAtUtc` that falls on Dec 11 in the test machine's zone still lands on Dec 10 in `dailySummaries` (proves stored date is used).
- [ ] **Step 2:** Run both test files — Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run — Expected: PASS.
- [ ] **Step 5: Commit** `feat: domain models, per-day goals, daily summaries`

---

### Task 4: Overall stats and streaks

**Files:** Create `lib/domain/stats.dart`; Test `test/domain/stats_test.dart`

**Interfaces — Consumes:** Task 3. **Produces:**
- `class OverallStats { final int totalMl; final int dailyAverageMl; final double goalMetFraction; final int currentStreak; final int bestStreak; final int daysTracked; static const empty; }`
- `OverallStats computeOverallStats(List<Entry> entries, List<GoalChange> goals, LocalDate today)`

Definitions (builder's calls, record in README "How stats work"):
- No entries → `OverallStats.empty` (all zero).
- Range = first entry's date … today. **Today counts only if its goal is already met, or if today is the only day**; otherwise range ends yesterday. `daysTracked` = days in range.
- `totalMl` = sum of all entries (always includes today).
- `dailyAverageMl` = (sum of entries in range) ÷ daysTracked, rounded.
- `goalMetFraction` = met days in range ÷ daysTracked.
- `currentStreak` = consecutive met days ending at the range end (today if met, else yesterday); 0 if that day isn't met.
- `bestStreak` = longest run of met days in range (≥ currentStreak).
- Entries dated after `today` (clock changed) are ignored for range/streaks but counted in `totalMl`.

- [ ] **Step 1: Failing tests** — `d(n)` = `LocalDate(2026,12,n)`, today = `d(10)`, `goals = [GoalChange(d(1), 2000)]` unless stated. Base fixture: one 2000 ml entry on each of d1, d3–d9 (none on d2), 500 ml on d10.

| test name | change to base | expected |
|---|---|---|
| `empty` | no entries | `OverallStats.empty` |
| `today not yet met excluded` | — | daysTracked 9, goalMetFraction 8/9, currentStreak 7, bestStreak 7, totalMl 16500, dailyAverageMl 1778 |
| `today met included` | +1500 on d10 | daysTracked 10, currentStreak 8, bestStreak 8, goalMetFraction 0.9 |
| `goal raised judges each day by its own goal` | goals += `GoalChange(d(8), 3000)` | d8, d9 not met → currentStreak 0, bestStreak 5 (d3–d7) |
| `only today, not met` | only 500 on d10 | daysTracked 1, dailyAverageMl 500, currentStreak 0 |
| `future-dated entry ignored for streaks` | +2000 on d12 | streak/range values as `today not yet met excluded`; totalMl 18500 |

- [ ] **Step 2:** Run — FAIL. **Step 3:** Implement. **Step 4:** Run — PASS.
- [ ] **Step 5: Commit** `feat: overall stats and streaks`

---

### Task 5: SQLite repository

**Files:** Create `lib/data/water_repository.dart`, `lib/data/sqlite_water_repository.dart`; Test `test/data/sqlite_water_repository_test.dart`
`flutter pub add sqflite path` ; `flutter pub add --dev sqflite_common_ffi`

**Interfaces — Produces:**

```dart
abstract class WaterRepository {
  Future<List<Entry>> allEntries();              // ascending by loggedAtUtc
  Future<Entry> addEntry(Entry e);               // returns with id
  Future<void> updateEntry(Entry e);             // id required
  Future<void> deleteEntry(int id);
  Future<List<GoalChange>> goalChanges();
  Future<void> setGoal(LocalDate effective, int goalMl);  // upsert by date
  Future<AppSettings> loadSettings();            // defaults if unset
  Future<void> saveSettings(AppSettings s);
  Future<void> replaceAll(List<Entry> entries, List<GoalChange> goals, AppSettings s); // one transaction
}
class SqliteWaterRepository implements WaterRepository {
  static Future<SqliteWaterRepository> open({String? path, DatabaseFactory? factory});
}
```

Schema v1: `entries(id INTEGER PK, logged_at_utc INTEGER ms, local_date TEXT, utc_offset_min INTEGER, amount_ml INTEGER)` with index on `local_date`; `goal_changes(effective_date TEXT PK, goal_ml INTEGER)`; `settings(key TEXT PK, value TEXT)` storing the settings as one JSON row (reuse the codec's settings JSON from Task 6 later is fine; `AppSettings.toJson()` / `AppSettings.fromJson(Map)` in `models.dart` — the backup codec reuses these, so use exactly the `settings` object shape from Task 6). Use `onCreate` with `version: 1` so later schema changes go through `onUpgrade`.

- [ ] **Step 1: Failing tests** using `sqfliteFfiInit(); databaseFactoryFfi` and `inMemoryDatabasePath`:
  - add → allEntries returns it with id and identical fields (incl. `localDate`, `utcOffsetMinutes`);
  - update/delete round-trip;
  - `setGoal` twice for same date keeps one row with latest value;
  - `loadSettings` on fresh DB == `AppSettings.defaults()`; save/load round-trip;
  - `replaceAll` swaps everything;
  - **`replaceAll` rollback:** pass a list containing an `Entry` whose `amountMl` violates a `CHECK(amount_ml > 0)` constraint → throws, and previous data is still all there.
- [ ] **Step 2:** `flutter test test/data` — FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: sqlite repository`

---

### Task 6: Backup codec

**Files:** Create `lib/backup/backup_codec.dart`; Test `test/backup/backup_codec_test.dart`

**Interfaces — Produces:**
- `class BackupData { final List<Entry> entries; final List<GoalChange> goals; final AppSettings settings; final DateTime exportedAtUtc; }`
- `Uint8List encodeBackup(BackupData d)` (UTF-8 JSON, pretty-printed)
- `BackupData decodeBackup(Uint8List bytes)` — throws `BackupFormatException(String userMessage)`
- `const int backupFormatVersion = 1;` `String backupFileName(DateTime now)` → `sippyphus-backup-2026-12-10.json`

Format v1 (exact keys):

```json
{"format":"sippyphus-backup","version":1,"exportedAt":"2026-12-10T17:00:00.000Z",
 "entries":[{"loggedAtUtc":"2026-12-10T17:00:00.000Z","localDate":"2026-12-10","utcOffsetMinutes":-480,"amountMl":250}],
 "goalChanges":[{"effectiveDate":"2026-12-01","goalMl":2500}],
 "settings":{"unit":"ml","quickAddMl":[250,500],
   "reminders":{"enabled":false,"intervalHours":2,"start":"08:00","end":"21:00"}}}
```

- [ ] **Step 1: Failing tests**
  - round-trip: `decodeBackup(encodeBackup(x))` equals `x` field-by-field;
  - error messages (exact copy):
    - non-UTF-8 / not JSON / JSON not an object / `format` missing or different → `"This file isn't a Sippyphus backup."`
    - `version` > 1 → `"This backup was made by a newer version of Sippyphus. Update the app and try again."`
    - missing/invalid fields, `amountMl <= 0`, empty `goalChanges`, bad dates → `"This backup file is damaged and can't be restored."`
  - Settings out of bounds in the file (e.g. 7 quick-add buttons) → damaged.
- [ ] **Step 2:** FAIL. **Step 3:** Implement; reuse `AppSettings.toJson/fromJson` from `models.dart` (single source of truth, also used by the repository), with bounds validation in `fromJson` throwing `FormatException`. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: backup file format`

---

### Task 7: Reminder planner (pure)

**Files:** Create `lib/reminders/reminder_planner.dart`; Test `test/reminders/reminder_planner_test.dart`

**Interfaces — Produces:**
- `class PlannedReminder { final int id; final DateTime firstFireLocal; final int minutesOfDay; }` — fires daily at `minutesOfDay`, first at `firstFireLocal`.
- `List<PlannedReminder> planReminders(ReminderConfig c, {required DateTime nowLocal, required bool goalMetToday})`

Rules: disabled → `[]`. Slots = start, start+interval, … while ≤ end; if end ≤ start or interval exceeds window → just `[start]`. Ids = `1000 + slotIndex`. For each slot: first fire is today at slot if slot is after `nowLocal` and `!goalMetToday`, else tomorrow at slot.

- [ ] **Step 1: Failing tests**
  - 08:00–21:00 every 2 h → minutes `[480, 600, 720, 840, 960, 1080, 1200]` (08…20; 22:00 > end);
  - 08:00–20:00 every 2 h → last slot is 1200 (slot equal to end is included);
  - now 13:00, goal not met → slots 14:00+ fire today, 08/10/12 tomorrow;
  - now 13:00, goal met → all fire tomorrow;
  - end 07:00 start 08:00 → exactly one slot at 08:00;
  - disabled → empty.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: reminder planning`

---

### Task 8: AppState

**Files:** Create `lib/state/app_state.dart`, `lib/reminders/reminder_scheduler.dart` (abstract only here), `test/fakes.dart`; Test `test/state/app_state_test.dart`

**Interfaces — Consumes:** Tasks 2–7. **Produces:**

```dart
abstract class ReminderScheduler {
  Future<bool> requestPermission();            // true if granted
  Future<void> apply(List<PlannedReminder> plan); // cancels previous, schedules plan
}
class AppState extends ChangeNotifier {
  AppState({required WaterRepository repo, required ReminderScheduler reminders, DateTime Function()? clock});
  Future<void> load();                 // first launch: if no goal changes, setGoal(today, 2500)
  Future<void> refresh();              // re-read clock (call on app resume); notifies if day changed
  LocalDate get today;
  List<Entry> get todayEntries;        // newest first
  int get todayTotalMl; int get todayGoalMl;
  AppSettings get settings;
  List<DaySummary> summaries(LocalDate from, LocalDate to);
  List<Entry> entriesOn(LocalDate day);
  OverallStats get stats;
  int get currentGoalMl;
  Future<Entry> addDrink(int amountMl, {DateTime? atLocal});  // ArgumentError if outside 1..5000
  Future<void> undo(Entry e);          // = delete
  Future<void> editEntry(Entry e, {int? amountMl, DateTime? atLocal});
  Future<void> deleteEntry(Entry e);
  Future<void> setGoal(int goalMl);    // effective today; ArgumentError outside 250..10000
  Future<void> updateSettings(AppSettings s);   // validates bounds, persists, reschedules
  Future<bool> setRemindersEnabled(bool on);    // on: requestPermission first; false if denied (stays off)
  Future<void> restore(BackupData d);  // repo.replaceAll, reload, reschedule
  BackupData exportData();
}
```

Every mutation persists, recomputes, reschedules reminders via `planReminders(... goalMetToday: todayTotal >= todayGoal)`, then `notifyListeners()`.

- [ ] **Step 1: Failing tests** with `FakeRepository` (in-memory) and `FakeScheduler` (records last plan, configurable permission result), clock fixed at 2026-12-10 13:00:
  - first `load` creates goal 2500 effective today;
  - `addDrink(250)` → todayTotal 250, entry persisted, scheduler got a new plan;
  - reaching the goal → latest plan has no reminder firing today;
  - `addDrink(0)` and `addDrink(5001)` throw, nothing persisted; `setGoal(100)` throws;
  - **midnight:** advance clock to 2026-12-11 00:05, `refresh()` → `today` is Dec 11, `todayTotalMl == 0`, listeners notified;
  - **edit across midnight:** entry at Dec 10 23:50 edited to Dec 11 00:10 → appears in `entriesOn(Dec 11)`, not Dec 10;
  - `setRemindersEnabled(true)` with permission denied → returns false, settings still disabled, plan empty;
  - `setGoal(3000)` today leaves yesterday judged at 2500 (`summaries`).
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: app state`

---

### Task 9: App shell + Today screen

**Files:** Create `lib/app.dart`, `lib/ui/today_screen.dart`, `lib/ui/widgets/progress_ring.dart`, `lib/ui/widgets/entry_tile.dart`, `lib/ui/widgets/amount_dialog.dart`; Modify `lib/main.dart`; Test `test/ui/today_screen_test.dart`

**Interfaces — Consumes:** `AppState`. **Produces:** `WaterApp(appState:)` widget; `showAmountDialog(BuildContext, {required VolumeUnit unit, int? initialMl, DateTime? initialTime, bool withTime}) → Future<({int ml, DateTime? time})?>` reused by Tasks 10 and 12.

UI: Material 3, light/dark following system, a blue seed color (builder free on visuals). Bottom `NavigationBar`: Today / History / Stats / Settings. Today: ring with `formatVolume(total)` / `formatVolume(goal)` and percent; one `FilledButton` per quick-add amount + "Custom"; list of today's entries (time `HH:mm` per device 24h setting via `MaterialLocalizations`, amount, delete icon, tap = edit dialog). After adding: SnackBar "Added 250 ml" with **Undo**. `main.dart` wires `SqliteWaterRepository`, a no-op scheduler for now, `AppState.load()`, and calls `refresh()` on `AppLifecycleState.resumed`.

- [ ] **Step 1: Failing widget tests** (fake repo/scheduler):
  - shows `0 ml / 2.5 L`; tap "250 ml" → shows `250 ml / 2.5 L` and an Undo snackbar; tap Undo → back to `0 ml`;
  - Custom → type "abc" → inline error "Enter an amount between 1 ml and 5 L", dialog stays open, nothing added;
  - delete icon removes an entry.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS; also `flutter analyze` clean.
- [ ] **Step 5: Commit** `feat: today screen`

---

### Task 10: History + day detail

**Files:** Create `lib/ui/history_screen.dart`, `lib/ui/day_detail_screen.dart`; Test `test/ui/history_screen_test.dart`
`flutter pub add fl_chart`

History: bar chart of the last 7 days (toggle 7 / 30 days), goal as a horizontal line per bar's own goal (or met bars highlighted); below, a list of days newest-first back to the first entry, each `Wed 10 Dec — 1.25 L / 2.5 L` with a check icon when met. Tap → `DayDetailScreen(date)`: that day's entries with edit/delete and an "Add drink" button that uses `showAmountDialog(withTime: true)` defaulting the time to 12:00 on that date.

- [ ] **Step 1: Failing widget tests:** with entries on Dec 8 and Dec 10, list shows both days plus Dec 9 at 0; met day shows check icon; in day detail for Dec 8, adding 500 ml updates that day's total and not today's.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: history and day detail`

---

### Task 11: Stats screen

**Files:** Create `lib/ui/stats_screen.dart`; Test `test/ui/stats_screen_test.dart`

Cards: Total (`formatVolume`), Daily average, Goal met (`NN%`, rounded), Current streak (`N days`, `1 day`), Best streak. Empty state: "Log your first drink to see stats."

- [ ] **Step 1: Failing widget tests:** empty state text; with the Task 4 "today met" fixture shows `80%`-style values matching `computeOverallStats` and `8 days` / `1 day` pluralisation.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5: Commit** `feat: stats screen`

---

### Task 12: Settings, backup files, real reminders

**Files:** Create `lib/ui/settings_screen.dart`, `lib/backup/backup_files.dart`, implement `LocalNotificationsScheduler` in `lib/reminders/reminder_scheduler.dart`; Modify `lib/main.dart`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle(.kts)` (core library desugaring if the plugin's current README requires it); Test `test/ui/settings_screen_test.dart`
`flutter pub add flutter_local_notifications timezone flutter_timezone file_picker`

**Interfaces:**
```dart
abstract class BackupFiles {
  Future<bool> save(Uint8List bytes, String fileName);  // false if cancelled
  Future<Uint8List?> pick();                            // null if cancelled
}
class FilePickerBackupFiles implements BackupFiles {}    // FilePicker.saveFile(..., mimeType: 'application/json') / FilePicker.pickFiles()
class LocalNotificationsScheduler implements ReminderScheduler {
  static Future<LocalNotificationsScheduler> init();     // tz.initializeTimeZones + FlutterTimezone local zone, plugin.initialize, channel "reminders"
}
```
`apply`: `cancelAll()` then per `PlannedReminder` → `zonedSchedule(id:, scheduledDate: TZDateTime.from(firstFireLocal, tz.local), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, matchDateTimeComponents: DateTimeComponents.time, title: 'Time for some water', body: '<remaining> to go today')` — body computed at schedule time is stale later, so use a static body: `"Tap + to log a drink."`. `requestPermission`: `resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission()`.
Manifest: `RECEIVE_BOOT_COMPLETED` permission, `POST_NOTIFICATIONS`, and the two plugin receivers (`ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver` with BOOT_COMPLETED / MY_PACKAGE_REPLACED / QUICKBOOT_POWERON). **No** exact-alarm permission. Inject `BackupFiles` into `SettingsScreen`.

Settings screen: Daily goal (dialog, in current unit), Units (ml / fl oz), Quick-add buttons (edit list 1–4), Reminders switch + interval (1–6 h) + start/end time pickers (disabled when off; snackbar "Notifications are blocked — allow them in Android settings" if permission denied), Export backup, Import backup (confirm dialog: "Replace all data with this backup? Your current data will be lost." → on `BackupFormatException` show its message in a dialog), About (version, "GPL-3.0", source URL `https://github.com/paymonr/sippyphus` as a const in `lib/app.dart`).

- [ ] **Step 1: Failing widget tests** (fake `BackupFiles`, fake scheduler):
  - Export → `BackupFiles.save` called with bytes that `decodeBackup` accepts and filename `sippyphus-backup-2026-12-10.json`;
  - Import valid bytes → confirm → data replaced; Cancel → unchanged;
  - Import garbage → error dialog `"This file isn't a Sippyphus backup."`, data unchanged;
  - Reminders switch with permission denied → switch stays off, snackbar shown;
  - change unit to fl oz → Today shows `fl oz`.
  - `test/manifest_test.dart`: add assertions — contains `RECEIVE_BOOT_COMPLETED` and `ScheduledNotificationBootReceiver`; does **not** contain `SCHEDULE_EXACT_ALARM`, `USE_EXACT_ALARM`, `INTERNET`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement; wire real `LocalNotificationsScheduler` and `FilePickerBackupFiles` in `main.dart`. **Step 4:** PASS; `flutter analyze` clean; `flutter build apk --debug` succeeds.
- [ ] **Step 5: Commit** `feat: settings, backup export/import, reminders`

---

### Task 13: GitHub self-updater

**Files:** Create `lib/update/version.dart`, `lib/update/release_info.dart`, `lib/update/update_checker.dart`, `lib/update/update_installer.dart`, `lib/ui/update_prompt.dart`; Modify `lib/state/app_state.dart` (or a separate `UpdateController` ChangeNotifier — builder's call), `lib/ui/settings_screen.dart`, `lib/domain/models.dart` (`AppSettings.autoUpdateCheck`, default true; `lastUpdateCheckUtc` stored in the settings table but **not** in backups), `android/app/src/main/AndroidManifest.xml`, `test/manifest_test.dart`; Tests under `test/update/`.
Check current docs (Context7) for the chosen packages before use: `http`, `package_info_plus`, and an open-source APK install plugin (`ota_update`, or `open_filex` with a FileProvider). Confirm none pulls Play Services.

**Interfaces — Produces:**
- `class AppVersion implements Comparable<AppVersion>` — `static AppVersion? tryParse(String)` accepts `1.2.3` and `v1.2.3`, rejects anything else (pre-release tags → null, so they're ignored).
- `class ReleaseInfo { final AppVersion version; final String notes; final Uri apkUrl; final String? sha256; }`
- `ReleaseInfo? parseLatestRelease(Map<String, dynamic> json)` — from GitHub `GET /repos/paymonr/sippyphus/releases/latest`: `tag_name`, `body`, `draft`/`prerelease` (skip if true), asset whose `name` == `sippyphus-v<version>.apk` → `browser_download_url`; `sha256` from a body line matching `^sha256:\s*([0-9a-f]{64})$` (case-insensitive, multiline). Null if anything required is missing.
- `class UpdateChecker { UpdateChecker({required http.Client client, required AppVersion current}); Future<ReleaseInfo?> check(); }` — returns the release only if newer; sends `User-Agent: Sippyphus/<current>` and `Accept: application/vnd.github+json`; throws `UpdateCheckException` on network/HTTP errors (non-200, incl. 403 rate limit).
- `bool shouldAutoCheck({required bool enabled, required DateTime? lastCheckUtc, required DateTime nowUtc})` — enabled and (never checked or ≥ 24 h ago).
- `abstract class UpdateInstaller { Future<void> downloadAndInstall(ReleaseInfo r, {void Function(double)? onProgress}); }` — real impl downloads to app cache, verifies SHA-256 if present (mismatch → `UpdateInstallException('The download was corrupted. Try again later.')`, file deleted), then launches the system installer.

Behaviour: on `load()` and on resume, if `shouldAutoCheck` → check in the background, store `lastUpdateCheckUtc` on success, swallow errors. Newer release → dialog `"Sippyphus X.Y.Z is available"` with notes, **Update** / **Later**; "Later" suppresses the prompt for that version until next app start. Settings: switch "Check for updates automatically", button "Check for updates" (shows "You're up to date (X.Y.Z)" / "Couldn't check for updates. Try again later." / the dialog), and current version in About.

- [ ] **Step 1: Failing tests**
  - `version_test`: `tryParse('v1.2.3') > tryParse('1.2.2')`; `1.10.0 > 1.9.9`; `tryParse('1.2')`, `tryParse('v1.2.3-beta')`, `tryParse('abc')` → null.
  - `release_info_test` with JSON fixtures in `test/update/fixtures/`: normal release → fields; missing asset → null; prerelease → null; `sha256:` line parsed; no sha line → `sha256 == null`.
  - `update_checker_test` with `http/testing.dart` `MockClient`: newer → ReleaseInfo; same/older → null; 403 → throws `UpdateCheckException`; request has the User-Agent header and hits exactly `https://api.github.com/repos/paymonr/sippyphus/releases/latest`.
  - `shouldAutoCheck`: disabled → false; null last → true; 23 h → false; 24 h → true.
  - Widget test (fake checker/installer): manual check with newer release shows dialog; "Later" closes it; up-to-date shows snackbar; auto-check failure shows nothing.
  - `manifest_test`: now expects `INTERNET` and `REQUEST_INSTALL_PACKAGES` present; still no exact-alarm permissions.
  - A test that greps `lib/` and fails if `package:http` is imported outside `lib/update/`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement (manifest: permissions + FileProvider if the install plugin needs it). **Step 4:** PASS; `flutter analyze` clean.
- [ ] **Step 5: Commit** `feat: self-update from GitHub releases`

---

### Task 14: Release build, audits, on-device check, README

**Files:** Modify `android/app/build.gradle(.kts)` (release signingConfig from `android/key.properties`), `README.md`; Create app icon (simple water drop, `flutter_launcher_icons` as **dev** dependency or hand-made adaptive icon)

Config/release steps (TDD exception: release config and live device operations).

- [ ] **Step 1:** Generate signing key with `keytool` into `~/.android-keys/sippyphus-release.jks` (outside the repo); `android/key.properties` (gitignored) points to it. Tell the owner where it is and that losing it means users can't upgrade.
- [ ] **Step 2: Dependency audit.** `cd android && ./gradlew app:dependencies --configuration releaseRuntimeClasspath | grep -iE 'gms|firebase|play-services|crashlytics|analytics'` — Expected: no output. `flutter pub deps --style=compact` reviewed; each direct dependency's license noted in README.
- [ ] **Step 3: Permission audit.** `flutter build apk --release` then `$ANDROID_HOME/build-tools/<v>/aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` — Expected: only INTERNET, REQUEST_INSTALL_PACKAGES, POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED (+ VIBRATE / WAKE_LOCK / plugin-internal permissions if added; list any extra for the owner).
- [ ] **Step 4: Full test run.** `flutter test` — Expected: all pass. `flutter analyze` — no issues.
- [ ] **Step 5: On device.** Owner enables Developer options → Wireless debugging on the Pixel; `adb pair <ip:port>` (code) then `adb connect <ip:port>`; `adb install -r build/app/outputs/flutter-apk/app-release.apk`. Manual checklist with the owner: add/undo/edit/delete; history past-day add; stats; reminders (set interval 1 h with window covering now+1h, confirm a notification arrives, reboot, confirm still scheduled via `adb shell dumpsys alarm | grep sippyphus`); export to Drive via picker; import it back; airplane mode changes nothing except the update check.
- [ ] **Step 6: README:** what it is, privacy statement (no tracking; the only network request is the GitHub update check, which can be turned off; data stays on device; backups are plain JSON you control), how to release (bump version, build, `sha256sum`, `gh release create vX.Y.Z sippyphus-vX.Y.Z.apk --notes '...\nsha256: <hash>'`), how stats/streaks are computed, build instructions (toolchain, `flutter build apk --release`, signing), install instructions, license.
- [ ] **Step 7: Commit** `chore: release signing, icon, README`; push to `origin`.
- [ ] **Step 8: Publish v1.0.0** as a GitHub Release (owner approved) with `sippyphus-v1.0.0.apk` and its `sha256:` line; install it on the phone.
- [ ] **Step 9: Prove the updater:** bump to 1.0.1 (e.g. a small README/About text change), publish the v1.0.1 Release the same way; on the phone, Settings → Check for updates → Update → confirm install → About shows 1.0.1 and all data is still there.
