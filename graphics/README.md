# Editing Pip-Band graphics

The PNG files are the source of truth. Edit them with a PNG editor and run the offline build from the repository root. Intermediate Xiaomi RLE files and LVGL bitmaps are regenerated under `build/assets/` on each build. Do not edit or commit those files.

## Find the image

| Source | Used for |
| --- | --- |
| `stat/background.png` | Native STAT background and fixed labels |
| `stat/walking/00.png` through `20.png` | Walking frames in playback order |
| `stat/pulse/trace/` | Animated pulse trace |
| `stat/time/`, `stat/date/`, `stat/battery/` | Clock, calendar and battery widgets |
| `stat/calories/`, `stat/pulse/digits/`, `stat/rest/`, `stat/stress/`, `stat/steps/` | Readings and progress indicators |
| `aod/` | Always-on background and digits |
| `installer/preview.png` | Separate installation preview |
| `spec/`, `data/`, `environment/`, `system/` | Static page sections, portraits, lock overlay and fusion core |
| `weather/` | Condition illustrations, sun, night overlay and preview badge |

## Replace a frame

1. Open a PNG, for example `data/ranks/rookie.png`. Keep its canvas size, alignment and transparency. Save to the same filename. Leave unused pixels transparent where the original is transparent.
2. Use the green channel to control brightness. The compiler applies the common phosphor ramp and preserves alpha. Use 8-bit channels. For STAT, AOD and installer images, keep indexed color and palette order where possible. RGB or RGBA saves are accepted if there are at most 256 distinct colors including alpha per frame. Reduce the palette in your editor if necessary. Reordering a palette can change the binary even if the picture looks the same.
3. Run `python3 -m unittest tests.test_config tests.test_graphics` and `python3 build.py --rc 1`. Increment the RC number before distributing another candidate. Review the PNG diff and test visible changes on the band following [CONTRIBUTING.md](../CONTRIBUTING.md).

## Layout and order

[manifest.json](manifest.json) maps each internal resource name to its expected width and height in pixels and its ordered frame list. Order is explicit, never inferred from filenames. Each PNG must appear exactly once. Native frame counts and order must match the widget or animation in `native/{stat,aod}/layout.json`. The asset paths in those layouts are relative to the build directory. Each LVGL bitmap takes one PNG. [panels.json](panels.json) defines the destination rectangles for the static page images.

A replacement with the same name and size needs no manifest change. If you rename an image, update its frame path. Keep the internal resource name stable because Lua and the native layouts reference it. Use single-frame PNGs. The build rejects missing, extra, repeated and incorrectly sized sources.

Some labels, icons and rules are still flattened into backgrounds. Editing a shared tab currently requires updating the five page images and the installer preview. This migration preserves the original composition. It does not recover separate vector layers or font files.
