# Pip-Band 3000

A Fallout-inspired watch face for the **Xiaomi Smart Band 9 Pro**. Five tabs put your daily stats, weather and a few wasteland distractions behind a green CRT display. Every 1,000 steps earns a level. Your rank resets at midnight.

| STAT | SPEC | DATA |
| :---: | :---: | :---: |
| ![Clock, walking animation and activity shortcuts](docs/previews/STAT.png) | ![Seven attributes based on today's readings](docs/previews/SPEC.png) | ![Daily level, rank and quests](docs/previews/DATA.png) |
| **ENV** | **SYS** | **Always-on display** |
| ![Weather and daylight arc](docs/previews/ENV.png) | ![Battery and connection status](docs/previews/SYS.png) | ![Dim clock and date](docs/previews/AOD.png) |

*Rendered with sample data. The band uses its own font and animates the STAT screen.*

## Install

Tested on the Smart Band 9 Pro (336 × 480), firmware 2.1.59, with Notify for Xiaomi.

1. Open [builds from main](https://github.com/andi-di/pip-band-3000/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush) and choose a successful run. Sign in to GitHub to download its `pip-band-…` artifact.
2. Unzip the download and copy the `.bin` file to your phone.
3. In Notify for Xiaomi, open the watch face installer, select the file and sync it to the band.

An update replaces the previous Pip-Band face. Keep a working BIN in case you want to go back. If installation fails, check the band's free space. Build artifacts expire after 30 days. You can also [build from source](#build-from-source).

## On the band

Tap a tab to switch screens. Wake the display within five seconds to pick up where you left off. After a longer break you return to STAT.

- **STAT** — Tap KCAL, BPM, REST or RADS to open activity, heart rate, sleep or stress. REST counts whole hours toward an eight-hour goal. Seven hours shows 88%.
- **SPEC** — Endurance fills at 8 km. Intelligence is full up to a stress reading of 20 and drops to zero at 100. The number beside it is your stress reading.
- **DATA** — Complete your step goal, log 30 active minutes and walk 3 km. Hold the level or portrait for a second to preview the next rank.
- **ENV** — Follow the sun from dawn to dusk. Hold the temperature or picture for a second to cycle through the artwork. A dimmed picture marked NO SIGNAL is a preview. SIGNAL LOST means the weather code is missing or unknown.
- **SYS** — Check the battery, Bluetooth and Do Not Disturb. Try tapping SYS three times.

<details>
<summary>Inside the terminal</summary>

Tune the text radio or try the word puzzle. Each guess tells you how many letters are in the right place. Switch to MARK MODE to cross out candidates without spending an attempt. A win unlocks a file for the rest of the session.

</details>

## Build from source

You need Python 3.12, Pillow 10 or later and the Lua 5.4 shared library. On Ubuntu 24.04, run these commands from the repository root.

```sh
sudo apt install python3 python3-pil liblua5.4-0
python3 build.py --preview
```

The installable file is `build/PipBand-<version>.bin`. Open `build/overview.png` to see all six screens. Once the dependencies are installed, the build runs offline.

## Contributing

See the [graphics guide](graphics/README.md) to edit artwork and labels, or the [contribution guide](CONTRIBUTING.md) to test and submit a change. The [changelog](CHANGELOG.md) lists releases.

[Report a bug](https://github.com/andi-di/pip-band-3000/issues/new) with your band model, firmware, Pip-Band version and steps to reproduce it.

## License and fan project notice

Pip-Band 3000 is an unofficial, non-commercial fan project. It is not affiliated with, endorsed by or sponsored by Bethesda Softworks, ZeniMax Media or Microsoft.

The [MIT License](LICENSE) covers the project's original source code, including commercial use. It grants no rights to third-party characters, artwork, logos or trademarks, including Fallout, Vault Boy and Vault-Tec. See the [artwork notice](graphics/NOTICE.md) before reusing graphics, previews or compiled watch faces.
