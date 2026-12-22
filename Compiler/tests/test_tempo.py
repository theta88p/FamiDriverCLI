"""Run with python Compiler/tests/test_tempo.py path/to/famidrvc.exe."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class TempoTests(unittest.TestCase):
    def compile(self, bpm, timebase=96):
        source = f"#Timebase {timebase}\nMusic0 {{ Track0,0 t{bpm} c4 }}\n"
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "song.mml"
            path.write_bytes(source.replace("\n", "\r\n").encode("ascii"))
            result = subprocess.run([compiler, path, "-r"], cwd=directory, timeout=10,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            output = path.with_suffix(".bin")
            return result, output.read_bytes() if output.exists() else b""

    def test_encoding(self):
        # Direction (0: slower, 1 + n: n whole extra ticks), then the 16-bit step.
        for bpm, direction, step in [(120, 0, 2880), (150, 1, 0), (300, 1, 14400),
                                     (301, 2, 96), (450, 2, 14400), (2400, 15, 14400)]:
            with self.subTest(bpm=bpm):
                _, data = self.compile(bpm)
                self.assertIn(bytes([0x75, direction]) + step.to_bytes(2, "little"), data)

    def test_limit(self):
        for timebase, limit in [(96, 2400), (480, 480)]:
            with self.subTest(timebase=timebase):
                self.assertEqual(self.compile(limit, timebase)[0].returncode, 0)
                result, _ = self.compile(limit + 1, timebase)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(b"Tempo is too fast", result.stdout)


if __name__ == "__main__":
    compiler = Path(sys.argv.pop(1)).resolve()
    unittest.main()
