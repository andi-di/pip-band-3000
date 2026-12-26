# Contributing to Pip-Band 3000

The project uses a lightweight GitHub Flow: one stable branch (`main`), short-lived development branches and pull requests. The project owner communicates in German; repository content is in English.

## 1. Scope and plan

Agree on the requested behavior, the acceptance criteria and any known firmware limitations before coding. Show a preview and obtain approval before modifying the visual design. Ask before changing battery-sensitive runtime behavior, native layout, navigation, color configuration or external app actions.

Keep work focused on the agreed scope. Preserve the existing watch face ID and the working rollback build.

## 2. Branch and implement

Start from the latest verified `main`:

| Branch | Purpose | Example |
| --- | --- | --- |
| `feature/<topic>` | New functionality | `feature/weather-details` |
| `fix/<topic>` | Correct an existing defect | `fix/data-layout` |
| `chore/<topic>` | Tooling, tests or documentation | `chore/ci` |

Continue fixes and experiments for the same change on the same branch. Do not create a branch for every iteration. Keep unrelated work separate. If an experiment fails, remove its changes or close its PR; do not merge it into the active source tree.

## 3. Versions and test builds

Use semantic versions for future releases. The previously published `4.0` is the historical equivalent of `4.0.0`; its filename and bytes are deliberately preserved. Do not issue a redundant replacement merely to add a patch digit.

| Target version | Meaning |
| --- | --- |
| `4.0.1` | Backward-compatible bug fix |
| `4.1.0` | Backward-compatible functionality |
| `5.0.0` | Major or incompatible redesign |
| `4.1.0-rc.1` | First candidate for 4.1.0 |

Set the intended final version in `config.json` on the development branch. Do not change the watch face ID. Candidate numbers are a build option rather than repeated version edits in source control.

For example, with `version` set to `4.1.0`:

```sh
python3 -m unittest tests.test_config
python3 build.py --rc 1
# build/PipBand-4.1.0-rc.1.bin
```

Increase the candidate number for each locally distributed revision; CI derives it from its workflow run number. Each build produces one installable BIN, not multiple color variants. Keep the candidate's version, source commit and SHA-256 together. Share only the intended candidate, not intermediate resources or stale builds.

The normal release build is:

```sh
python3 build.py
# build/PipBand-4.1.0.bin
```

The candidate and final release must use the same approved source and packed runtime payloads, with only the version title differing. Do not rebuild a candidate from changed runtime source and treat the old approval as valid.

## 4. Validate and open a pull request

Open a draft PR early when useful. Before requesting acceptance:

- Run the metadata unit tests and the normal build checks (menu simulation, data handling, asset references, animation records, phosphor palettes and image geometry).
- Review the diff for unwanted design changes, dead code, unused resources, diagnostic leftovers and regressions.
- Compare artifact size with the previous release; justify any growth. Review additional timers, redraws, subscriptions and interactions for power impact; host checks do not measure actual battery life.
- Check that the README, changelog and tests match the change. Document unresolved firmware limitations.

### README previews

Run `python3 build.py --preview` before submitting a feature. Add `--rc N` for a candidate. Review `build/overview.png` and commit only changed screen PNGs from `docs/previews/` with the feature. README links stay fixed. A second run with identical pixels leaves the files untouched. Run `python3 -m unittest tests.test_config tests.test_graphics tests.test_preview` before opening the PR.

STAT and AOD use the native layouts and a still frame from each animation. The other screens run the compiled Lua with the fixed readings in `tests/preview.json`. A host adapter captures visible widgets and approximates device text with a bitmap font. Previews do not test physical touches, animation timing, power use or firmware rendering. Avoid changing the fixture for unrelated features.

CI renders the gallery on every PR and every push to main. It rejects missing or stale PNGs before merge. When screens change, the screen-changes artifact shows the previous image, current image and absolute pixel difference from left to right. The checks run with read-only permissions. Never commit generated BIN files, intermediate graphics or comparison sheets.

GitHub Actions runs on PRs into `main`, pushes to `main` and manual dispatches. It installs Lua 5.4 and Pillow, runs the checks, builds twice and verifies byte-for-byte reproducibility. Non-main runs generate an RC artifact. The workflow retains one installable BIN in its artifact for 30 days. A green check does not imply hardware acceptance.

## 5. Test on hardware and accept

Provide one candidate to the project owner for installation with Notify for Xiaomi on the Smart Band 9 Pro (currently firmware 2.1.59). Record:

- Candidate version, SHA-256, PR/source commit and CI run if applicable.
- Device, firmware and installer.
- Installation result and the owner's explicit feedback against the acceptance criteria.
- Regression checks relevant to the change (STAT, all tabs, real data, animations, sleep/wake, AOD and touch routing).
- Any remaining issue or test that could not be performed.

Do not claim hardware acceptance based on a host simulation. No runtime, visual or packed-resource change may merge before the owner explicitly accepts it. Tooling/docs-only changes may bypass a new hardware test only if building the existing version yields a byte-identical BIN. The historical 4.0 build was published before this policy and still has its device test marked pending.

If the owner rejects the candidate, fix it on the same branch and repeat the checks. If `main` changes after the candidate was built, update the branch from `main` and revalidate the integrated result; ask for renewed hardware acceptance if the installed payload changed.

## 6. Merge, release and retire

After passing CI and receiving acceptance, update the PR with the evidence and review its final diff. Merge into `main` without rewriting history. Verify the resulting release build, compare its runtime payload with the accepted RC, and retain the exact approved BIN and previous working BIN for rollback. Update the changelog and include the version, commit and checksum when sharing the release. Create a version tag/release when the authenticated Git interface supports it; otherwise record the release commit explicitly.

Retire the merged branch after confirming its commits are reachable from `main`. Do not delete unmerged work without the owner's approval or silently discard user changes. If deletion is unavailable, state that it is pending and provide the branch names. Historical experiment commits may remain reachable without retaining their branch names.

Recommended GitHub settings: require a pull request and the **Build and verify** status check on `main`, disallow force pushes and enable automatic deletion of merged head branches where available. Owner hardware acceptance remains a PR checklist requirement; CI cannot verify it. If access or plan limitations prevent enforcing these settings, follow the process manually.
