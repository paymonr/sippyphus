# Sippyphus

*Drinking water is a never-ending task.*

A private, open-source water tracker for Android (iOS later), built with Flutter.

<img src="assets/icon/icon.png" width="96" alt="Sippyphus icon: a figure pushing a glass of water up a hill">

## Features

- **Four looks**: Deep, Hill, Flask and Pool, each with its own scene, colours, fonts and charts. Each comes **light or dark**, or follows your phone.
- **Water that moves**: pick what happens when you log a drink (Tide, Ripple, Bubbles, Splash or Still), and how many tiny swimmers and floaters (0 to 8 each) keep you company. With your phone's *Remove animations* setting on, everything holds still.
- **String lights** along the top of the screen, Colourful or Warm yellow (or Off): they glow in dark mode; in light mode the bulbs are off.
- **One-tap logging** with up to four quick-add buttons (amounts are yours to set) plus custom amounts at the time you actually drank them; undo, edit or delete any drink.
- **Daily goal** in ml or US fl oz. Changing your goal never rewrites the past: each day is judged against the goal you had that day.
- **History** chart (7 or 30 days) drawn in your look's style, with your daily average and how often you met your goal, and a day-by-day list; add a drink you forgot to log yesterday.
- **Stats**: current and best streak, all-time total, daily average (and over the last 30 days), percentage of days you hit your goal, best day, days tracked and drinks logged.
- **Reminders** every few hours inside a window you choose. They stop for the day once you hit your goal.
- **Sounds**: Bloop, Drip, Glug, Gulp, Plip or Pop when you log a drink and for reminders, picked separately in *Settings → Sounds*. The drink sound follows your phone's silent mode. All six, and the short chime when a drink reaches the day's goal (`assets/sounds/party.wav`, silent when the drink sound is off), are synthesised by `tool/make_sounds.dart`, so they are as open as the code.
- **Backups** saved wherever you like through Android's file picker (a folder, Google Drive, Nextcloud...). A backup is readable JSON, gzip-compressed to about 30 KB for two years of drinks: unzip the `.json.gz` to read it. Restore also accepts the plain `.json` backups older versions saved, and replaces all data after confirming.
- **Updates itself** from this repo's GitHub Releases.

## Privacy

- No accounts, ads, analytics, crash reporting, Firebase or Google Play Services.
- Your data lives only in a database on your phone. Nothing leaves it unless you export a backup.
- The **only** network request the app ever makes is the update check: once a day at most, it asks
  `api.github.com` for this repo's latest release, and downloads the APK from GitHub if you tap **Update**.
  GitHub sees your IP address and a `Sippyphus/<version>` user agent; nothing else is sent.
  Turn off *Settings → Check for updates automatically* and the app makes no network requests at all
  unless you tap *Check for updates*.
- Permissions: notifications (reminders), run at startup (re-arm reminders after a reboot),
  internet and install apps (the updater). Unused permissions declared by libraries are stripped
  (see `android/app/src/main/AndroidManifest.xml`; `test/manifest_test.dart` guards this).

## How stats work

- A drink belongs to the calendar day where and when you logged it; travelling never moves it.
- Today only counts toward average, goal percentage and streaks once you've hit today's goal
  (so an unfinished day doesn't drag your numbers down at 9am).
- The current streak counts consecutive goal days ending today (if met) or yesterday.

## Install

Download `sippyphus-vX.Y.Z.apk` from [Releases](https://github.com/paymonr/sippyphus/releases),
open it and allow your browser/file manager to install apps. Later updates arrive in the app.

## Build

Requirements: Flutter (stable), JDK 17, Android SDK (platform 37).

```sh
flutter test
flutter build apk --release --target-platform android-arm,android-arm64
```

Without `android/key.properties` the release build is signed with debug keys, which is fine for
trying it out but can't update an installed official build.

## Releasing (maintainer)

1. Bump `version:` in `pubspec.yaml` (e.g. `1.0.1+2`) and commit.
2. `tool/release.sh "What changed"` — runs the tests, builds and signs the APK, tags the commit,
   and creates a GitHub Release with `sippyphus-vX.Y.Z.apk` and a `sha256:` line the in-app
   updater verifies. The release stays a draft until the APK has uploaded, so the app never
   sees a release without one. If it fails partway, fix the cause and run it again: it reuses
   the tag and replaces the leftover draft.

The release key lives outside the repo (`~/.android-keys/`). **Keep a backup of it**: without it,
no future version can be installed over an existing one.

## Dependencies

All open source: `sqflite` (BSD-2), `flutter_local_notifications` (BSD), `timezone` (BSD),
`flutter_timezone` (Apache-2.0), `file_picker` (MIT), `material_ui` (BSD),
`http` (BSD), `package_info_plus` (BSD), `ota_update` (MIT), `path` (BSD), `audioplayers` (MIT), `archive` (MIT).

Fonts, bundled in `assets/fonts/` with their licences and listed in the app's licence page:
Inter, Space Grotesk, Fraunces, Plus Jakarta Sans and Bricolage Grotesque, all under the
SIL Open Font License 1.1.

## License

[GNU GPL v3.0 or later](LICENSE).
