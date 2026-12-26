# Changelog

## 4.10.0 — Goal progress (candidate)

- Label eight hours of sleep as SLEEP GOAL on SPEC. Show QUEST COMPLETE on DATA when all three daily quests are done.
- Endurance fills at 8 km. The EXPLORE quest still takes 3 km.
- Reserve the last goal segment for completion on STAT, SPEC and DATA. XP rolls over at the next level.
- Intelligence is full at stress readings up to 20 and falls linearly to zero at 100. The stress reading stays unchanged.

## Unreleased — Build tooling

- Render the six README screens from the verified build and check the gallery in CI.
- Render titles, SPEC rows, native labels and the installer from reusable bitmap faces. Share layout settings for frames, separators and Lua. Generated 4.9.1 payloads remain unchanged.
- Compose all five tab strips and the installer navigation from shared label PNGs and a single layout. Use the same tab boundaries in Lua.
- Replace 48 packed graphic inputs with 247 editable PNGs and an ordered manifest. The offline build now uses Pillow. The 4.9.1 release remains byte-identical.

## 4.9.1 — Shared preview handling and navigation cleanup (candidate)

- Share DATA and ENV hold handling and keep the existing timer and touch boundaries.
- Reuse quest targets and REST limits, and avoid rebuilding the rank thresholds on each step update.
- Share display transitions and keep terminal session cleanup separate from page redraws.
- Test tab edges, preview bounds and delayed callbacks from cancelled presses.

## 4.9.0 — Top navigation (candidate)

- RC 3 ends all five tab targets at the title divider (row 106). DATA and ENV holds start at row 107.
- RC 2 shortens the tab label to SPEC while preserving the S.P.E.C.I.A.L. heading and RC 1 touch geometry.
- RC 1 centers five evenly spaced tabs and retains the full SPECIAL label.
- RC 1 extended navigation through row 149 and started DATA and ENV holds at row 150.

## 4.8.0 — ENV weather portraits (candidate)

- RC 8 maps native and Lua sleep duration to eight hours of REST progress, replacing the unavailable sleep score.
- RC 5 retains the four RC 3 solar fields and retries failed subscriptions and resumes on tab taps.
- Add nine wasteland portraits, a daily temperature scale and a dashed solar arc above a nuclear plant. DAWN and DUSK show the reported sunrise and sunset.
- Use one second per portrait preview on DATA and ENV. Device acceptance pending.
- Dim inactive ENV portraits and mark them NO SIGNAL while keeping live readings visible.

## 4.7.0 — DATA rank previews (2026-12-24)

- Replace the fixed portrait with six daily rank figures and one shared lock overlay.
- Hold anywhere across the full rank area for 1.5 seconds per preview. Keep live progress and reset on exit or display sleep.
- Owner accepted RC 3 on the band. Long-term power use was not measured.

## 4.6.0 — STAT walk and app shortcuts (2026-12-24)

- Extend all five tab hit areas from 82 to 110 pixels without moving the artwork.
- Match the walk scanlines to the SYS fusion core at native resolution. Update the preview and retain all 21 frames and timing.
- Link KCAL, BPM, REST and RADS to their apps on STAT only. Keep steps passive.
- Restore the original terminal menu and remove diagnostic controls.
- A single restart was reported at the end of some Notify uploads, including RC 1. The cause remains unconfirmed.

## 4.5.0 — SPECIAL, DATA and SYS artwork (candidate)

- Add seven green contour icons to SPECIAL and keep ten meter segments per attribute.
- Request detail data on startup, prioritize steps and resume cached sources on wake without polling.
- Split the SYS fusion core into two independently named tiles to avoid a repeated upper section on hardware.
- Set image bounds when reusing panels, reinforce the fusion core contacts and add portrait margins.
- Show a portrait beside the level, rank and XP bar. Remove the next-level number.
- Add a vertical fusion core with battery percentage, Bluetooth, Do Not Disturb and the build version. Remove alarm and charging subscriptions.
- Handle integer and fixed-point clock fields and use local device time when clock events are incomplete.

## 4.4.0 — DATA, typography and always-on display (candidate)

- Reduce dynamic text brightness and lift ENV and SYS lettering without brightening panel backgrounds.
- Correct alarm key casing, handle integer time fields and suppress paired zero solar times.
- Center terminal menu labels and reinforce horizontal strokes across all detail screens.
- Center the AOD clock, align its separators and add a dim green Vault-Tec emblem and wordmark.
- Strengthen dynamic text and add tiled CRT scanlines across detail screens and the terminal. Align the clock, values, quest rows and terminal controls.
- Show daily level, rank and XP toward the next level above three spaced quest rows.
- Remove redundant fitness totals and the DATA calorie subscription. Keep quest targets and rank thresholds unchanged.

## 4.3.0 — Hidden Terminal (candidate)

- Add triple-SYS entry, a boot animation that ignores extra SYS taps but can be skipped via the content area, five text radio stations and three puzzle difficulties.
- Restore tabs and terminal sessions after display sleep shorter than five seconds. Return to STAT after longer sleep. Cancel interrupted boot and preserve the session if the firmware clock is unavailable.
- Unlock session-only files. Check puzzle solvability at build time and test terminal navigation and sleep handling. Device acceptance pending.

## 4.1.0 — Quest Update (candidate)

- Add daily XP, six ranks and three daily quests to DATA using existing fitness data.
- Preserve all DATA metrics and other watch face screens; remove five superseded DATA panel images.
- No new timers, subscriptions or persistent storage. Device acceptance pending.

## Unreleased — development infrastructure

- Define the branch, preview, candidate, device acceptance, pull request and release workflow in CONTRIBUTING.md and AGENTS.md.
- Support semantic release versions and numbered release candidates without changing the published 4.0 binary or watch face ID.
- Add metadata tests, a pull request checklist and CI for validation, reproducibility and BIN artifacts.
- No runtime, visuals or packed resources changed; the existing 4.0 binary remains byte-identical.

## 4.0 — 2026-12-22

- Consolidate M3.9 as the single green, five-tab release with no external app shortcuts or color configuration.
- Preserve the native STAT screen, walking animation, one-second decorative pulse cycle, minimal AOD and M3.6 detail fixes. No visual or runtime changes relative to M3.9.
- Centralize the version, display title and output filename; retain the existing watch face ID.
- Include palette, alpha, asset inventory, panel bounds, release header and click callback checks in the normal build.
- Record retired branches and preserve their commit history without merging their source trees.
- Host checks passed; device testing of 4.0 remains pending.

## M3.9

- Remove all native app actions, hit images and related compiler logic. Preserve the M3.6 detail fixes.
- D1 hardware result: 13 readable objects, zero exact matches. No click flags were changed.

## M3.6

- Keep pooled artwork behind values and meters across tab transitions.
- Align SYS values and reserve space for six digits on DATA.
- Place the detail touch layer above STAT shortcuts. Device routing remains unverified.

## M3.5

- Normalize native and Lua graphics using one phosphor ramp while preserving frame indices, intensity and alpha.

## M3.4

- Return to a single green build and the standard Lua entry point.
- Place native shortcuts after the Lua host and match image sizes to action bounds.
- Validate tap geometry, tab coverage and layer order. Device testing is pending.

## Pip-Band 3000 M3

- Use the existing native STAT highlight as the reference for runtime colors and generate Green, Amber, Ice and White editions at build time.
- Give detail-page meter segments a consistent secondary-to-primary progression.
- Extend menu hit areas to 82 pixels and shrink the Lua root on STAT to expose native shortcut areas.
- Restore native activity, pulse, sleep and stress shortcuts on STAT.
- Slow the decorative pulse cycle to approximately one second without changing the walking animation.
- Validate four editions, native shortcut records, palette geometry and menu state transitions on the host. Hardware verification remains pending; native edit-mode color selection is not implemented.

## Pip-Band 3000 M2

- Rename Wastelink to Pip-Band 3000 while retaining the M2 watch face ID.
- Add a standalone Python and Lua 5.4 build with automated tests.
- Preserve the native STAT screen and always-on display from M1.
- Remove inactive app shortcuts, reuse display objects and manage subscriptions on demand.

## M1

- Introduce internal navigation between STAT, SPECIAL, DATA, ENV and SYS.
- Verify navigation on a Xiaomi Smart Band 9 Pro running firmware 2.1.59.
