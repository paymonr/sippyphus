# Sippyphus — Design

Name: **Sippyphus** — drinking water is a never-ending task.

Date: 2026-12-10
Status: Approved 2026-12-10; self-update section added 2026-12-10, awaiting approval

## Intent and why

A personal water-drinking tracker for Android (iOS later from the same codebase).
The owner is building their own instead of using an existing app because they want
**no tracking** and **fully open source**. Every decision below is judged against that.

## Goals

- Log water intake quickly (one tap for common amounts).
- See today's progress against a daily goal.
- See history (per day / per week) and overall stats.
- Get local reminders to drink.
- Back up and restore all data as a local file the user controls.
- Source code public on GitHub; installable via APK from GitHub Releases.

## Non-goals (v1)

- Accounts, sign-in, cloud sync, any server.
- Built-in Google Drive integration (user moves the backup file themselves).
- Wear OS / smartwatch, Health Connect / HealthKit integration.
- Google Play or F-Droid publishing (F-Droid may come later; don't block it).
- iOS build (but don't block it: no Android-only code in shared logic without an abstraction).

## Anti-goals (failure even if it works)

- Any network access other than the update check below. The only hosts the app may contact are
  GitHub's (`api.github.com` for the release info, and the release asset download URL it returns).
- Any analytics, crash reporting, ads, Firebase, or Google Play Services dependency.
- Any proprietary / closed-source dependency (would block F-Droid later).
- Data leaving the phone without an explicit user action (export). The update check sends nothing
  but a standard HTTPS request (GitHub sees the IP address and a generic `Sippyphus/<version>` User-Agent).

## Constraints

- Framework: **Flutter** (Dart). Chosen by the owner.
- License: **GPL-3.0-or-later** (keeps forks open; common for F-Droid privacy apps).
- Source: public repo `github.com/paymonr/sippyphus`. Application id `io.github.paymonr.sippyphus`.
- All dependencies must be open source and must not pull Play Services transitively.
  Check `flutter pub deps` / the Android dependency tree when adding packages.
- Target device: owner's Google Pixel phone (stock, current Android). No OEM battery-killer
  workarounds needed for v1. Builder's call: minSdk can stay at Flutter's default.
- Device testing via **wireless adb** (Android wireless debugging) from WSL2. Builder's call;
  owner didn't object. Fallback: hand over APK files.
- Dev machine (WSL2 Linux) currently has no Flutter SDK, Android SDK, or Java:
  setup is part of the work. Builds happen locally, not on a cloud build service.
- Release APKs signed with a locally kept key (never committed).

## Approaches considered

1. **Flutter — picked.** One codebase for Android and iOS; no proprietary deps by
   default; F-Droid accepts Flutter apps; mature OSS packages for SQLite, notifications,
   charts. Cost: Dart, and a ~3 GB toolchain install.
2. **React Native / Expo.** Reuses installed Node, but the default workflow builds on
   Expo's cloud and its modules need stripping to be tracking-free; harder for F-Droid.
3. **Native Kotlin / Compose.** Best Android fit, easiest F-Droid, but Android-only —
   iOS would be a rewrite or a less mature Kotlin Multiplatform effort.

A PWA was dismissed: Android limits its reminder notifications.

## Features (v1)

### Today screen
- Progress toward daily goal (e.g. `1.25 / 2.5 L`, ring or bar, percent).
- Quick-add buttons, default 250 ml and 500 ml, editable in settings; plus custom amount.
- List of today's entries (time + amount); delete an entry; edit amount/time.
- Undo immediately after adding (snackbar).

### History
- Per-day totals for recent days/weeks, as a chart and a list; goal-met days marked.
- Tap a day to see / edit / delete its entries (including adding a forgotten drink to a past day).

### Overall stats
- All-time total volume.
- Daily average (over days since first entry).
- Percentage of days goal was met.
- Current streak and best streak (consecutive days meeting the goal).

### Settings
- Daily goal.
- Units: ml or fl oz (storage is always ml; units are display only).
  **Builder's call:** fl oz means US fl oz (29.5735 ml); values typed in oz are rounded to whole ml.
- Quick-add amounts.
- Reminders: on/off, interval (every N hours), active window (wake/sleep times).
- Export backup / Import backup.
- About: version, license, link to source.

### Reminders
- Local notifications only, scheduled on device.
- Fire every N hours within the active window.
- **Builder's call:** don't send reminders once today's goal is met, if the
  notifications library allows that cleanly; otherwise a plain schedule is acceptable for v1.
- Must survive reboot. Use inexact alarms (no `SCHEDULE_EXACT_ALARM` needed —
  a few minutes' drift is fine for a drink reminder).
- Request notification permission (Android 13+) when the user turns reminders on,
  not at first launch.

### Self-update from GitHub (owner decision, 2026-12-10)
The owner chose a built-in updater over Obtainium, accepting the trade-offs: the app needs
`INTERNET` and `REQUEST_INSTALL_PACKAGES`, GitHub sees each check, and F-Droid would flag or reject
a self-updating build.
- Source of truth: GitHub Releases of `paymonr/sippyphus`, tag `vX.Y.Z`, one asset
  `sippyphus-vX.Y.Z.apk` signed with the release key.
- Check: at most once per 24 h on app start/resume, plus a manual "Check for updates" button in
  Settings. Setting "Check for updates automatically" — **on by default** (the owner asked for
  auto-updating); turning it off means the app makes no network requests unless the button is tapped.
- If a newer version exists: a non-blocking banner/dialog "Sippyphus X.Y.Z is available" with release
  notes and **Update** / **Later**. Update downloads the APK and hands it to Android's installer;
  Android asks the user to confirm (sideloaded apps cannot install silently) and, the first time,
  to allow "Install unknown apps" for Sippyphus.
- Integrity: Android refuses an update not signed with the same key, which is the main protection.
  Builder's call: also verify the APK's SHA-256 against a `sha256:` line in the release notes.
- Failures (offline, rate-limited, no asset) are silent for automatic checks and shown as a
  short message for manual checks. User data is untouched by updates.
- Builder's call: no build flavors yet. Keep updater code isolated (`lib/update/`) so an F-Droid
  build without it can be added later as a flavor.

### Backup
- Export writes one JSON file via the system file picker (Storage Access Framework),
  so the user can choose a local folder, Google Drive, Nextcloud, etc. The app has no
  Google code.
- File contains a format version, export timestamp, all entries, and settings.
- Import reads such a file and **replaces** all current data, after a confirmation
  dialog. (Builder's call: replace rather than merge — simpler and predictable.)
- Reject files with an unknown/newer format version with a clear message.

## Data model

- `Entry`: id, timestamp (local date-time, stored with UTC offset), amount_ml (int).
- `GoalChange`: effective_date (local date), goal_ml. Each day is judged against the goal
  in effect on that day (latest change on or before it), so changing the goal never rewrites
  past results or breaks streaks. Owner decision. Included in the backup file.
- `Settings`: current goal (= latest GoalChange), unit, quick_add_amounts_ml, reminder config.
- A "day" is the user's local calendar day (midnight to midnight).
  **Builder's call:** a drink belongs to the local calendar day *where and when it was logged*
  (bucket by the stored local date, not by re-projecting into the phone's current time zone),
  so travel never moves past drinks between days or retroactively changes streaks.
- Storage: local SQLite. Builder picks the package (e.g. `sqflite` or `drift`).

## Left to the builder

- State management approach, package choices (within the constraints above),
  chart library, visual design, app name and icon, folder structure.
- Test strategy: the owner requires test-driven development. Core logic (stats,
  streaks, day bucketing, unit conversion, backup serialize/parse/version check)
  must be unit tested; widget tests for main screens.

## Done means

- A signed release APK that installs and runs on the owner's Android phone.
- Manifest permissions limited to: INTERNET, REQUEST_INSTALL_PACKAGES, POST_NOTIFICATIONS,
  RECEIVE_BOOT_COMPLETED (+ plugin-required VIBRATE/WAKE_LOCK); dependency tree has no Play Services.
- v1.0.0 published as a GitHub Release; installing a later v1.0.1 through the in-app updater works.
- Public-ready repo with README (build instructions, privacy statement) and LICENSE.
