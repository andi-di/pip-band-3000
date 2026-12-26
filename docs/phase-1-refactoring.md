# Phase 1 refactoring plan

## Baseline

Start from [4.9.0](https://github.com/andi-di/pip-band-3000/commit/ccde6034e8817e429a0e1ff2eb88e6cbb8f94b27), merged via PR #11. The release is 2,504,976 bytes with SHA-256 `8d01ee94fc993e9d603393aeb06f989c5cf06fc71b574052ac07c07915bf630e`. The accepted RC 3 differs only in the title field. Keep 4.8.0 and 4.9.0 available for rollback.

Preserve the visible UI, all assets, shortcuts, timing and the existing power profile. Graphics generation is outside this phase. Keep the existing version for planning and test-only commits. Target 4.9.1 for runtime changes.

## Work in order

1. **Protect current behavior.** Group the scenarios in `tests/menu.lua` by feature while preserving the shared firmware mocks and execution order. Exercise both sides of each tab boundary at rows 106 and 107, the last preview row 228, the first excluded row 229 and the first native shortcut row 155. Verify one preview advance per completed hold, cancellation on lost press, tab switch and sleep, and stale timer callbacks. Include the clock fallback and missing data.
2. **Isolate shared preview handling.** Move the block from `previewHoldMs` through `bindPreview` out of `lua/pages/data.lua` into `lua/preview.lua`. Include it before both consumers in the ordered section list in `build.py`. Preserve the single reusable touch object, one-second timing and cancellation. Keep rank and weather selection inside their pages.
3. **Name shared limits.** Keep tab edges and the exclusive preview end in `lua/theme.lua`. Reuse the preview end for the DATA divider. Define the active-minute and distance targets once for both quest progress and completion. Keep the existing level step size, rank thresholds and eight-hour REST behavior aligned with their tests. Avoid new per-render allocations and duplicate configuration.
4. **Review transitions.** Check navigation, terminal and sleep handlers for duplicate cleanup, particularly when leaving DATA or ENV, waking after four or five seconds and tapping SYS during boot. Remove only demonstrably redundant code. Retain the native shortcut hierarchy checks and subscription retry behavior.
5. **Update documentation and review the diff.** Record module ownership, test results and any measured size change. Exclude generated files, unrelated edits and diagnostics.

## Verification

Run the following checks after each independent change.

```sh
python3 -m unittest tests.test_config
python3 build.py --rc 1
```

Use the next candidate number for each distributed revision. For documentation and test changes, also run `python3 build.py` and compare the entire BIN with the baseline hash. For runtime changes, build twice, compare identical inputs byte for byte, and verify packed graphics and native records against 4.9.0. Review object counts after repeated navigation and keep timers, subscriptions and redraws within the existing behavior. Explain any growth before accepting it.

Before merging runtime changes, record passing CI and explicit owner acceptance on the Smart Band 9 Pro using Notify for Xiaomi. Check tabs with unread notifications, DATA and ENV holds, all four shortcuts, terminal entry and exit, sleep and wake, live values, animation and AOD.
