#!/usr/bin/env python3
"""Convert timed soundpacks to OmaVibes WAV packs without modifying originals.

python3 tools/convert_soundpacks.py --source PATH --output NEW_PATH
The default selection is three samples. Extra timing sections are preserved,
but only the first is assigned: the current runtime takes one file per key.
Requires ffmpeg. Uses no network and never executes files from soundpacks.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import math
from pathlib import Path
import shutil
import subprocess
import tempfile
import wave


SAMPLE_NAMES = {
    "r1-585ee03f": "iPhone Keyboard",
    "r1-f6c655bb": "PS5",
    "r1-d0a67bdb": "Vexora 87",
}
FIXED_NAMES = {
    "r1-585ee03f": "iPhone Keyboard",
    "r1-0e3a8e21": "Bubble Wrap",
    "r1-77c91d93": "MacBook Keyboard",
    "r1-f6c655bb": "PS5",
    "r1-dc9aacca": "Cat",
}
ALIASES = {"Del": "Delete", "Ins": "Insert", "Break": "Pause", "KanaMode": "HiraganaKatakana"}

# Physical Linux evdev codes, not ASCII or Mechvibes scan codes.
KEY_CODES = dict(zip(
    ["Key" + c for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ"],
    [30, 48, 46, 32, 18, 33, 34, 35, 23, 36, 37, 38, 50,
     49, 24, 25, 16, 19, 31, 20, 22, 47, 17, 45, 21, 44],
))
KEY_CODES.update({"Digit" + str(i): 11 if i == 0 else i + 1 for i in range(10)})
KEY_CODES.update({"F" + str(i): i + 58 for i in range(1, 11)})
KEY_CODES.update({"F11": 87, "F12": 88})
KEY_CODES.update({"F" + str(i): i + 170 for i in range(13, 25)})
KEY_CODES.update({
    "Escape": 1, "Minus": 12, "Equal": 13, "Backspace": 14,
    "Tab": 15, "BracketLeft": 26, "BracketRight": 27, "Enter": 28,
    "ControlLeft": 29, "Semicolon": 39, "Quote": 40, "Backquote": 41,
    "ShiftLeft": 42, "Backslash": 43, "Comma": 51, "Period": 52,
    "Slash": 53, "ShiftRight": 54, "NumpadMultiply": 55, "AltLeft": 56,
    "Space": 57, "CapsLock": 58, "NumLock": 69, "ScrollLock": 70,
    "Numpad7": 71, "Numpad8": 72, "Numpad9": 73, "NumpadSubtract": 74,
    "Numpad4": 75, "Numpad5": 76, "Numpad6": 77, "NumpadAdd": 78,
    "Numpad1": 79, "Numpad2": 80, "Numpad3": 81, "Numpad0": 82,
    "NumpadDecimal": 83, "IntlBackslash": 86, "Lang1": 122, "Lang2": 123,
    "Convert": 92, "HiraganaKatakana": 93, "KanaMode": 93,
    "NumpadEnter": 96, "ControlRight": 97, "NumpadDivide": 98,
    "PrintScreen": 99, "AltRight": 100, "Home": 102, "ArrowUp": 103,
    "PageUp": 104, "ArrowLeft": 105, "ArrowRight": 106, "End": 107,
    "ArrowDown": 108, "PageDown": 109, "Insert": 110, "Ins": 110,
    "Delete": 111, "Del": 111, "Pause": 119, "Break": 119,
    "NumpadComma": 121, "IntlYen": 124, "MetaLeft": 125,
    "MetaRight": 126, "ContextMenu": 127, "Clear": 355,
})


def write_json(path, data):
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")


def contained_file(folder, name):
    if not isinstance(name, str) or not name or Path(name).is_absolute():
        raise ValueError(f"Invalid relative file name: {name!r}")
    file = (folder / name).resolve()
    if not file.is_relative_to(folder.resolve()) or not file.is_file():
        raise ValueError(f"Missing or escaping source file: {name}")
    return file


def frame_range(timing, rate, frames):
    if (not isinstance(timing, list) or len(timing) != 2
            or any(type(n) not in (int, float) or not math.isfinite(n) for n in timing)
            or timing[0] < 0 or timing[1] <= timing[0]):
        raise ValueError(f"Invalid timing: {timing!r}")
    start, end = [round(n * rate / 1000) for n in timing]
    if start >= end or start >= frames or end > frames + 1:
        raise ValueError(f"Timing {timing} exceeds decoded audio ({frames / rate * 1000:.3f} ms)")
    return start, min(end, frames)


def convert_pack(folder, destination, display_name, gain=1.0):
    source_config = contained_file(folder, "config.json")
    original = json.loads(source_config.read_text())
    definitions = original.get("definitions")
    if not isinstance(definitions, dict) or not definitions:
        raise ValueError(f"No definitions: {folder.name}")
    destination.mkdir()
    clips = {}
    mappings = {}
    mapping_sources = {}
    alias_choices = []
    assignments = {}
    unresolved = []
    padded_tails = {}
    with tempfile.TemporaryDirectory(prefix="omavibes-decode-") as temporary:
        decoded = {}
        for key, definition in sorted(definitions.items()):
            filename = definition.get("audio_file", original.get("audio_file"))
            source = contained_file(folder, filename)
            if source not in decoded:
                wav_path = Path(temporary) / f"source-{len(decoded)}.wav"
                filters = [] if gain == 1 else [
                    "-af", f"volume={gain},alimiter=limit=0.95:level=false:latency=true"]
                subprocess.run([
                    "ffmpeg", "-nostdin", "-v", "error", "-i", str(source),
                    "-map", "0:a:0", "-vn", *filters,
                    "-c:a", "pcm_s16le", str(wav_path),
                ], check=True)
                # Compressed containers can include a few milliseconds of tail
                # padding that their decoder omits. Preserve that timeline with
                # silence only when container metadata confirms the boundary.
                required_ms = max(t[1] for v in definitions.values()
                                  if v.get("audio_file", original.get("audio_file")) == filename
                                  for t in v["timing"])
                with wave.open(str(wav_path), "rb") as decoded_audio:
                    params = decoded_audio.getparams()
                    required_frames = round(required_ms * params.framerate / 1000)
                    missing_frames = required_frames - params.nframes
                    if missing_frames > 1:
                        probe = subprocess.run([
                            "ffprobe", "-v", "error", "-show_entries", "format=duration",
                            "-of", "json", str(source)], check=True, capture_output=True, text=True)
                        declared_ms = float(json.loads(probe.stdout)["format"]["duration"]) * 1000
                        missing_ms = missing_frames / params.framerate * 1000
                        if source.suffix.lower() not in (".ogg", ".mp3") or missing_ms > 50 or required_ms > declared_ms + 2:
                            raise ValueError(f"{folder.name}/{filename}: timing exceeds decoded audio by {missing_ms:.3f} ms")
                        pcm = decoded_audio.readframes(params.nframes)
                if missing_frames > 1:
                    with wave.open(str(wav_path), "wb") as padded:
                        padded.setparams(params)
                        padded.writeframes(pcm + bytes(missing_frames * params.nchannels * params.sampwidth))
                    padded_tails[filename] = missing_ms
                decoded[source] = wav_path
            timings = definition.get("timing")
            if not isinstance(timings, list) or not timings:
                raise ValueError(f"No timing for {key}")
            assigned = []
            with wave.open(str(decoded[source]), "rb") as audio:
                rate = audio.getframerate()
                for timing in timings:
                    start, end = frame_range(timing, rate, audio.getnframes())
                    clip_id = (filename, start, end)
                    if clip_id not in clips:
                        clip_name = f"clip-{len(clips) + 1:04d}.wav"
                        audio.setpos(start)
                        data = audio.readframes(end - start)
                        with wave.open(str(destination / clip_name), "wb") as out:
                            out.setparams(audio.getparams())
                            out.writeframes(data)
                        clips[clip_id] = {
                            "file": clip_name, "source_file": filename,
                            "start_frame": start, "end_frame": end, "sample_rate": rate,
                        }
                    assigned.append(clips[clip_id]["file"])
            code = KEY_CODES.get(key)
            assignments[key] = {"evdev_code": code, "sections": assigned}
            if code is None:
                unresolved.append(key)
            elif str(code) in mappings and mappings[str(code)] != assigned[0]:
                previous = mapping_sources[str(code)]
                if ALIASES.get(previous) == key:
                    mappings[str(code)] = assigned[0]
                    mapping_sources[str(code)] = key
                    alias_choices.append({"used": key, "preserved_alternative": previous})
                elif ALIASES.get(key) == previous:
                    alias_choices.append({"used": previous, "preserved_alternative": key})
                else:
                    raise ValueError(f"{folder.name}: conflicting aliases for evdev {code}: {previous}, {key}")
            else:
                mappings[str(code)] = assigned[0]
                mapping_sources[str(code)] = key
        source_hashes = {str(p.relative_to(folder)): hashlib.sha256(p.read_bytes()).hexdigest()
                         for p in decoded}
    write_json(destination / "config.json", {
        "name": display_name, "key_define_type": "multi", "defines": mappings,
    })
    shutil.copy2(source_config, destination / "source-config.json")
    report = {
        "source_folder": folder.name, "display_name": display_name,
        "gain": gain, "peak_limiter": 0.95 if gain != 1 else None,
        "compressed_tail_padding_ms": padded_tails,
        "alias_choices": alias_choices,
        "original_author": original.get("author"), "source_audio_sha256": source_hashes,
        "mapped_keys": len(mappings), "unique_clips": len(clips),
        "unmapped_keys": unresolved,
        "section_policy": "First section mapped; all other sections preserved, not played automatically.",
        "keys_with_multiple_sections": [k for k, v in assignments.items() if len(v["sections"]) > 1],
        "assignments": assignments, "clips": list(clips.values()),
    }
    write_json(destination / "conversion-report.json", report)
    return {k: report[k] for k in (
        "source_folder", "display_name", "mapped_keys", "unique_clips",
        "unmapped_keys", "keys_with_multiple_sections",
    )}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--names", type=Path, help="Optional JSON object mapping folder IDs to display names")
    parser.add_argument("--gain", type=float, default=1.0, help="Linear volume multiplier; peaks are limited to avoid clipping")
    parser.add_argument("--jobs", type=int, default=4, help="Number of soundpacks to convert concurrently")
    args = parser.parse_args()
    source, output = args.source.resolve(), args.output.resolve()
    if not math.isfinite(args.gain) or not 1 <= args.gain <= 4 or not 1 <= args.jobs <= 8:
        parser.error("Gain must be between 1 and 4; jobs between 1 and 8")
    if not source.is_dir() or output.exists() or output.is_relative_to(source):
        parser.error("Source must exist; output must be new and outside the original collection")
    if not shutil.which("ffmpeg"):
        parser.error("ffmpeg is required")
    names = json.loads(args.names.read_text()) if args.names else SAMPLE_NAMES
    if not isinstance(names, dict) or not names:
        parser.error("Names must be a nonempty JSON object")
    if len(set(names.values())) != len(names):
        parser.error("Display names must be unique")
    for folder, name in names.items():
        if (not isinstance(folder, str) or Path(folder).name != folder or folder in (".", "..")
                or not isinstance(name, str) or not name.strip()):
            parser.error("Invalid folder ID or display name")
        if folder in FIXED_NAMES and name != FIXED_NAMES[folder]:
            parser.error(f"Preserve the chosen name for {folder}: {FIXED_NAMES[folder]}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".omavibes-conversion-", dir=output.parent) as temporary:
        staging = Path(temporary) / "packs"
        staging.mkdir()
        def convert(item):
            folder, name = item
            pack = source / folder
            if pack.is_symlink() or not pack.is_dir():
                raise ValueError(f"Invalid source folder: {folder}")
            return convert_pack(pack, staging / folder, name, args.gain)
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            summary = list(pool.map(convert, names.items()))
        write_json(staging / "summary.json", summary)
        staging.rename(output)
    for pack in summary:
        print(f"{pack['display_name']}: {pack['mapped_keys']} keys, {pack['unique_clips']} WAV clips")
    print(f"Output: {output}")


if __name__ == "__main__":
    main()
