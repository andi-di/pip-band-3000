# Pip-Band 3000 M3.5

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

The build combines the Lua modules, compiles the result, simulates menu interactions and validates the packed resources. The `unavailable` test intentionally logs a missing data module. Install **build/PipBand35.bin** through Notify for Xiaomi. This build reuses the M3.3 ID. Keep a working build available for rollback.

Host tests verify navigation, tab geometry, native target positions, resource integrity and layer order. Check that the five shortcuts launch on STAT and do not intercept taps on detail pages on firmware 2.1.59. Native event dispatch cannot be simulated here.

## M3 device notes

- The seven-frame pulse animation uses 143 ms per frame (about 60 cycles per minute). It is decorative, not synchronized to the measured pulse.
- The five STAT shortcuts use native actions for activity (calories and steps), heart rate, sleep and stress. Both activity shortcuts point to the same activity app.
- The walking animation, layouts and minimal AOD are preserved. The Lua host is followed by five transparent native actions with matching bitmap and target dimensions.

## Architecture

- `config.json` holds the nine-digit watch face ID and display name.
- `native/stat/` and `native/aod/` define native widget positions, data sources and resource references. Anchor order sets the drawing order. Numeric widget positions depend on alignment.
- `assets/native/` contains Xiaomi RLE resources for digits, animation frames and the preview. Image lists can contain multiple frames.
- `assets/panels.json` positions the static sections of each detail page. Panel and weather images use a four-byte LVGL header and BGRA pixels. Static labels are embedded in these images.
- `lua/theme.lua` defines runtime colors, fonts, dimensions, tab boundaries and scaling constants. The compiler applies one intensity ramp to native palettes, panel images and Lua colors. Run `python3 -m tests.test_phosphor` after building to verify the packed graphics. Detail bars interpolate from a secondary accent to the highlight.
- `lua/ui.lua` reuses labels, images and bar segments. Pools grow to the highest demand seen during a session.
- `lua/datasource.lua` subscribes to data when a page first opens. Unused subscriptions pause when the firmware supports tokens, pause and resume. Otherwise they continue to update the cache. A resumed field may show its cached value until the next event.
- `lua/pages/` implements the four detail views. SPECIAL uses calorie goal progress, oxygen saturation, distance relative to 10 km, sleep score, inverse stress, active time progress and step goal progress. These attributes are for entertainment. The daily level starts at 1 and increases every 1,000 steps.
- `lua/navigation.lua` and `lua/main.lua` handle taps and display state. The build combines the modules into one Lua chunk in a fixed order. STAT limits the Lua root to the header to avoid obstructing native touch targets; detail pages expand it to full screen. Native shortcut routing must still be verified on the device.
- `compiler/` contains the packer and Lua runtime interface. `tests/` checks navigation, updates, missing values, subscription handling and resource integrity.

## Project history

Pip-Band 3000 was originally called Wastelink. The native layouts and graphics were recovered from the working M1 build. The M2 project contains all inputs required to build the watch face. The original artwork generators and unprocessed source images are outside this repository.
