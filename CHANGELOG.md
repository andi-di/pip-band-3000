# Changelog

## M3.8

- Remove the ineffective M3.7 shield. Restore the M3.6 detail layer and clear the Lua host click flag. Hardware testing remains pending.

## M3.7

- Restore native STAT action order and remove the duplicate steps target.
- Mount a transparent detail shield on first navigation and hide it on STAT and wake. Firmware stacking remains to be verified.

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
