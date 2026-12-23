# Changelog

## 4.4.0 — CRT Typography (candidate)

- Original VGA-inspired bitmap text with pre-rendered scanlines and subtle phosphor wear across native STAT, AOD, the five tabs and hidden terminal.
- RC.1 showed that only MiSans Regular and Medium rendered among the tested firmware fonts. RC.2 custom bitmap static and dynamic samples accepted on target hardware; remove the diagnostic for RC.3.
- RC.4 reinforces small text, removes wear from small glyphs, softens medium scanlines and aligns square clock separators on STAT, AOD and Lua pages. RC.3 hardware feedback prompted the legibility revision.
- Retain native data bindings, screen layout, animation frames, meter graphics, touch routing and sleep behavior. Constrain AOD glyph luminance to the original frames.
- Pre-render static DATA labels and boot messages; reuse pooled glyph images for dynamic values and longer text. No additional polling, subscriptions or timers. Complete integration awaits device acceptance.

## 4.3.0 — Hidden Terminal (released 2026-12-23)

- Add triple-SYS entry, a boot animation that ignores extra SYS taps but can be skipped via the content area, five text radio stations and three puzzle difficulties.
- Restore tabs and terminal sessions after display sleep shorter than five seconds. Return to STAT after longer sleep. Cancel interrupted boot and preserve the session if the firmware clock is unavailable.
- Unlock session-only files. Check puzzle solvability at build time and test terminal navigation and sleep handling. RC.9 accepted on hardware; final release differs only in the version title.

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
