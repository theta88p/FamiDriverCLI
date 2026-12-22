"""Run with python Compiler/tests/test_length.py path/to/famidrvc.exe."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class LengthTests(unittest.TestCase):
    def compile(self, notes):
        source = f"#Timebase 480\nMusic0 {{ Track0,0 {notes} }}\n"
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "song.mml"
            path.write_bytes(source.replace("\n", "\r\n").encode("ascii"))
            result = subprocess.run([compiler, path, "-r"], cwd=directory, timeout=10,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            output = path.with_suffix(".bin")
            return result, output.read_bytes() if output.exists() else b""

    def test_zero_digit(self):
        for note, ticks in [("c%10", 10), ("c%100", 100), ("c%205", 205),
                            ("c10", 48), ("c20", 24), ("c10.", 72), ("c10^20", 72)]:
            with self.subTest(note=note):
                result, data = self.compile(note + " r%7")
                self.assertEqual(result.returncode, 0, result.stdout)
                self.assertEqual(data[-5:-3], bytes([0xB0, ticks]))
        for rest, ticks in [("r%10", 10), ("r20", 24)]:
            with self.subTest(rest=rest):
                result, data = self.compile("c%7 " + rest)
                self.assertEqual(result.returncode, 0, result.stdout)
                self.assertEqual(data[-2:-1], bytes([ticks]))

    def test_zero_length(self):
        for note in ["c0", "c%0", "r%0"]:
            with self.subTest(note=note):
                result, _ = self.compile(note)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(b"Note length is 0", result.stdout)


if __name__ == "__main__":
    compiler = Path(sys.argv.pop(1)).resolve()
    unittest.main()
