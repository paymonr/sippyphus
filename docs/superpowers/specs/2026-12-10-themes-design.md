# Themes (v2.0.0): design

Written 2026-12-10 from the owner's decisions in conversation. This is a project-sized change; it replaces the app's look.

## Intent

The owner designed four looks with me and Gemini in a mockup canvas, iterated on them for a day, and now wants them in the app: "Let's go live with the Gemini versions of all this." The app should feel like a small, playful world built around the Sisyphus joke (the boulder rolls back at midnight). It stays what it is today: offline, open source, no tracking, no accounts.

The visual source of truth is the set of mockup screens copied into `docs/design/themes/` (HTML; open in a browser). Every `Gem*.dc.html` file there is a screen of the look and mode its name gives:

| Look | Light screens | Dark screens |
|---|---|---|
| Deep water | `GemLightDeep{Today,History,Stats,Sounds}` | `GemDeep{Today,History,Stats,Sounds}` |
| The Hill | `GemHill{Today,History}` | `GemDarkHill{Today,History}` |
| Clear day | `GemClear{Today,History}` | `GemDarkClear{Today,History}` |
| Pool | `GemPool{Today,History}` | `GemDarkPool{Today,History}` |

The live canvas (owner-only) is https://claude.ai/artifact/92hfJGmj6Dk4yHNq1BF5Vc; its switcher shows each screen with effects, people and lights working.

## What the owner decided

- **Gemini's four looks become the app's themes:** Deep water, The Hill, Clear day, Pool. Each has a light and a dark mode.
- **No Classic theme.** The current plain Material look goes away.
- **One release** with everything below (owner chose this over two releases).
- **Water effects** when a drink is logged: Tide, Ripple, Bubbles, Splash, Still (as in the mockups, including the improved versions the owner approved).
- **People in the water:** swimmers doing laps along the waterline and floaters (people in rubber rings, on lounger floats, and kids in arm floaties).
  - The owner chooses how many swimmers and how many floaters (0 to 8 each) in settings.
  - Every person gets a random combination of colours.
  - Floaters drift in random directions, facing the way they move, and are always slower than swimmers.
- **String lights** along the top of the screen: Colourful or Warm yellow, or Off.
  - In dark mode the bulbs glow and twinkle.
  - In light mode the strand is still there but the bulbs are off (pale glass, no glow). The owner was explicit: the lights still exist in light mode, they're just off.
  - Off removes the strand in both modes.
- **The custom drink time** (branch `custom-drink-time`, commit e34fda8: a custom amount can be logged at an earlier time today) ships in this release. The `themes` branch starts from it.
- **Sounds stay the app's six** (Bloop, Drip, Glug, Gulp, Plip, Pop). The mockups' sound lists (Pour, Splash, Droplet chime…) are placeholders and do not ship.
- **Release as v2.0.0,** published through `tool/release.sh` and the in-app updater as soon as the tests and analysis pass. The owner chose not to try a build on their phone first.

## Goals

1. Every screen of the app is drawn in the chosen look and mode: Today, History, Day detail, Stats, Settings and its sub-screens, the amount dialog (with the custom time), snackbars, and the update prompt.
2. Each look's Today has its own scene, as in the mockups:
   - **Deep water:** a rounded tank that fills, with 25/50/75% marks and two moving wave layers.
   - **The Hill:** the boulder on a hill whose path is today's progress to the 2,500 ml flag, with water along the bottom. At night the sun is a moon.
   - **Clear day:** a round glass flask that fills, with the percentage on a pill inside it.
   - **Pool:** the whole screen is a pool whose water level is today's progress, with 0.5 L / 1.0 L / 1.5 L / 2.0 L marks and cards floating on it.
3. Each look's History chart is its own, as in the mockups: Deep bars, Hill peaks with flags, Clear bars with striped short days, Pool tubes with goal badges. The 7-day / 30-day switch stays.
4. Stats is Gemini's Deep water Stats (streak card, tiles, quote) drawn in each look's colours and fonts. Settings follows the mockup's card style per look.

### Stats and History figures (my calls)

All computed from stored entries and goals, with tests:
- **Stats streak card:** current streak, with best streak in the chip.
- **Stats tiles:** Total (with "About N bottles", counting 500 ml bottles, rounded), Daily average (with "Last 30 days: X"), Goal met (percentage of tracked days, with "N of M days" and a bar), Best day (the largest daily total and its date), Days tracked (with "Since <first day>"), Drinks logged (with "Most often <amount>", the most frequent drink size; ties go to the larger).
- **Stats quote:** one fixed line, "One must imagine Sisyphus hydrated." / "Not quite Camus".
- **History header:** the daily average and "Goal met N of M days" over the days shown (7 or 30), counting only days up to today.
- Every figure uses the user's unit.
5. The water effects, people and string lights work as in the canvas on every look.

## Non-goals

- My own (non-Gemini) mockup versions.
- New kinds of data. Everything shown is computed from what the app already stores (entries and goals); screens that the mockups fill with sample data show real numbers instead. A few new figures are computed from those (see Stats and History below).
- iOS-specific work.
- Changing how reminders, backups, updates or sounds behave.

## Anti-goals (would make this a failure even if it works)

- Any network access outside `lib/update/`. Fonts are bundled, never fetched. The existing network-isolation test must stay green.
- Losing functionality the app has today: every current setting and action must still be reachable (goal, units, quick-add buttons 1–4, reminders, sounds, backup, restore, updates, about, editing and deleting entries, undo).
- Draining the battery or stuttering: animation must stop when the app is in the background, and stay smooth on a Pixel.
- Ignoring the phone's "remove animations" accessibility setting.

## Constraints

- Flutter 3.50.2 with `material_ui` (not `material.dart`); `source .superpowers/env.sh` before any command.
- Test-driven: every code change starts with a failing test (owner's rule). The fonts and copied mockups are assets/docs.
- Licence GPL-3.0-or-later; any bundled font must be compatible (the five below are SIL OFL 1.1) and its licence shown in the app's licence page.
- Settings are stored as JSON; backups must stay compatible both ways: an older backup restores (missing keys → defaults), and unknown values fall back to defaults.
- Do not run `dart format` on whole files (the project isn't formatted with it).

## Approaches considered

- **A. One set of screens, styled from a theme description plus per-look scene widgets (chosen).** A `SipTheme` (look × mode) supplies colours, fonts, shapes and which Today scene and History chart to draw. Screens are written once; only the Today scene and History chart have a widget per look. Least code to keep working; adding a look later is contained.
- **B. A separate set of screens per look.** Closest to the mockups, but four copies of every screen and every behaviour to test and keep in step.
- **C. Render the HTML mockups in a WebView.** Rejected: brings a web engine into an offline app, feels unlike a phone app, and the mockups are not wired to real data.

## Behaviour (my calls, for the owner to check)

### Appearance settings

Settings gains an **Appearance** group, and the sounds move to a **Sound & effects** sub-screen as in the mockup:

- **Theme:** Deep water (default), The Hill, Clear day, Pool. Each choice shows a small preview swatch.
- **Light or dark:** Follow phone (default), Light, Dark.
- **Sound & effects** (sub-screen, layout from `GemDeepSounds`):
  - Drink sound and Reminder sound: inline radio lists with a play button per sound (as the mockup), using the app's six sounds plus Off / Phone default.
  - Water effect: Tide, Ripple (default), Bubbles, Splash, Still, each with a small animated preview tile.
  - People in the water: Swimmers and Floaters, each a − / number / + stepper from 0 to 8, default 3.
  - String lights: Colourful (default), Warm yellow, Off, each with a row of sample bulbs. Text: "A strand of little lights along the top of the screen. They glow in dark mode; in light mode the bulbs are off."

Settings JSON gains `theme` (`deep|hill|clear|pool`), `brightness` (`system|light|dark`), `waterEffect` (`tide|ripple|bubbles|splash|still`), `swimmers` (0–8), `floaters` (0–8) and `stringLights` (`colourful|warmYellow|off`). Missing or invalid values fall back to the defaults above rather than failing the restore.

### Today

- Layout per look from its Today mockup: header (date, "Today", streak chip from the real current streak), the scene, today's total against the goal and what's left, quick-add buttons (the user's 1–4 amounts), a Custom amount button, and the list of today's drinks.
- The list shows all of today's drinks (not just two as in the mockups), each still editable and deletable as now. Undo stays as today (snackbar after adding), styled to the look.
- Goal reached: the status line reads "Goal met. The boulder rolls back at midnight." (from the Pool mockup), and each look's met state (e.g. yellow pill) applies.
- The water level animates to its new height when a drink is added or removed.

### Volume marks and labels (my calls)

The mockups assume a 2.5 L goal in ml; the app's goal and unit are the user's.
- **Deep water and Clear day:** marks at 25%, 50% and 75% of the goal, as in Deep's mockup.
- **Pool:** marks at round steps in the user's unit scaled against today's goal: every 0.5 L in ml, every 16 fl oz in fl oz. When that would give more than 6 marks the step doubles; marks at or above the goal are left out.
- **The Hill:** the flag's label is today's goal in the user's unit.
- Labels always use the same unit as the totals.

### Water effects

- Played on the Today scene's water surface once per drink logged (quick add or custom), at the moment the level changes. Not on undo, edit or delete.
- Tide, Ripple, Bubbles and Splash look and time as in the mockups' `particles()` code (each about 1–2 s). Still: no effect, and the waves stop moving.
- Effect drawing uses the look's water and foam colours for the current mode.

### People

- Swimmers swim laps along the waterline, each at its own pace and starting point; floaters drift between random points along the waterline, flipping to face their direction of travel, bobbing.
- Speed rule (owner's): the fastest floater is always slower than the slowest swimmer; the mockup's pacing gives at least 4× (floater at most 1/60 of the water width per second, swimmer at least 1/15).
- Kinds of floater: rubber ring 45%, lounger 27%, kid in arm floaties 28%.
- Colours: random per person from the mockups' palettes (skin, cap, swimsuit, hair, ring, mat, arm floaties, sunglasses or not). A new random set each time the app starts; stable while it runs.
- Counts follow the settings immediately. People ride the waterline as the level changes and are drawn behind the cards on Pool.
- Swimmers and floaters only appear where the look has a waterline: all four Today scenes.

### String lights

- Drawn across the very top of every screen (Today, History, Stats, Settings), above the header, pushing the content down by about 24 px, as in the mockups: a wire in three swags with 15 bulbs.
- Dark mode: bulbs glow and twinkle out of step. Light mode: bulbs off. Off: nothing, and no space taken.

### Light or dark

- Follow phone switches with the system setting while the app is open.
- Each look's two palettes are the mockups' light and dark screens. Where the mockups only cover Today and History (Hill, Clear, Pool), the other screens use the same look's colours, fonts and card style.
- The Android status and navigation bars match the mode.

### Reduced motion

When the phone asks to remove animations: no wave motion, no water effects, people stand still at their positions, lights glow without twinkling, and level changes jump instead of animating.

### Fonts

Bundled: Inter (body, all looks), Space Grotesk (Deep water), Fraunces (The Hill), Plus Jakarta Sans (Clear day), Bricolage Grotesque (Pool). Only the weights the mockups use. Licences registered with the app's licence page.

## How it is made

- **Theme model:** `Look` (deep, hill, clear, pool) and a resolved `SipTheme` for look × brightness, holding the palette tokens taken from the mockups (backgrounds, cards, borders, text, muted text, accent, water stops, foam, chips, chart colours), the display font, and corner radii. Exposed to widgets as a `ThemeExtension` alongside a Material `ThemeData` built from it, so standard widgets (dialogs, pickers, snackbars, switches) match.
- **Scenes:** each Today scene is a widget built from `CustomPaint` layers: background art, water body, two wave layers on one shared animation ticker, people layer, effect layer, lights. The waterline position comes from today's total and goal.
- **People and lights:** pure functions produce their layout (positions, waypoints, timing, colours) from a seed and the counts, so they are unit-tested apart from drawing. Drawing ports the mockups' SVG shapes.
- **Effects:** a small particle system driven by an `AnimationController` per burst; the burst specs (positions, sizes, delays, paths) are pure functions of the effect, the look's scale and the water width, mirroring the mockups' `particles()`.
- **Animation hygiene:** one ticker per screen via `TickerMode`/lifecycle so nothing runs in the background or on hidden tabs; `RepaintBoundary` around the scene.
- **Tests:** settings JSON and backup round-trips with the new keys; defaults for missing or bad values; the Appearance and Sound & effects screens change the settings; switching look and mode changes the theme; each Today scene renders for each look and mode with 0 and 8 people and each effect; an effect starts when a drink is logged and not on undo; the floater-slower-than-swimmer rule; the lights' on/off/unlit states; reduced motion stops the tickers; the network-isolation test stays green. Golden images are optional and left to the builder.

## Left to the builder

- File layout under `lib/ui/` (e.g. `lib/ui/theme/`, `lib/ui/scenes/`), widget decomposition, and how palette tokens are named.
- Exact porting of SVG paths to `Path` code; small visual differences from the mockups are fine where Flutter draws differently.
- Which font files and weights to include, within "only what the mockups use".
- How Stats and Settings adapt for Hill, Clear and Pool within each look's style.
