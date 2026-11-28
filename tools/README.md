# Soundpack conversion

`convert_soundpacks.py` imports timed soundpack recordings into the existing
OmaVibes format: `defines` maps Linux evdev key codes to individual WAV files.
It requires Python 3 and FFmpeg. No plugin installation or network access occurs.

## Three-pack trial

```bash
python3 tools/convert_soundpacks.py \
  --source '/home/azeem/Downloads/omavibes new sound/sound for the new update' \
  --output '/home/azeem/Downloads/omavibes new sound/converted-samples'
```

The output must not already exist. The samples are iPhone Keyboard, PS5, and
Vexora 87 (`r1-d0a67bdb`), covering WAV, MP3, and OGG inputs. Folder IDs are kept
for traceability; the new display names are written into `config.json`.

For another selection, use `--names names.json` with a JSON object mapping
source folder IDs to display names. The five user-selected names are protected.
`soundpack-names.json` supplies all 88 names. The invented names are not claims
about the physical keyboards recorded. To convert all packs with a 2x boost:

```bash
python3 tools/convert_soundpacks.py \
  --source '/home/azeem/Downloads/omavibes new sound/sound for the new update' \
  --output '/home/azeem/Downloads/omavibes new sound/converted-all-boosted' \
  --names tools/soundpack-names.json --gain 2 --jobs 4
```

The converter decodes each source once into PCM 16-bit WAV, preserving its
sample rate and channel count, and extracts the configured millisecond ranges
at the nearest sample boundary. By default it does not change volume or pitch.
`--gain 2` doubles amplitude (about +6 dB), with peaks limited to 95% to prevent
clipping. This does not promise twice the perceived loudness or equal loudness
across packs. Limiter delay is compensated to preserve section alignment.
Repeated references to the same section share one output clip.

## Multiple sections and provenance

The current OmaVibes runtime supports one recording per key. Where a source
defines several sections for a key, **only the first section is assigned**.
Every additional section is still exported. The source configs do not establish
whether these represent alternatives, key releases, or something else, so the
converter does not concatenate or randomly select them.

Each pack includes:

- `config.json`: new display name and compatible physical-key mappings.
- `clip-*.wav`: all extracted sections, including unassigned extra sections.
- `source-config.json`: unchanged original configuration, including attribution.
- `conversion-report.json`: source hashes, exact clip boundaries, assignments,
  extra sections, and any unresolved keys.

The collection also includes `summary.json`. Unknown key names are preserved
in reports and their clips are extracted, but no key code is guessed. Standard
names win over known aliases (for example `Delete` over `Del`); both clips are
preserved and the choice recorded. Unrecognized conflicts and invalid timings
stop conversion. Up to 50 ms of missing compressed-file tail padding may be
restored as silence only when container duration confirms the boundary. Each
repair is recorded. Output is staged
and published only when the entire selected collection succeeds.

These are sample conversions pending listening tests. In particular, compare
Enter, Space, Backspace, arrows and numpad sounds, and review keys with extra
sections before importing the full collection. This tool does not register new
packs in the OmaVibes interface.

## Tests

```bash
python3 -B -m unittest discover -s tests -p test_soundpack_converter.py
```

Tests cover exact output samples, separate Enter/numpad Enter mappings,
preservation of extra sections and source metadata, deduplication, invalid
timings, and rejecting audio paths outside the source pack.
