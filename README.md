# OmaVibes 2.0: Typing Sound Effects and Stats
OmaVibes brings typing sound effects and local stats to the Omarchy bar. Choose from 139 soundpacks with mechanical keyboard clicks, soft ASMR, musical tones, and playful effects.

---

<img width="1672" height="941" alt="preview" src="https://github.com/user-attachments/assets/111b2184-2798-4d72-9fbb-856a07cc3771" />


https://github.com/user-attachments/assets/1af267b1-29c0-4423-8530-0c5b8d533819


<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/83c98e4f-1c3f-4a95-ab12-eb784362f163" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/d51305f9-45ac-4624-a16e-c33c190d1334" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/3b836e01-9d52-4ed9-8071-9ede513d5c49" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/936556ba-b6a0-4aa0-b010-20ef3193cce9" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/f3522a35-2158-40ef-a1a7-570f9ba1a2cd" />

`Note: Enable sound in the above preview video`

---
> I didn't originally plan on releasing this.
>
> I created OmaVibes because I wanted cozy typing sounds while typing, but I couldn't afford a mechanical keyboard sound setup. So I decided to build my own solution.
>
> OmaVibes originally started with a Walker-based implementation, and eventually evolved into an Omarchy plugin with a proper bar interface, soundpack browser, search, random playback, per-pack volume control, persistent settings, and built-in typing stats and analytics.
>
> Hopefully you enjoy it.


## What is OmaVibes?
OmaVibes is an Omarchy bar widget that plays cozy typing sound effects whenever you type.

It includes 139 bundled soundpacks, favorites, four sound variation modes, optional release sounds, per-pack volume, a typing profile, and local activity charts.

OmaVibes uses **wayvibes** as its typing sound runtime. It listens for keyboard input and plays the selected sound effects while you type. The required runtime is bundled with OmaVibes, so no separate `wayvibes` installation is required.

---
## Features

* **Omarchy bar integration** — Open OmaVibes directly from the top bar.
* **139 soundpacks** — Mechanical keyboard, soft ASMR, musical, and playful typing effects.
* **Soundpack browser** — Browse the available soundpacks from one panel.
* **Search** — Filter soundpacks instantly by name.
* **One-click playback** — Select a soundpack to start playing it immediately.
* **Random playback** — Pick a random soundpack from the available collection.
* **Turn Off** — Stop the currently playing typing sounds.
* **Volume control** — Adjust the volume from 1 to 10.
* **Per-pack volume** — Each soundpack remembers its own volume setting.
* **Persistent settings** — Soundpack and volume settings are preserved across shell restarts.
* **Profile** — See your lifetime typing progress, current rank, progress toward the next rank, personal records, and completed achievements.
* **Gamified ranks** — Lifetime words typed determine your rank, with increasingly difficult tiers to climb.
* **Achievements** — Unlock typing milestones based on lifetime words, key presses, typing days, and streaks.
* **Detailed analytics** — Explore daily, weekly, monthly, and lifetime typing statistics.
* **Key analytics** — See your most-used keys, key frequency, keyboard usage, and other typing statistics.
* **Theme-aware interface** — Uses Omarchy/Quickshell styling and the active bar font and theme colors.
* **Local analytics** — Typing statistics stay on the device, and the actual text you type is never stored.
* **Bundled runtime** — Includes the `wayvibes` executable and bundled soundpacks, so a separate `wayvibes` installation is not required.

## Requirements

* **Omarchy 4 (Quattro)**
* A working Quickshell-based Omarchy shell
* Keyboard input access for `wayvibes`

### Keyboard Input Access

Depending on your system configuration, `wayvibes` may require your user to be part of the `input` group:

```bash
sudo usermod -aG input $USER
```

Log out and back in after changing the group.

## Installation

### From the Omarchy Plugin Marketplace

Once OmaVibes is published:

```bash
omarchy plugin add mshareef-git.omavibes --enable
```

### From GitHub

Clone the repository into the Omarchy plugin directory:

```bash
git clone https://github.com/mshareef-git/omavibes.git \
  ~/.config/omarchy/plugins/omavibes
```

Validate the plugin:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/omavibes
```

Enable the plugin on the right side of the bar:

```bash
omarchy plugin enable mshareef-git.omavibes right
```

Restart the shell if necessary:

```bash
omarchy restart shell
```

## Usage

Click the OmaVibes keyboard icon in the Omarchy top bar.

### Keyboard input

Use the settings cog in the top-right corner of the panel to choose which
keyboard OmaVibes listens to. It lists every keyboard-capable input device,
including virtual keyboards. OmaVibes saves a stable `/dev/input/by-id` path
when one is available, then uses that selection the next time playback starts.

### Search

Use the search field to filter the available soundpacks by name.

### Play a Soundpack

Click a soundpack to start playing it. Click the active pack again to turn it off.
Search is focused whenever the panel opens. After choosing a pack, typing no
longer edits Search. Clicking the active pack again or pressing Turn Off returns
focus to Search; you can also click Search manually to resume filtering.

The currently selected soundpack is highlighted and marked with a check.

### Profile

Open **Profile** for your rank, progress toward the next tier, current and best
streaks, personal records, and lifetime totals. **Within reach** highlights an
unfinished milestone; expand the milestone grid to see all twelve achievements.
Words and typing time are estimates, while key counts represent physical key-down
events. The player footer remains available while browsing.

### Activity

Open **Activity** for two views:

* **Overview** — Working Week / Month / Year controls, period navigation, estimated
  word and typing-time totals, active days, a hoverable trend chart, and personal
  comparisons. Future days are excluded from averages. Comparisons use matching
  elapsed portions of the two periods.
* **Letter Lab** — A hoverable and selectable donut showing the five most-used
  letter keys plus Other, a top-ten leaderboard, a log–log rank-frequency curve,
  top-five share, and Shannon entropy. These are explicitly **lifetime A–Z physical
  key counts**; the Overview date filter does not apply to them.

The GitHub-style activity calendar shows a complete year with month labels and
past-year navigation. Hover a day for its estimated words and typing time; click
it to inspect that month in Overview. Color intensity is relative to the selected
calendar year.

The Guide in Settings covers playback, sound controls, Activity/Profile, measurements and privacy, and troubleshooting. Measurement explanations are kept there rather than repeated on each dashboard.

Page entrances, chart changes, hover feedback, and progress meters use brief
animations and respect Omarchy's reduced-animation setting. The interface adapts
to the active theme and available panel size.

### Privacy

OmaVibes stores aggregate statistics such as word totals, typing time, and key-press counts.

It does **not** store the actual text you type, typed sentences, key sequences, or per-key timestamps.

Analytics are stored locally on the device.

### Random

Click **Random** to choose a random soundpack.

Use Settings → Random playback to choose all soundpacks or favorites.

### Turn Off

Click **Turn Off** to stop the currently playing typing sounds.

### Appearance

Settings → Appearance switches live between Colorful (default) and Classic.
Colorful uses solid theme accents for actions and categories, with restrained
gradients for charts, progress, and higher achievement ranks;
The Colorful heatmap uses a blue–cyan–green–yellow activity scale from the theme.
Classic keeps the single-accent interface. The choice is saved across restarts.

### Volume

Use the slim volume bar to set a level from 1 to 10. Click, drag, scroll, or use
arrow keys while it is focused. In Colorful mode, a thin track blends three main theme colors smoothly; Classic uses
a single theme accent.
The gradient stays fixed as the volume reveals more of it; the unused track is
muted. A small rectangular handle appears on hover or keyboard focus. All
corners stay sharp, with no permanent labels or numbers.
The displayed level maps to twice the original output gain: level 10 now uses
gain 20, giving twice the previous maximum signal amplitude.

Each soundpack remembers its volume. Changes apply live without restarting playback.
Pack levels are balanced at load time, and stereo-linked peak protection prevents
overlapping sounds from hard clipping. Your system application volume also affects
Wayvibes independently of this slider.

### Key Release Sound

Open **Settings → Key Release Sound** and choose **On** to add a simulated
release sound for every key, including Space, Enter, Backspace, and modifiers.
Only high-confidence two-click recordings are split in memory: key-down
plays the first part, and key-up plays the later click. Uncertain recordings keep their complete key-down sound and reuse
an audible portion for release. Long simulated releases are limited to 250 ms with
a smooth tail fade, instead of replaying an entire musical note. Releases retain their natural decay with a
short end fade, rather than a fixed 45 ms cutoff. Their volume is 70%, with
bounded level compensation for quieter recorded upstrokes. It works with all variation modes.
The preference is saved, applies live, and defaults to **Off**. Releases do not
add to typing statistics. No extra recordings are generated.

### Sound Variation

Open **Settings → Sound Variation** to choose a mode:

* **Classic (Default)** — Keeps the original sample mapping and pitch. Shared loudness balancing and output protection still apply.
* **Round Robin** — Cycles sequentially through compatible ordinary-key recordings.
* **Dynamic** — Keeps each key's original recording and varies pitch by up to ±7% and volume by up to ±8%.
* **Natural** — Shuffles compatible recordings without immediate repetition and applies the same pitch and volume variation.

This preference is saved globally and applies during playback without restarting,
normally within 250 ms of saving. Special keys retain their original playback.
Packs with only one compatible recording reuse it; Dynamic and Natural can still
vary its pitch and volume. No additional audio files are generated.

## Soundpacks

OmaVibes includes the bundled soundpacks inside the `packs/` directory.

The soundpacks are included with the plugin so OmaVibes works immediately after installation without requiring users to download additional soundpacks.

### Custom Soundpacks

OmaVibes also supports user soundpacks through:

```text
~/wayvibes/<pack-name>/
```

A custom soundpack can contain the audio files required by `wayvibes` together with its `config.json`.

When a matching user soundpack exists, OmaVibes prefers its mappings and recordings.
Missing recordings fall back individually to the bundled pack. Explicit null or
empty mappings remain silent.

## How It Works

OmaVibes is implemented as an Omarchy bar widget using Quickshell.

```text
BarWidget.qml
    |
    +-- Panel.qml
          |
          +-- OmaVibesState.qml
                  |
                  +-- Soundpack selection
                  +-- Search and filtering
                  +-- Random playback
                  +-- Volume control
                  +-- Profile and rank progression
                  +-- Typing statistics
                  +-- Key analytics
                  +-- Persistent settings
                  +-- wayvibes process control
```

The bundled `wayvibes` executable is located at:

```text
bin/wayvibes
```

The bundled soundpacks are located at:

```text
packs/
```

OmaVibes stores its persistent plugin state at:

```text
~/.local/state/omarchy/omavibes.json
```

Typing analytics are stored at:

```text
~/.local/state/omarchy/omavibes-analytics.json
```

## Repository Structure

```text
omavibes/
├── BarWidget.qml
├── Panel.qml
├── OmaVibesState.qml
├── manifest.json
├── qmldir
├── README.md
├── LICENSE
├── preview.png
├── bin/
│   └── wayvibes
├── packs/
│   └── <soundpacks>/
└── third_party/
    └── wayvibes/
```

## Development

From the plugin directory, validate the plugin with:

```bash
omarchy plugin validate .
```

Run QML linting against the Omarchy shell:

```bash
qmllint -I "$OMARCHY_PATH/shell" \
  BarWidget.qml \
  Panel.qml \
  OmaVibesState.qml
```

After making changes, restart the Omarchy shell:

```bash
omarchy restart shell
```

Rebuild the bundled Wayvibes runtime when changing its source:

Building requires a C++17 compiler, `make`, `libevdev`, and the
`nlohmann-json` development headers. The release workflow installs these
dependencies separately; a JSON library copy is not bundled in the source.

```bash
./third_party/wayvibes/build.sh
```

Run the regression checks after rebuilding:

```bash
python3 tests/test_audio.py
python3 tests/test_analytics.py
```

The audio checks use a simulated keyboard and temporary state files, without
accessing a real keyboard or playing sounds. The analytics checks require
Qt 6 `qmltestrunner` and the QtTest QML module.

### Before Publishing

Test the following:

* Bar icon appears correctly
* Panel opens and closes correctly
* Profile opens correctly
* Stats opens correctly
* Soundpack selection works
* Search filtering works
* Random playback works
* Turn Off works
* Volume control works
* Per-pack volume is preserved
* Typing statistics update correctly
* Key analytics update correctly
* Rank progress updates correctly
* Completed achievements appear correctly
* Shell restart does not break the plugin
* Plugin can be disabled and enabled again
* Plugin can be removed cleanly

## Removal

Disable the plugin:

```bash
omarchy plugin disable mshareef-git.omavibes
```

Remove the plugin:

```bash
omarchy plugin remove mshareef-git.omavibes
```

Removing the plugin does not remove user data stored outside the plugin directory, such as:

```text
~/.local/state/omarchy/omavibes.json
~/.local/state/omarchy/omavibes-analytics.json
~/wayvibes/
```

These can be removed separately if no longer needed.

## Credits

Built for Omarchy Quattro.

Omarchy: [https://omarchy.org/](https://omarchy.org/)

## License

OmaVibes is licensed under the MIT License.

See `LICENSE` for the complete license text.
