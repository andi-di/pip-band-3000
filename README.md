# Pip-Band 3000

An interactive watch face for the Xiaomi Smart Band 9 Pro (336 × 480). The five tabs switch views inside the watch face. Waking within five seconds restores the previous tab or terminal screen; a longer sleep returns to STAT.

| Tab | Contents |
| --- | --- |
| STAT | Time, date, battery, activity, pulse, stress, sleep score and walking animation |
| SPECIAL | Seven attributes with labels, measured values and progress bars |
| DATA | Steps, daily XP, level and rank, three daily quests, goal progress, distance, calories and active minutes |
| ENV | Weather, temperature range, sunrise and sunset |
| SYS | Battery, charging, Bluetooth, next alarm and Do Not Disturb |

## Hidden terminal (4.3.0)

Tap SYS three consecutive times. Switching tabs or sleeping outside the terminal resets the entry sequence. Tap below the original tab strip to skip the one-shot animation; extra SYS taps do not skip it. Unsupported animation bindings fall back to the menu. EXIT returns to SYS. During display sleep, all Lua touch targets and the panel are hidden and data subscriptions pause when supported. Waking after less than five seconds restores the current tab or terminal screen, radio message, puzzle and unlocked file while the Lua session remains loaded. A sleep of five seconds or longer returns to STAT and ends the terminal session. An interrupted boot is skipped on short wake. If the firmware clock is unavailable or moves backwards, the previous page is retained. EXIT returns to SYS. No new timers or display timeout changes.

- Radio is offline text only. PREV/NEXT select one of five fictional stations. TUNE cycles through twenty original messages per station.
- Hacking is a word puzzle. Select a difficulty and tap a word. The number beside each guess counts letters in the correct position. Toggle GUESS MODE to MARK MODE to flag or unflag candidates with X. Switch back to guess. Easy also rules out inconsistent words automatically.
- Each of nine shuffled groups has a winning strategy within the displayed attempts. A win opens a random file, accessible via READ FILE during this session.
- Device verification pending for animation timing, tap routing, font widths and power use. No new polling, recurring timers or data sources.

## Matched detail typography (4.4.0 candidate)

STAT, AOD, the installer preview, all original panel graphics and animations are unchanged. The four detail pages and hidden terminal use proportional DejaVu Sans Bold glyphs, selected by comparing the original baked captions. Small secondary values use a 15 px face; primary headings, clock and important values use larger faces. The header clock aligns with the existing title and right rule. Values on SPECIAL, ENV and SYS align with their static labels. Terminal paragraph wrapping uses measured widths instead of character counts.

The checked-in compressed grayscale masks make builds independent of system fonts. The optional authoring script `scripts/prepare_detail_font.py` requires Pillow and the original DejaVu Sans Bold font (see [license](docs/dejavu-font-license.txt)). The build creates proportional image resources and reusable static labels. Image slots are pooled across pages; stable values do not trigger image writes. No polling, timer or subscription changes. The additional packed resources and live image objects require target-device responsiveness and power validation.

## Development workflow

Use short-lived feature, fix or chore branches, a release candidate, host checks, owner device acceptance and a pull request before merging functional changes into `main`. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full process and [AGENTS.md](AGENTS.md) for the project rules.

## Build and test

The offline build uses Python 3.12 and the Lua 5.4 shared library with 64-bit integers and double precision. No pip packages are needed. On Debian or Ubuntu, install `liblua5.4-0`. Set `LUA54` to the absolute path of the shared library if automatic discovery fails.

From the repository root, run

```sh
python3 -m unittest tests.test_config
python3 build.py
```

The build combines the Lua modules, compiles the result, simulates menu interactions and validates release metadata, the asset inventory, resource references, palettes and image geometry. The `unavailable` test intentionally logs a missing data module. Install the generated `build/PipBand-<version>.bin` through Notify for Xiaomi. The current published release is 4.0 (`PipBand-4.0.bin`). The watch face keeps ID `894156965` so it can replace the existing installation. Keep a working build available for rollback.

For a candidate build, run `python3 build.py --rc 1`. The output is named with the `-rc.1` suffix and can be tested before merging. New releases use major.minor.patch versioning; the 4.0 artifact name and header are retained for reproducibility. GitHub Actions runs the metadata tests, builds and compares the output twice, then uploads one verified BIN.

Tests verify menu navigation, tab geometry, both click callback interfaces, subscription handling, missing data, resource integrity and the absence of native app actions. The build also runs the phosphor consistency test automatically. The historical 4.0 release differs from M3.9 only in its version title. Version 4.1.0 changes the DATA page only.

## Device verification

Target: Xiaomi Smart Band 9 Pro, firmware 2.1.59, Notify for Xiaomi. The M3.6 detail layout and layering were accepted on the device. The native shortcut experiments were not reliable. Version 4.0 passed host-side checks; installation and operation of this specific binary still require a device test. The 4.1.0 quest layout also requires owner device acceptance. The simulations do not measure battery life or reproduce the firmware touch dispatcher.

## Runtime notes

- The seven-frame pulse animation uses 143 ms per frame (about 60 cycles per minute). It is decorative, not synchronized to the measured pulse.
- Fitness values are read-only. Outside the hidden terminal only the five navigation tabs handle taps.
- Native time, animations and minimal AOD (time and date) are preserved. No new runtime timers are added.
- One green phosphor theme is used throughout. There is no style configuration or external app shortcut.

## Architecture

- `config.json` holds the version and nine-digit watch face ID. The compiler derives the display name and output filename from the version.
- `native/stat/` and `native/aod/` define native widget positions, data sources and resource references. Anchor order sets the drawing order. Numeric widget positions depend on alignment.
- `assets/native/` contains Xiaomi RLE resources for digits, animation frames and the preview. Image lists can contain multiple frames.
- `assets/panels.json` positions the static sections of each detail page. Panel and weather images use a four-byte LVGL header and BGRA pixels. Static labels are embedded in these images.
- `lua/theme.lua` defines runtime colors, dimensions, tab boundaries and scaling constants. The compiler applies one intensity ramp to native palettes, panel images and Lua colors. The build runs the packed graphics test; it can also be run separately with `python3 -m tests.test_phosphor`. Detail bars interpolate from a secondary accent to the highlight.
- `lua/ui.lua` reuses text glyph images, background images and bar segments. Pools grow to the highest demand seen during a session.
- `lua/datasource.lua` subscribes to data when a page first opens. Unused subscriptions pause when the firmware supports tokens, pause and resume. Otherwise they continue to update the cache. A resumed field may show its cached value until the next event.
- `lua/pages/` implements the four detail views. SPECIAL uses calorie goal progress, oxygen saturation, distance relative to 10 km, sleep score, inverse stress, active time progress and step goal progress. These attributes are for entertainment. DATA awards one daily XP per step; level starts at 1 and increases every 1,000 XP. Ranks advance at levels 4, 7, 10, 15 and 20. The daily quests track the configured step goal, 30 active minutes and 3 km distance. Progress follows the device-provided daily counters; nothing is persisted. Unknown quest progress and totals display `--`.
- `lua/navigation.lua` and `lua/main.lua` handle internal navigation and display state.
- `compiler/` contains the packer and Lua runtime interface. `tests/` checks navigation, updates, missing values, subscription handling and resource integrity.

## Project history

Pip-Band 3000 was originally called Wastelink. The native layouts and graphics were recovered from the working M1 build. The M2 project contains all inputs required to build the watch face. The original artwork generators and unprocessed source images are outside this repository. See [retired development branches](docs/retired-branches.md) for the discarded experiments and preserved commit history.
