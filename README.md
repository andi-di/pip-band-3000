# Pip-Band 3000

## 4.6.0 RC 6 device trial

STAT dots above BPM indicate the Lua host probe result. One means unavailable or error, two means the clear call returned without readable state, three means already non-clickable, four means the clickable flag was cleared and verified, five means still clickable. With no readable state the trial explicitly enables host clicks on exit. Only the device can confirm native dispatch.

Tap BPM on STAT to test the native heart-rate action. On detail tabs a tap there should toggle a green bar without launching the app. In the terminal only its own controls should respond. The other four STAT targets only toggle indicators. Check return from the app and sleep/wake. Native dispatch requires hardware validation.


An interactive watch face for the Xiaomi Smart Band 9 Pro (336 × 480). The five tabs switch views inside the watch face. Waking within five seconds restores the previous tab or terminal screen; a longer sleep returns to STAT.

| Tab | Contents |
| --- | --- |
| STAT | Time, date, battery, activity, pulse, stress, sleep score and walking animation |
| SPECIAL | Seven attributes with individual contour icons, labels, measured values and progress bars |
| DATA | Portrait, daily level and rank, XP progress and three daily quests |
| ENV | Weather, temperature range, sunrise and sunset |
| SYS | Fusion core, battery level, Bluetooth, Do Not Disturb and Pip-Band OS version |

## Hidden terminal (4.3.0)

Tap SYS three consecutive times. Switching tabs or sleeping outside the terminal resets the entry sequence. Tap below the original tab strip to skip the one-shot animation; extra SYS taps do not skip it. Unsupported animation bindings fall back to the menu. EXIT returns to SYS. During display sleep, all Lua touch targets and the panel are hidden and data subscriptions pause when supported. Waking after less than five seconds restores the current tab or terminal screen, radio message, puzzle and unlocked file while the Lua session remains loaded. A sleep of five seconds or longer returns to STAT and ends the terminal session. An interrupted boot is skipped on short wake. If the firmware clock is unavailable or moves backwards, the previous page is retained. EXIT returns to SYS. No new timers or display timeout changes.

- Radio is offline text only. PREV/NEXT select one of five fictional stations. TUNE cycles through twenty original messages per station.
- Hacking is a word puzzle. Select a difficulty and tap a word. The number beside each guess counts letters in the correct position. Toggle GUESS MODE to MARK MODE to flag or unflag candidates with X. Switch back to guess. Easy also rules out inconsistent words automatically.
- Each of nine shuffled groups has a winning strategy within the displayed attempts. A win opens a random file, accessible via READ FILE during this session.
- Device verification pending for animation timing, tap routing, font widths and power use. No new polling, recurring timers or data sources.

## Development workflow

Use short-lived feature, fix or chore branches, a release candidate, host checks, owner device acceptance and a pull request before merging functional changes into `main`. See [CONTRIBUTING.md](CONTRIBUTING.md) for the full process and [AGENTS.md](AGENTS.md) for the project rules.

## Build and test

The offline build uses Python 3.12 and the Lua 5.4 shared library with 64-bit integers and double precision. No pip packages are needed. On Debian or Ubuntu, install `liblua5.4-0`. Set `LUA54` to the absolute path of the shared library if automatic discovery fails.

From the repository root, run

```sh
python3 -m unittest tests.test_config
python3 build.py
```

The build combines the Lua modules, compiles the result, simulates menu interactions and validates release metadata, the asset inventory, resource references, palettes and image geometry. The `unavailable` test intentionally logs a missing data module. Install the generated `build/PipBand-<version>.bin` through Notify for Xiaomi. The watch face keeps ID `894156965` so it can replace the existing installation. Keep a working build available for rollback.

For a candidate build, run `python3 build.py --rc 1`. The output is named with the `-rc.1` suffix and can be tested before merging. New releases use major.minor.patch versioning; the 4.0 artifact name and header are retained for reproducibility. GitHub Actions runs the metadata tests, builds and compares the output twice, then uploads one verified BIN.

Tests verify menu navigation, tab geometry, both click callback interfaces, subscription handling, missing data, resource integrity and the single permitted heart-rate action. The build also runs the phosphor consistency test automatically. The historical 4.0 release differs from M3.9 only in its version title. Version 4.1.0 changes the DATA page only.

## Device verification

Target: Xiaomi Smart Band 9 Pro, firmware 2.1.59, Notify for Xiaomi. The M3.6 detail layout and layering were accepted on the device. The native shortcut experiments were not reliable. Version 4.0 passed host-side checks; installation and operation of this specific binary still require a device test. The 4.1.0 quest layout also requires owner device acceptance. The simulations do not measure battery life or reproduce the firmware touch dispatcher.

## Detail typography (4.4.0 candidate)

SPECIAL, DATA, ENV, SYS and the terminal draw each dynamic label at four offsets within a 2 × 2 pixel square. All copies use the existing MiSans-Regular font and share one update callback. A generated 168 × 60 transparent tile darkens every third row over the text layer. Each screen reuses the same tile and pooled non-interactive widgets. Terminal menu labels are centered inside the existing touch targets. The native STAT layout is unchanged.

The scanline tile uses about 40 KiB. The 4.5.0 simulation reaches 173 objects. No new timers or data sources were added. Verify font metrics, scanline alpha, touch routing, redraw performance and battery use on hardware.

## Detail contrast and time sources

Dynamic text uses green level 230 instead of 255. ENV label artwork gains up to 30% intensity, capped at 255. Dark background pixels, panel edges and the battery meter retain their original intensity.

Header clock and solar components accept integers or 8-bit fractional fixed-point values. Simultaneous zero sunrise and sunset times display as unavailable. A single midnight event remains valid. When either clock component is missing, the header tries local device time via os.date on page entry and clock events. Without a usable source it shows --:--. This does not add a timer. Confirm local time and updates on hardware.

SYS and the terminal display the base version from config.json, including during candidate testing. The installable candidate title retains the RC suffix. The SYS page no longer subscribes to alarm or charging data.

## Runtime notes

- The seven-frame pulse animation uses 143 ms per frame (about 60 cycles per minute). It is decorative, not synchronized to the measured pulse.
- Fitness values are read-only. STAT also has temporary touch targets in this candidate.
- The native AOD keeps live time and date with a centered colon and a static dim green Vault-Tec emblem and wordmark. Check power use on the band as the logo lights additional pixels. No new runtime timers are added.
- One green phosphor theme is used throughout. There is no style configuration or external app shortcut.

## Architecture

- `config.json` holds the version and nine-digit watch face ID. The compiler derives the display name and output filename from the version.
- `native/stat/` and `native/aod/` define native widget positions, data sources and resource references. Anchor order sets the drawing order. Numeric widget positions depend on alignment.
- `assets/native/` contains Xiaomi RLE resources for digits, animation frames and the preview. Image lists can contain multiple frames.
- `assets/panels.json` positions the static sections of each detail page. Panel and weather images use a four-byte LVGL header and BGRA pixels. Static labels are embedded in these images.
- `lua/theme.lua` defines runtime colors, fonts, dimensions, tab boundaries and scaling constants. The compiler applies one intensity ramp to native palettes, panel images and Lua colors. The build runs the packed graphics test; it can also be run separately with `python3 -m tests.test_phosphor`. Detail bars interpolate from a secondary accent to the highlight.
- `lua/ui.lua` reuses labels, images and bar segments. Pools grow to the highest demand seen during a session.
- `lua/datasource.lua` requests the existing 23 sources on startup, steps first. While awake, callbacks cache values even on STAT and only update visible fields. Subscriptions pause on sleep and resume on wake when the firmware supports tokens and both operations. Otherwise callbacks can continue to update the cache. This may increase battery use. Cached readings can be stale until refreshed. Missing readings still use placeholders until the first valid event.
- `lua/pages/` implements the four detail views. SPECIAL uses calorie goal progress, oxygen saturation, distance relative to 10 km, sleep score, inverse stress, active time progress and step goal progress. These attributes are for entertainment. DATA awards one daily XP per step; level starts at 1 and increases every 1,000 XP. The XP bar resets at each level boundary. Ranks advance at levels 4, 7, 10, 15 and 20. The daily quests track the configured step goal, 30 active minutes and 3 km distance. Progress follows the device-provided daily counters; nothing is persisted. Unknown quest progress and totals display `--`.
- `lua/navigation.lua` and `lua/main.lua` handle internal navigation and display state.
- `compiler/` contains the packer and Lua runtime interface. `tests/` checks navigation, updates, missing values, subscription handling and resource integrity.

## Project history

Pip-Band 3000 was originally called Wastelink. The native layouts and graphics were recovered from the working M1 build. The M2 project contains all inputs required to build the watch face. The original artwork generators and unprocessed source images are outside this repository. See [retired development branches](docs/retired-branches.md) for the discarded experiments and preserved commit history.
