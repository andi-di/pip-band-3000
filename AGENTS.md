# Pip-Band 3000

## Project rules

- Keep code, comments, documentation, commit messages and watch face labels in English. Communicate with the project owner in German.
- Target the Xiaomi Smart Band 9 Pro at 336 × 480, firmware 2.1.59. Use Notify for Xiaomi for device testing.
- Preserve the native STAT screen, walking animation, CRT effect, consistent green phosphor theme and minimal always-on display unless the owner explicitly approves a change.
- Keep the five tabs internal to the watch face. Do not reintroduce external app shortcuts or color configuration without approval.
- Display missing values as `--`. Keep simulated data in tests only.
- Do not introduce new polling, recurring timers, extra subscriptions or avoidable asset growth. Explain any expected power or storage impact and ask before accepting a regression.
- Track source files and required assets. Keep generated build products out of version control. Track the PNG sources and manifests in graphics/. Regenerate RLE and BIN resources under build/assets/.

## Required development workflow

Follow [CONTRIBUTING.md](CONTRIBUTING.md) for all work, regardless of the development tool or model.

1. Agree on the scope and acceptance criteria. Present a preview and wait for approval before implementing visual changes.
2. Check the current remote `main` and start one `feature/`, `fix/` or `chore/` branch from it. Keep successive attempts for the same change on that branch. Do not overwrite another contributor's changes.
3. Make focused changes and review the diff. Remove superseded code, resources and diagnostic instrumentation.
   Run `python3 build.py --preview` for every feature and include changed README images from docs/previews/ in the same PR. Leave unchanged images alone.
4. Run `python3 -m unittest tests.test_config` and `python3 build.py --rc N` using a positive candidate number. Check resource integrity, output size and relevant regression tests. Report simulation and hardware test results separately.
5. Present a single installable candidate with its version, commit and SHA-256. Wait for explicit owner acceptance on the target band before merging any runtime, visual or packed-resource change. A successful host simulation is not device acceptance.
6. Open or update the pull request; record acceptance evidence and require passing CI before merging. Do not merge rejected, untested or unrelated changes. Revalidate if the accepted source or base changes. Tooling/docs-only changes may skip device testing only when the current release BIN is proven byte-identical.
7. Update the changelog and target version as appropriate. After merge, verify the release build, preserve a rollback artifact and delete the merged branch when permissions allow. Report any blocked action instead of pretending it succeeded.

Keep `main` stable. Do not add a permanent integration branch. Never force-push `main`.
