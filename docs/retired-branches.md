# Retired development branches

Version 4.0 is based on M3.9 (the native STAT/AOD screens and M3.6 detail-page fixes, without native app shortcuts).

The experiment histories are retained as parents or ancestors of an archival merge on `main`. Its tree is identical to M3.9: no rejected experiment files are reintroduced. The branch names below are no longer needed for development and can be deleted after verifying their tips are still ancestors of `main`.

| Branch | Final commit | Outcome |
| --- | --- | --- |
| `m31-compat` | `f0aa9641078f570882a422b4f41122bb32ad166c` | Installer compatibility investigation; superseded by working builds. |
| `m32-native-styles` | `f20d1eb647091f6730d28c7a6a9165b2fa4d76f2` | Native color configuration prototype; too large. |
| `m33-style-assets` | `61c6e3cb38e218a6bd0baf2cc26b998f469acfa1` | Style-specific assets; inconsistent detail colors or navigation on the device. |
| `m36-detail-fixes` | `8d87e0c7d4b7ee8488099787c3569380f9c64750` | Accepted detail-page layout and layering fixes, retained in 4.0. |
| `m37-stat-shortcuts` | `68c56274df948064ced663f439b768c9c1daa533` | Shortcut and touch shield experiment; no reliable STAT-only routing. |
| `m38-host-touch` | `6930ce116a7ba55401389a2e2e15aebf7bae247b` | Host touch experiment; no reliable shortcut routing. |
| `diagnostic-d1` | `30296ae0fdb31b58b485e53e83c9e9ad054bfa42` | Device reported N=13, GEO=13, HIT=0/4; no dependable native hit-target mapping. |

Keep `main` as the single active development line. If a new branch is required, start it from the current `main`, test it, merge it and retire it when finished.
