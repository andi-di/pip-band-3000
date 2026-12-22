# Pip-Band 3000

- Keep code, comments, documentation, commit messages and watch face labels in English. Communicate with the project owner in German.
- Target the Xiaomi Smart Band 9 Pro at 336 × 480, firmware 2.1.59. Use Notify for Xiaomi for device testing.
- Show a preview before implementing visual changes. Preserve the walking animation, CRT effect and minimal always-on display.
- Keep the five tabs internal to the watch face. Ask before adding external app shortcuts.
- Display missing values as `--`. Keep simulated data in tests only.
- Run `python3 build.py` from the repository root after changes. Record hardware test results separately from simulation results.
- Track source files and required assets. Keep generated build products out of version control. Files under assets are required even when their extension is .bin.
