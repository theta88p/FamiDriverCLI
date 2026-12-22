"""Run with python Compiler/tests/test_subroutine.py path/to/famidrvc.exe."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


def pointer(data, offset):
    return int.from_bytes(data[offset:offset + 2], "little")


def track(data, song=0):
    header = pointer(data, 2 * song)
    return data[pointer(data, header + 2):]


class SubroutineTests(unittest.TestCase):
    def binary(self, source):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "song.mml"
            path.write_bytes((source + "\n").replace("\n", "\r\n").encode("ascii"))
            subprocess.run([compiler, path, "-r"], cwd=directory, check=True,
                           stdout=subprocess.DEVNULL, timeout=10)
            return path.with_suffix(".bin").read_bytes()

    def test_inherited_lengths(self):
        data = self.binary(r"\1 { c } Music0 { Track0,0 l8 \1 \1 l16 \1 l%8 \1 }")
        code = track(data)
        self.assertEqual(pointer(code, 3), pointer(code, 6))
        for offset, ticks in [(3, 12), (11, 6), (16, 8)]:
            pos = pointer(code, offset)
            self.assertEqual(data[pos:pos + 3], bytes([0xB0, ticks, 0x6F]))

    def test_nested_return(self):
        data = self.binary(r"\1 { \2 } \2 { c l16 } Music0 { Track0,0 l8 \1 c. }")
        code = track(data)
        inner = pointer(data, pointer(code, 3) + 1)
        self.assertEqual(data[inner:inner + 2], bytes([0xB0, 12]))
        self.assertEqual(code[5:], bytes([0xB0, 9, 0x7F]))

    def test_rounding(self):
        data = self.binary(r"\1 { ccc } Music0 { Track0,0 l64 \1 \1 c4 }")
        code = track(data)
        pos = pointer(code, 3)
        self.assertEqual(data[pos:pos + 7], bytes([0xB0, 1, 0xB0, 2, 0xB0, 2, 0x6F]))
        self.assertEqual(code[-3:], bytes([0xB0, 23, 0x7F]))

    def test_timebase_on_return(self):
        data = self.binary(r"""#Timebase 48
\1 { c l16 }
#Timebase 96
Music0 { Track0,0 l8 \1 c }""")
        code = track(data)
        pos = pointer(code, 3)
        self.assertEqual(data[pos:pos + 5], bytes([0xB0, 6, 0xEE, 3, 0x6F]))
        self.assertEqual(code[5:], bytes([0xB0, 6, 0x7F]))

    def test_multiple_songs(self):
        data = self.binary(r"""\1 { c. }
Music0 { Track0,0 l%10 \1 }
Music1 { Track0,0 l8 \1 }""")
        for song, ticks in enumerate([15, 18]):
            pos = pointer(track(data, song), 3)
            self.assertEqual(data[pos:pos + 3], bytes([0xB0, ticks, 0x6F]))

    def test_before_all_songs(self):
        # The bank writers copy only the data before the first song to each bank.
        data = self.binary(r"""\1 { c8 } \2 { \3 } \3 { d8 }
Music0 { Track0,0 \1 }
Music1 { Track0,0 \2 }
Music2 { Track0,0 l8 \1 e }""")
        first_song = pointer(data, 0)
        for song in range(3):
            code = track(data, song)
            call = code.index(0xF8)
            self.assertLess(pointer(code, call + 1), first_song)
        self.assertLess(pointer(data, pointer(track(data, 1), 1) + 1), first_song)


if __name__ == "__main__":
    compiler = Path(sys.argv.pop(1)).resolve()
    unittest.main()
