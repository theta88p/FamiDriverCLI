"""Run with python Compiler/tests/test_loop.py path/to/famidrvc.exe."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


def pointer(data, offset):
    return int.from_bytes(data[offset:offset + 2], "little")


class LoopTests(unittest.TestCase):
    def compile(self, body):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "song.mml"
            source = "Music0 { Track0,0 l8 %s }\n" % body
            path.write_bytes(source.replace("\n", "\r\n").encode("ascii"))
            result = subprocess.run([compiler, path, "-r"], cwd=directory,
                                    capture_output=True, timeout=10)
            output = path.with_suffix(".bin")
            return result, output.read_bytes() if output.exists() else None

    def track(self, body):
        result, data = self.compile(body)
        self.assertEqual(result.returncode, 0, result.stderr)
        return data[pointer(data, pointer(data, 0) + 2):]

    def assertRejected(self, body, message):
        result, _ = self.compile(body)
        self.assertNotEqual(result.returncode, 0, body)
        self.assertIn(message, result.stderr)

    def test_count_in_range(self):
        for count in (1, 2, 255):
            self.assertEqual(self.track("[%d c] d" % count),
                             bytes([0xEE, 12, 0x6D, count, 0x30, 0x6E, 0x32, 0x7F]))

    def test_count_out_of_range(self):
        for count in ("0", "-1", "256", "257", "300", "65537", "2147483648", "$100"):
            self.assertRejected("\n[%s c] d" % count, b"Line 2 : Loop count must be 1 to 255.")
            self.assertRejected("\n[%s c : e] d" % count, b"Line 2 : Loop count must be 1 to 255.")

    def test_single_pass_break(self):
        expected = self.track("[1 c] d")
        for skipped in ("e", "", "l16 o7 v3 e", "[2 e : f] g", "[1 e : f] g", "e : f", "/* ] */ e // ]\n"):
            self.assertEqual(self.track("[1 c : %s] d" % skipped), expected, skipped)
        self.assertEqual(self.track("[2 [1 c : e] d]"), self.track("[2 [1 c] d]"))
        self.assertEqual(self.track("[2 c : [1 d : e] f] g"), self.track("[2 c : [1 d] f] g"))

    def test_single_pass_break_errors(self):
        self.assertRejected("[1 c : e", b"Missing ].")
        self.assertRejected("[1 c : e\n/* \n */ // \n] ?", b"Line 4 : Unknown command")


if __name__ == "__main__":
    compiler = Path(sys.argv.pop(1)).resolve()
    unittest.main()
