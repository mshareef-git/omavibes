# OmaVibes 

>**Typing sound effects and analytics** for the Omarchy bar. Choose from **139 soundpacks**, ranging from cozy mechanical keyboard clicks and soft ASMR to musical tones and playful effects. **Save your favorites** and **track your typing habits** without recording what you type.
---


<img width="1672" height="941" alt="preview" src="https://github.com/user-attachments/assets/4311bfae-62b1-4724-8c88-8a917f41260d" />

https://github.com/user-attachments/assets/3a2040bd-58ee-43e9-b1c4-f5e99854bda5

`Note: Enable sound in the above preview video`

---
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/b3c62db9-a951-4ac1-aefc-c272800023ec" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/ba3fa96b-1f46-4b85-a8a1-069138f21efc" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/02e9b9d5-405f-4127-91fe-6eff1833e831" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/d4c78dc5-85e6-49a4-aace-8c537ea97bfe" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/cf08e24e-5341-406a-9f66-66467803e937" />


## About

OmaVibes started as a way to enjoy cozy keyboard sounds without buying another
keyboard. It grew from a Walker-based selector into a native Omarchy bar plugin
with a searchable sound library, sound variation, and local typing stats.

The bundled **Wayvibes** runtime handles keyboard input and audio. You do not
need a separate Wayvibes installation.

## Features

- **139 bundled soundpacks:** mechanical keyboards, typewriters, soft ASMR,
  musical tones, and playful effects.
- **Favorites and search:** heart packs, filter to favorites, and find packs by name.
- **Random playback:** choose from the whole library or just your favorites.
- **Four sound modes:** Classic, Round Robin, Dynamic, and Natural.
- **Optional release sounds:** add a key-up sound, including special keys.
- **Per-pack volume:** levels 1–10, remembered for each pack and adjustable live.
- **Colorful or Classic appearance:** active Omarchy theme colors, sharp corners,
  and short animations that respect the shell's animation setting.
- **Separate Profile and Activity pages:** lifetime ranks and milestones,
  period comparisons, a yearly activity calendar, and letter-frequency charts.
- **Local statistics:** aggregate counts and estimates stay on your device;
  typed content is never stored.
- **Built-in guide:** usage, sound controls, measurements, and troubleshooting
  are available in Settings.

## Requirements

- Omarchy 4 with its Quickshell-based shell and plugin support.
- Permission to read the keyboard input device you select.

The executable and soundpacks are included. Build dependencies are only needed
when compiling the runtime yourself.

## Installation

Add the repository and enable the plugin:

```bash
omarchy plugin add https://github.com/mshareef-git/omavibes.git --enable
```

Alternatively, clone it yourself:

```bash
git clone https://github.com/mshareef-git/omavibes.git \
  ~/.config/omarchy/plugins/omavibes
omarchy plugin validate ~/.config/omarchy/plugins/omavibes
omarchy plugin enable io.github.mshareef-git.omavibes right
```

User plugin files reload automatically. If the icon does not appear, restart
the shell:

```bash
omarchy restart shell
```

### First launch: no sound?

Open OmaVibes, then use the cog **at the bottom of the panel** to open
**Settings → Keyboard input**. Choose the keyboard you actually type on, select
a soundpack, and test a few keys. Virtual keyboards may also appear in the list.

If your user does not have input-device access, add it to the `input` group:

```bash
sudo usermod -aG input "$USER"
```

Reboot after changing group membership, or fully log out and back in. Restarting
only the shell does not refresh your login's group membership. Reopen OmaVibes
and select your keyboard again if necessary.

Also check your system mute state, output device, and Wayvibes application volume.
Read any playback error shown in the panel. **Settings → Guide** contains the
in-app troubleshooting steps.

## Everyday use

Open OmaVibes from its keyboard icon in the bar.

- Search is focused when the panel opens. Type a name to filter the list.
- Select a pack to start playback. Focus leaves Search so you can type to test it.
- Select the active pack again, or press **Turn Off**, to stop playback and return
  focus to Search.
- Heart a pack to save it. The heart beside Settings filters the list to favorites.
- Press **Random** to choose a pack. Set its source under **Settings → Random playback**.

The selected pack is highlighted and checked. The player footer shows the
current pack while you browse Profile or Activity.

### Volume

Click, drag, or scroll on the slim bar to set a level from **1 to 10**. With the
control focused, use the arrow keys, Home, or End. The rectangular handle appears
on hover or keyboard focus; a tooltip shows the level without permanent labels.

In Colorful appearance, the track blends three main colors from your theme:
blue, cyan, and green. Classic uses one accent color. The gradient stays fixed
across the track as the volume reveals more of it.

Each pack remembers its volume. Changes apply live. Pack loudness is balanced,
and peak protection limits distortion during overlapping playback. Your system's
Wayvibes application volume is a separate control.

## Settings

### Appearance

Choose **Colorful (Default)** or **Classic**. The choice is saved and applies live.

Colorful uses solid theme accents for navigation, favorites, and chart categories.
Charts and progress bars use restrained gradients; higher ranks can use a gradient
badge. The activity calendar uses four theme-derived colors for increasing activity.
Classic keeps a single theme accent, including the volume slider.

Both modes follow the active Omarchy theme and retain neutral backgrounds,
readable text, and sharp corners.

### Sound Variation

| Mode | Playback |
| --- | --- |
| **Classic (Default)** | Original sample mapping and pitch. |
| **Round Robin** | Sequentially cycles through compatible ordinary-key samples. |
| **Dynamic** | Keeps the original mapping; varies pitch by up to ±7% and volume by up to ±8%. |
| **Natural** | Shuffles compatible samples without immediate repetition, with the same pitch and volume variation. |

Variation preserves special-key mappings, including Space, Enter, and Backspace.
Packs with one compatible sample reuse it; Dynamic and Natural can still vary its
pitch and volume. Loudness balancing and output protection apply in every mode.

The mode is saved globally and changes during playback, normally within 250 ms.
No additional audio files are generated.

### Key Release Sound

Off by default. Turn it on to add a release sound for every key, including Space,
Enter, Backspace, and modifiers.

Confidently detected two-click recordings are split in memory into press and
release portions. Other recordings retain their full press sound and use a
simulated release. Long simulated releases are shortened and faded rather than
replaying a complete musical note. Releases use a 70% base level with compensation
for quiet recorded upstrokes.

The setting works with all variation modes, is saved, and applies live. Key releases
do not add to typing statistics.

### Tracking

Choose whether to collect stats **only while sounds are playing** or **always**,
including when sound playback is off. The default is to track only while sounds
are playing. Tracking controls live in Settings rather than on the Activity page.

### Guide

The built-in guide covers playback, sound settings, Profile and Activity,
measurement definitions, privacy, and troubleshooting.

## Profile and Activity

**Profile** shows your lifetime totals, current rank, next-tier progress, streaks,
and personal records. **Within reach** highlights an unfinished milestone.
Expand the milestone grid to view all twelve achievements.

Activity opens with a compact QWERTY map of lifetime letter usage. Brighter keys
are used more; hover or select a key for its count and share.

**Activity → Overview** includes Week, Month, and Year views, period navigation,
Words / Time charts, active days, and comparisons against matching elapsed periods.
Future days are excluded from averages. The yearly calendar supports past years,
month labels, day tooltips, and clicking a day to open its month. Calendar color
levels are relative to the selected year.

**Activity → Letter Lab** uses lifetime A–Z key counts. It includes a selectable
donut of the five most-used letters plus Other, a top-ten leaderboard, a log–log
rank-frequency chart, top-five share, and Shannon entropy. The Overview date filter
does not apply to Letter Lab.

### What the numbers mean

Word totals and typing time are estimates based on keyboard activity. Key counts
represent physical key-down events. OmaVibes does not read your text to measure
actual words or writing quality. Detailed definitions are in **Settings → Guide**.

### Privacy and stored data

OmaVibes stores aggregate statistics locally. It does not store typed text,
sentences, key sequences, or per-key timestamps.

| File | Purpose |
| --- | --- |
| `~/.local/state/omarchy/omavibes.json` | Pack selection, volume, favorites, appearance, and sound preferences. |
| `~/.local/state/omarchy/omavibes-analytics.json` | Aggregate typing statistics. |
| `~/.local/state/omarchy/omavibes-analytics-mode` | Tracking preference. |
| `~/.config/wayvibes/input_device_path` | Selected keyboard device. |

## Soundpacks

Bundled recordings and `config.json` mappings live under `packs/`.

You can override a bundled pack with matching files under:

```text
~/wayvibes/<pack-folder>/
```

Use the pack's folder name, which may differ from its display name. Matching user
mappings and recordings take precedence. Missing recordings fall back individually
to the bundled pack; explicit null or empty mappings stay silent. Custom folders
do not automatically add new entries to the browser's built-in pack list.

See [tools/README.md](tools/README.md) for the recording conversion tools.

## Development

The UI is QML, with JavaScript helpers for analytics, guide content, and theme
palettes. `OmaVibesState.qml` manages preferences, playback, and aggregate stats.
The C++ audio runtime lives under `third_party/wayvibes/src/`; the distributed
executable is `bin/wayvibes`.

```text
omavibes/
├── BarWidget.qml          # Bar entry point
├── Panel.qml              # Sound browser and settings
├── OmaVibesState.qml      # Playback, preferences, and stats
├── AnalyticsView.qml      # Profile and Activity
├── AnalyticsData.js       # Calendar and statistics helpers
├── GuideData.js           # In-app guide
├── VolumeBlocks.qml       # Continuous volume slider
├── VolumePalette.js       # Theme palette helpers
├── ThemeGradient.qml      # Shared gradient stops
├── ThemeIcon.qml          # Achievement badge rendering
├── manifest.json
├── qmldir
├── bin/wayvibes
├── packs/
├── tests/
├── tools/
└── third_party/wayvibes/
```

Validate the plugin from the repository directory:

```bash
omarchy plugin validate .
```

User plugin files under `~/.config/omarchy/plugins/` reload on save. Changes in a
separate development checkout must be copied into the installed plugin to appear.

### Build the audio runtime

Requires a C++17 compiler, `make`, `libevdev`, and `nlohmann-json` development headers.

```bash
./third_party/wayvibes/build.sh
```

The build script updates `bin/wayvibes`. Generated object files under
`third_party/wayvibes/.build/` are ignored by Git.

### Run checks

```bash
python3 tests/test_dashboard.py
python3 tests/test_playback_ui.py
python3 tests/test_analytics.py
python3 tests/test_audio.py
python3 tests/test_variation.py
python3 tests/test_soundpack_converter.py
```

QML checks require Qt 6 `qmltestrunner` and QtTest. Gradient badge rendering uses
Qt5Compat GraphicalEffects. Audio checks use simulated input and temporary files;
they do not read a real keyboard or play sounds. The conversion tools require FFmpeg.

Before a release, also check real keyboard playback, theme switching, both
appearance modes, favorites, search focus, sound variation, release sounds,
per-pack volume, analytics, and persistence across a shell restart.

## Removal

```bash
omarchy plugin disable io.github.mshareef-git.omavibes
omarchy plugin remove io.github.mshareef-git.omavibes
```

Removing the plugin leaves preferences, analytics, the keyboard selection, and
custom packs outside the plugin directory intact. Remove those separately only
if you also want to discard that data.

## Credits and license

Built for [Omarchy](https://omarchy.org/). OmaVibes includes its Wayvibes runtime
source under `third_party/wayvibes/`.

Licensed under the MIT License. See [LICENSE](LICENSE).
