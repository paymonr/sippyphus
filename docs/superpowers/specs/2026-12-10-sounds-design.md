# Sounds (v1.1.0): design

Approved by the owner on 2026-12-10 in conversation. This is a small change, so it is a short design.

## Intent

The owner wants to hear the sounds from the redesign mockup on their phone now, before any redesign ships. v1.1.0 adds sounds and nothing else: the look stays as it is.

## What the owner decided

- **The six sounds, in alphabetical order:** Bloop, Drip, Glug, Gulp, Plip, Pop.
  - Bloop, Drip, Gulp and Plip are the mockup's synthesised sounds.
  - Glug is Gemini's "cooler glug" and Pop is Gemini's "bubble pop", renamed.
  - No other sound from the mockup or from Gemini goes in.
- **Any sound can be used for anything.** The drink sound and the reminder sound are each picked from the same six.
- **Release:** build it and publish it as v1.1.0 through the in-app updater.

## Behaviour (my calls, told to the owner)

- **Settings → Sounds** has two rows:
  - **Drink sound:** Off, then the six. The default is Plip.
  - **Reminder sound:** Phone default, then the six. The default is Phone default, which is today's behaviour.
- **Picker:** each row opens a list with one radio option per choice and a play button on every sound. Picking a sound also plays it.
- **When the drink sound plays:** after a drink is logged, from quick add or a custom amount. Undo, edit and delete are silent.
- **Silent mode:** the drink sound follows the phone's silent and vibrate modes; reminders follow the notification channel.
- **Android reminder channels:** a channel's sound is fixed once it is created.
  - Phone default keeps the existing `reminders` channel.
  - Each sound gets its own channel, `reminders_<sound>`, which uses a raw resource.
  - When the reminder sound changes, the other reminder channels are deleted, so only the one in use is listed in Android settings.
- **Storage and backups:** settings JSON gains `drinkSound` (`off` or a sound name) and `reminderSound` (`default` or a sound name).
  - A missing or unknown value falls back to the default, so older backups and backups from newer versions still restore.
  - No database migration is needed, because settings are stored as JSON.

## How it is made

- **Generated sound files:**
  - A Dart generator in `tool/` synthesises all six sounds from fixed seeds into 44.1 kHz, 16-bit mono WAV files with a -3 dBFS peak and click-free fades.
  - It writes each sound twice: as a Flutter asset (`assets/sounds/<name>.wav`) for in-app playback, and as an Android raw resource (`android/app/src/main/res/raw/<name>.wav`) for notifications.
  - A `keep.xml` file stops the release build from stripping the raw resources.
  - The WAV files are generated files and are committed.
  - A test checks that the committed files match the generator's output.
- **Playback:**
  - Uses `audioplayers`, an MIT-licensed library with no network use, behind a `SoundPlayer` interface.
  - `AppState` takes a `SoundPlayer` the same way it takes the reminder scheduler, and tests use a fake.
- **Networking:** it stays confined to `lib/update/`, and the existing network-isolation test still passes.

## Non-goals

- No visual redesign, water effects or new screens.
- No iOS notification sounds.
- No other sounds.
