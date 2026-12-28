# Editing Pip-Band graphics

Before reusing artwork, read the [artwork notice](NOTICE.md).

The PNG files are the source of truth. Edit them with a PNG editor and run the offline build from the repository root. Intermediate Xiaomi RLE files and LVGL bitmaps are regenerated under `build/assets/` on each build. Do not edit or commit those files.

## Find the image

| Source | Used for |
| --- | --- |
| `stat/background.png` | Native STAT base and icons |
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

[manifest.json](manifest.json) maps each internal resource name to its expected width and height in pixels and its ordered frame list. Order is explicit, never inferred from filenames. Each resource PNG must appear exactly once. Font atlases and rule textures are compiler inputs registered by the shared layout. Native frame counts and order must match the widget or animation in `native/{stat,aod}/layout.json`. The asset paths in those layouts are relative to the build directory. Each LVGL bitmap takes one PNG. [panels.json](panels.json) defines the destination rectangles for the static page images.

For indexed STAT and installer layers keep the original palette and index order across the background, rule and font atlas. A replacement with the same name and size needs no manifest change. If you rename an image, update its frame path. Keep the internal resource name stable because Lua and the native layouts reference it. Use single-frame PNGs. The build rejects missing, extra, repeated and incorrectly sized sources.

## Editing text and layout

Edit [layout.json](layout.json) and [navigation/layout.json](navigation/layout.json) before changing any pixels. All coordinates use the top-left origin of the 336 × 480 display. Right and bottom bounds are exclusive. The compiler subtracts each panel's position from the screen coordinates. Blank areas in the base PNGs are filled during the build.

| Change | Field | Effect |
| --- | --- | --- |
| Rename a tab | `tabs[].label` in the navigation layout | Redraws all five pages and the installer strip |
| Adjust tab geometry | `width`, `offset`, `touchHeight`, `frame` | Widths define both the frame edges and Lua hit targets. Offsets only move the lettering. |
| Change a page title | `header.titles` | Ordered SPEC, DATA, ENV, SYS. For example, replace ACTIVITY with QUESTS and rebuild. The right edge protects the clock. |
| Change the shared title divider | `header.rule` | Moves or scales the four corresponding CRT strips in `header-rules.png` together |
| Edit attributes and captions | `attributes.rows` | Seven pairs in displayed order. The pitch also drives the live SPEC values and meters. |
| Edit STAT labels | `stat.labels` | Text and position are shared with the scaled installer image |
| Adjust the recessed step divider | `stat.rule` | Controls the STAT and installer notched rule textures |
| Adjust live separators | `lines` | Controls DATA, ENV, SYS and terminal meter arguments. SYS uses a row-relative offset. DATA also sets the exclusive end of the preview target. |
| Set the on-device font | `liveFont` | Selects a firmware font by name. This does not install a font on the band. |

The five widths must total 336. Keep the existing tab order aligned with Lua page IDs. With a touch height of 107, tab targets stop at row 106 and DATA and ENV holds start at row 107. A geometry change requires reviewing the corresponding tests and the title-divider alignment. The compiler substitutes layout values in the Lua templates during the build. Inspect `build/main.lua` to see the resolved code.

## Bitmap fonts

Each face under [fonts](fonts/) pairs an editable PNG grid with JSON metrics. The six faces are tabs, titles, attribute names, metric captions, STAT labels and installer labels. They are used at build time only. Dynamic values retain the existing device text renderer.

- For ordinary changes edit the text in the layout. No new PNG is needed. The renderer reuses known glyphs and trims excess padding for new combinations.
- The grid has 12 cells per row. The horizontal stride is `cell` and the vertical stride is `height + 2`. Characters and widths are listed in row-major order. Each glyph starts at the top left of its cell. Keep indexed palettes intact for the two native faces.
- Repeated letters preserve differences in glow, scanline phase and spacing. The zero-based indices in `runs` select the exact original variants for each known string. Keep these records when renaming a label. A new string can optionally get its own run for precise spacing.
- For missing letters and digits, [fallback.json](fonts/fallback.json) supplies an editable 5 × 7 pixel alphabet. Each pair of hex digits is one row, with the low five bits read left to right from bit 4. Unsupported lowercase letters use the uppercase fallback. Unsupported symbols fail the build. Fallback glyphs can differ from the original outlines. Check new wording visually before distribution.
- To extend a face, append a cell, its character and its pixel width. Extend the atlas by a full row when required. Reuse an existing cell for the same glyph. The original source typeface and its vector outlines are unavailable.

Fixed icons and illustrations remain PNG artwork. The AOD logo, animated trace, digit sequences and rank portraits are independent of these fonts. No host font lookup or network access is required.
