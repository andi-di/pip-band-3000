# Pip-Band 3000 M3.1 compatibility candidate

An interactive watch face for the Xiaomi Smart Band 9 Pro (336 × 480). The five tabs switch views inside the watch face. Waking the display returns to STAT.

| Tab | Contents |
| --- | --- |
| STAT | Time, date, battery, activity, pulse, stress, sleep score and walking animation |
| SPECIAL | Seven attributes with labels, measured values and progress bars |
| DATA | Steps, daily level, goal progress, distance, calories and active minutes |
| ENV | Weather, temperature range, sunrise and sunset |
| SYS | Battery, charging, Bluetooth, next alarm and Do Not Disturb |

## Build and test

The offline build uses Python 3.12 and the Lua 5.4 shared library with 64-bit integers and double precision. No pip packages are needed. On Debian or Ubuntu, install `liblua5.4-0`. Set `LUA54` to the absolute path of the shared library if automatic discovery fails.

From the repository root, run

```sh
python3 build.py
```

The build combines the Lua modules, compiles the result, simulates menu interactions and validates the packed resources. The `unavailable` test intentionally logs a missing data module. Install **build/compat/PipBand31.bin** through Notify for Xiaomi. This diagnostic build restores the ten M1 Lua resources and a short title. Green is the default. Device acceptance and native theme selection remain unverified. Keep a working version available for rollback. Files under `assets/` are build inputs, including the individual .bin files.

The tests simulate LVGL and device data. Verify touch input, sleep and wake transitions, sensor values and battery usage on the band. M1 navigation was verified on firmware 2.1.59. M2 installation is unconfirmed. M3 was reported to fail during installation. M3 has passed host simulation and container validation; device testing is pending. In particular, check the STAT shortcuts and switching between internal pages.

## M3 device notes

- The seven-frame pulse animation uses 143 ms per frame (about 60 cycles per minute). It is decorative, not synchronized to the measured pulse.
- The five STAT shortcuts use native actions for activity (calories and steps), heart rate, sleep and stress. Both activity shortcuts point to the same activity app.
- A native watch face edit-menu color selector is not implemented. Other palette editions are optional developer builds.
- The walking animation, layouts and minimal AOD are preserved. Palette variants include the AOD.
- Run `python3 -m tests.test_colors` to verify preserved image geometry, indices and alpha across palettes.

## Architecture

- `config.json` holds the nine-digit watch face ID and display name.
- `native/stat/` and `native/aod/` define native widget positions, data sources and resource references. Anchor order sets the drawing order. Numeric widget positions depend on alignment.
- `assets/native/` contains Xiaomi RLE resources for digits, animation frames and the preview. Image lists can contain multiple frames.
- `assets/panels.json` positions the static sections of each detail page. The compiler reconstructs one full bitmap per page. Panel and weather images use a four-byte LVGL header and BGRA pixels. Static labels are embedded in these images.
- `lua/theme.lua` defines runtime colors, fonts, dimensions, tab boundaries and scaling constants. The build uses the existing native STAT highlight (#75FF94) as the common reference and generates other palettes from the source art. Detail bars interpolate from a secondary accent to the highlight.
- `lua/ui.lua` reuses labels, images and bar segments. Pools grow to the highest demand seen during a session.
- `lua/datasource.lua` subscribes to data when a page first opens. Unused subscriptions pause when the firmware supports tokens, pause and resume. Otherwise they continue to update the cache. A resumed field may show its cached value until the next event.
- `lua/pages/` implements the four detail views. SPECIAL uses calorie goal progress, oxygen saturation, distance relative to 10 km, sleep score, inverse stress, active time progress and step goal progress. These attributes are for entertainment. The daily level starts at 1 and increases every 1,000 steps.
- `lua/navigation.lua` and `lua/main.lua` handle taps and display state. The build combines the modules into one Lua chunk in a fixed order. STAT limits the Lua root to the header to avoid obstructing native touch targets; detail pages expand it to full screen. Native shortcut routing must still be verified on the device.
- `compiler/` contains the packer, palette converter and Lua runtime interface. `tests/` checks navigation, updates, missing values, subscription handling and resource integrity.

## Project history

Pip-Band 3000 was originally called Wastelink. The native layouts and graphics were recovered from the working M1 build. The M2 project contains all inputs required to build the watch face. The original artwork generators and unprocessed source images are outside this repository.
