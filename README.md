# Pip-Band 3000

An interactive watch face for the Xiaomi Smart Band 9 Pro (336 × 480). The five tabs switch views inside the watch face. Waking within five seconds restores the previous tab or terminal screen; a longer sleep returns to STAT.

| Tab | Contents |
| --- | --- |
| STAT | Time, date, battery, activity, pulse, stress, REST and walking animation |
| SPEC | Seven attributes with individual contour icons, labels, measured values and progress bars |
| DATA | Rank portraits, daily level and rank, XP progress and three daily quests |
| ENV | Weather, temperature range, sunrise and sunset |
| SYS | Fusion core, battery level, Bluetooth, Do Not Disturb and Pip-Band OS version |

The SPEC tab opens S.P.E.C.I.A.L.

On DATA, hold anywhere across the level, XP bar or portrait for 1 second per rank to preview all six ranks, wrapping from LEGEND to ROOKIE. Higher ranks are dimmed and locked. Level, XP and quests remain live. Leaving DATA or turning off the display clears the preview. The touch handler uses a timer only during a press, with a whole-second clock fallback if the timer is unavailable. Firmware without press events still displays the current rank.

## ENV weather

Themed condition names describe ordinary weather. SIGNAL LOST indicates an unavailable or unknown weather code. NO SIGNAL marks a manually selected portrait.

Hold the upper portrait or temperature area for 1 second per picture to preview nine illustrations. A dimmed portrait marked NO SIGNAL indicates a different picture. It clears when the picture matches live conditions. The caption and measurements stay live. Changing tabs or sleeping ends the preview. The segmented scale runs from daily low to high. The sun tracks elapsed daylight on a schematic arc. A moon, stars and lit windows mark nighttime. Missing or invalid solar intervals hide the marker.

The code groups follow [Notify weather inputs](https://mibandnotify.com/help/tasker_weather.php), retaining haze code 53. Confirm the firmware mapping on the band. Hail uses the umbrella, sleet the winter portrait. No additional subscriptions or periodic timers.

## REST

REST measures progress toward a fixed eight-hour sleep goal using whole hours from the band. Each completed hour lights one segment. STAT displays the nearest integer percentage (half up, capped at 100). SPECIAL shows the same value with the goal, for example 75 / 100 (8h). Sleep quality is not included. Firmware may show zero on STAT when duration is unavailable. SPECIAL shows -- for a missing reading.

## STAT shortcuts

KCAL opens activity, BPM opens heart rate, REST opens sleep and RADS opens
stress. The step count remains read-only. Each icon has a 73 by 73 target.
Lua resolves direct native anchors by bounds three parent levels up and
hides them on detail pages, in the terminal and during sleep. It skips
ambiguous matches and unexpected layouts. The native hierarchy is firmware
dependent. All four shortcuts were confirmed on the Smart Band 9 Pro.

The five tab targets span 67, 67, 68, 67 and 67 pixels from left to right.
They cover rows 0–106, ending at the divider below each page title.
Hold anywhere across rows 107–228 on DATA or ENV to preview the pictures.
The first native shortcuts start at row 155. The terminal boot animation ignores repeated
SYS taps inside the tab area.

## Hidden terminal (4.3.0)

Tap SYS three consecutive times. Switching tabs or sleeping outside the terminal resets the entry sequence. Tap below the tab targets to skip the one-shot animation; extra SYS taps do not skip it. Unsupported animation bindings fall back to the menu. EXIT returns to SYS. During display sleep, all Lua touch targets and the panel are hidden and data subscriptions pause when supported. Waking after less than five seconds restores the current tab or terminal screen, radio message, puzzle and unlocked file while the Lua session remains loaded. A sleep of five seconds or longer returns to STAT and ends the terminal session. An interrupted boot is skipped on short wake. If the firmware clock is unavailable or moves backwards, the previous page is retained. EXIT returns to SYS. No new timers or display timeout changes.

- Radio is offline text only. PREV/NEXT select one of five fictional stations. TUNE cycles through twenty original messages per station.
- Hacking is a word puzzle. Select a difficulty and tap a word. The number beside each guess counts letters in the correct position. Toggle GUESS MODE to MARK MODE to flag or unflag candidates with X. Switch back to guess. Easy also rules out inconsistent words automatically.
- Each of nine shuffled groups has a winning strategy within the displayed attempts. A win opens a random file, accessible via READ FILE during this session.
- Device verification pending for animation timing, tap routing, font widths and power use. No new polling, recurring timers or data sources.

## Development workflow

Use short-lived feature, fix or chore branches, a release candidate, host checks, owner device acceptance and a pull request before merging functional changes into `main`. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full process and [AGENTS.md](AGENTS.md) for the project rules.

## Build and test

The offline build uses Python 3.12 and the Lua 5.4 shared library with 64-bit integers and double precision. PNG compilation requires Pillow 10 or later. On Debian or Ubuntu, install `liblua5.4-0` and `python3-pil` and use the system Python. For a virtual environment install `Pillow>=10` before going offline. Set `LUA54` to the absolute path of the shared library if automatic discovery fails.

From the repository root, run

```sh
python3 -m unittest tests.test_config tests.test_graphics
python3 build.py
```

The build combines the Lua modules, compiles the result, simulates menu interactions and validates release metadata, the asset inventory, resource references, palettes and image geometry. The `unavailable` test intentionally logs a missing data module. Install the generated `build/PipBand-<version>.bin` through Notify for Xiaomi. The watch face keeps ID `894156965` so it can replace the existing installation. Keep a working build available for rollback.

For a candidate build, run `python3 build.py --rc 1`. The output is named with the `-rc.1` suffix and can be tested before merging. New releases use major.minor.patch versioning; the 4.0 artifact name and header are retained for reproducibility. GitHub Actions runs the metadata tests, builds and compares the output twice, then uploads one verified BIN.

Tests verify menu navigation, tab geometry, both click callback interfaces, subscription handling, missing data, resource integrity and the four STAT action records. The build also runs the phosphor consistency test automatically. The historical 4.0 release differs from M3.9 only in its version title. Version 4.1.0 changes the DATA page only.

## Device verification

Target: Xiaomi Smart Band 9 Pro, firmware 2.1.59, Notify for Xiaomi. The M3.6 detail layout and layering were accepted on the device. Early native shortcut experiments were unreliable before the RC 10 visibility test. Version 4.0 passed host-side checks; installation and operation of this specific binary still require a device test. The 4.1.0 quest layout also requires owner device acceptance. The simulations do not measure battery life or reproduce the firmware touch dispatcher.

## Detail typography (4.4.0 candidate)

SPECIAL, DATA, ENV, SYS and the terminal draw each dynamic label at four offsets within a 2 × 2 pixel square. All copies use the existing MiSans-Regular font and share one update callback. A generated 168 × 60 transparent tile darkens every third row over the text layer. Each screen reuses the same tile and pooled non-interactive widgets. Terminal menu labels are centered inside the existing touch targets. The native STAT layout is unchanged.

The scanline tile uses about 40 KiB. The 4.5.0 simulation reaches 173 objects. No new timers or data sources were added. Verify font metrics, scanline alpha, touch routing, redraw performance and battery use on hardware.

## Detail contrast and time sources

Dynamic text uses green level 230 instead of 255. ENV captions use the shared dynamic text style. Dark background pixels, panel edges and the battery meter retain their original intensity.

Header clock and solar components accept integers or 8-bit fractional fixed-point values. Simultaneous zero sunrise and sunset times display as unavailable. A single midnight event remains valid. When either clock component is missing, the header tries local device time via os.date on page entry and clock events. Without a usable source it shows --:--. This does not add a timer. Confirm local time and updates on hardware.

SYS and the terminal display the base version from config.json, including during candidate testing. The installable candidate title retains the RC suffix. The SYS page no longer subscribes to alarm or charging data.

## Runtime notes

- The seven-frame pulse animation uses 143 ms per frame (about 60 cycles per minute). It is decorative, not synchronized to the measured pulse.
- Fitness values are read-only.
- The native AOD keeps live time and date with a centered colon and a static dim green Vault-Tec emblem and wordmark. Check power use on the band as the logo lights additional pixels. No new runtime timers are added.
- One green phosphor theme is used throughout. There is no style configuration.

## Architecture

- `config.json` holds the version and nine-digit watch face ID. The compiler derives the display name and output filename from the version.
- `native/stat/` and `native/aod/` define native widget positions, data sources and resource references. Anchor order sets the drawing order. Numeric widget positions depend on alignment.
- [Editable PNG sources](graphics/README.md) cover STAT, AOD, installer preview, animation frames, page panels and portraits. The build converts them to Xiaomi RLE and LVGL bitmaps in `build/assets/`.
- `graphics/manifest.json` maps runtime names to ordered frames and canvas sizes. `graphics/panels.json` positions static page sections.
- [Shared navigation](graphics/navigation/layout.json) defines label text, frame styling, tab widths and touch height. The build draws all six strips and injects the matching geometry into the Lua theme.
- [Page layout](graphics/layout.json) supplies headings, STAT labels, SPEC rows, separators and the live font. [Bitmap fonts](graphics/README.md#bitmap-fonts) preserve the original CRT letter shapes.
- `lua/theme.lua` receives generated geometry and live font settings during the build. The compiler applies one intensity ramp to native palettes, panel images and Lua colors. The build runs the packed graphics test; it can also be run separately with `python3 -m tests.test_phosphor`. Detail bars interpolate from a secondary accent to the highlight.
- `lua/ui.lua` reuses labels, images and bar segments. Pools grow to the highest demand seen during a session.
- `lua/datasource.lua` requests the existing 23 sources on startup, steps first. While awake, callbacks cache values even on STAT and only update visible fields. A tab tap retries failed subscriptions and failed resumes only. A successful registration without a token is retained. A delayed first reading still needs a firmware event. Subscriptions pause on sleep and resume on wake when the firmware supports tokens and both operations. Otherwise callbacks can continue to update the cache. This may increase battery use. Cached readings can be stale until refreshed. Missing readings still use placeholders until the first valid event.
- `lua/pages/` implements the four detail views. SPECIAL uses calorie goal progress, oxygen saturation, distance relative to 10 km, REST, inverse stress, active time progress and step goal progress. These attributes are for entertainment. DATA awards one daily XP per step; level starts at 1 and increases every 1,000 XP. The XP bar resets at each level boundary. Ranks advance at levels 4, 7, 10, 15 and 20. The daily quests track the configured step goal, 30 active minutes and 3 km distance. Progress follows the device-provided daily counters; nothing is persisted. Unknown quest progress and totals display `--`.
- `lua/preview.lua` owns the shared DATA and ENV press target, timer and cancellation. The page modules select the next picture. The exclusive preview end in `lua/theme.lua` also positions the DATA divider.
- `lua/navigation.lua` and `lua/main.lua` handle internal navigation and display state. `lua/terminal.lua` preserves session state across redraws and clears it on exit or a long sleep.
- `compiler/` contains the packer and Lua runtime interface. `tests/` checks navigation, updates, missing values, subscription handling and resource integrity.

## Project history

Pip-Band 3000 was originally called Wastelink. The native layouts and graphics were recovered from the working M1 build. The M2 project contains all inputs required to build the watch face. The original artwork generators and unprocessed source images are outside this repository. See [retired development branches](docs/retired-branches.md) for the discarded experiments and preserved commit history.
