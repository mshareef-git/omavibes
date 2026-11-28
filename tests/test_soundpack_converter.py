"""Run with: python3 -m unittest discover -s tests -p test_soundpack_converter.py"""

import importlib.util
import json
import math
from pathlib import Path
import struct
import tempfile
import unittest
import wave

SPEC = importlib.util.spec_from_file_location(
    "converter", Path(__file__).resolve().parents[1] / "tools/convert_soundpacks.py")
converter = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(converter)


class ConverterTest(unittest.TestCase):
    def test_double_gain_preserves_timing_and_limits_peaks(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source"
            source.mkdir()
            samples = [0] * 8000
            samples[1000] = 2000
            for i in range(4000, 6000):
                samples[i] = round(30000 * math.sin(i * 0.1))
            with wave.open(str(source / "audio.wav"), "wb") as out:
                out.setparams((1, 2, 8000, 0, "NONE", "not compressed"))
                out.writeframes(struct.pack("<8000h", *samples))
            converter.write_json(source / "config.json", {
                "audio_file": "audio.wav", "definitions": {
                    "KeyA": {"timing": [[0, 1000]]},
                    "Del": {"timing": [[0, 500]]},
                    "Delete": {"timing": [[500, 1000]]}}})
            output = root / "output"
            converter.convert_pack(source, output, "Boost Test", gain=2)
            config = json.loads((output / "config.json").read_text())
            report = json.loads((output / "conversion-report.json").read_text())
            self.assertEqual(config["defines"]["111"], report["assignments"]["Delete"]["sections"][0])
            self.assertEqual(len(report["alias_choices"]), 1)
            with wave.open(str(output / config["defines"]["30"]), "rb") as audio:
                self.assertEqual(audio.getnframes(), 8000)
                boosted = struct.unpack("<8000h", audio.readframes(8000))
            self.assertEqual(boosted[1000], 4000)
            self.assertLessEqual(max(abs(n) for n in boosted), 31131)

    def test_exact_samples_mapping_and_extra_section_preservation(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source"
            source.mkdir()
            pcm = struct.pack("<100h", *range(100))
            with wave.open(str(source / "combined.wav"), "wb") as out:
                out.setparams((1, 2, 1000, 0, "NONE", "not compressed"))
                out.writeframes(pcm)
            original = {"name": "Old name", "author": "Original author",
                        "audio_file": "combined.wav", "definitions": {
                            "KeyA": {"timing": [[0, 20], [20, 40]]},
                            "KeyB": {"timing": [[0, 20]]},
                            "Enter": {"timing": [[40, 60]]},
                            "NumpadEnter": {"timing": [[60, 80]]},
                            "Fn": {"timing": [[80, 100]]}}}
            converter.write_json(source / "config.json", original)
            destination = root / "converted"
            summary = converter.convert_pack(source, destination, "Invented 87")
            config = json.loads((destination / "config.json").read_text())
            report = json.loads((destination / "conversion-report.json").read_text())
            self.assertEqual(config["name"], "Invented 87")
            self.assertEqual(config["defines"]["30"], config["defines"]["48"])
            self.assertNotEqual(config["defines"]["28"], config["defines"]["96"])
            self.assertEqual(summary["unmapped_keys"], ["Fn"])
            self.assertEqual(summary["keys_with_multiple_sections"], ["KeyA"])
            for clip in report["clips"]:
                with wave.open(str(destination / clip["file"]), "rb") as audio:
                    self.assertEqual(audio.readframes(audio.getnframes()),
                                     pcm[clip["start_frame"] * 2:clip["end_frame"] * 2])
            self.assertEqual(json.loads((source / "config.json").read_text()), original)
            self.assertEqual(json.loads((destination / "source-config.json").read_text()), original)

    def test_rejects_invalid_or_out_of_bounds_timing(self):
        for timing in [[-1, 10], [10, 5], [0, 0], [0, 150], [0, float("nan")]]:
            with self.subTest(timing=timing), self.assertRaises(ValueError):
                converter.frame_range(timing, 1000, 100)

    def test_fractional_millisecond_boundaries(self):
        self.assertEqual(converter.frame_range([0, 78.59410430839002], 44100, 44100), (0, 3466))

    def test_rejects_source_paths_outside_pack(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            pack = root / "pack"
            pack.mkdir()
            (root / "outside.wav").touch()
            with self.assertRaises(ValueError):
                converter.contained_file(pack, "../outside.wav")

    def test_physical_navigation_and_keypad_are_distinct(self):
        self.assertEqual(converter.KEY_CODES["ArrowUp"], 103)
        self.assertEqual(converter.KEY_CODES["Numpad8"], 72)
        self.assertEqual(converter.KEY_CODES["KeyA"], 30)
        self.assertEqual(converter.KEY_CODES["KeyU"], 22)


if __name__ == "__main__":
    unittest.main()
