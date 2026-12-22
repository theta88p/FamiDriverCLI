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

    def test_one_copy_for_all_lengths(self):
        data = self.binary(r"\1 { c } Music0 { Track0,0 l8 \1 \1 l16 \1 l%8 \1 Track1,1 l5 \1 }")
        self.assertEqual(data[2:4], bytes([0x30, 0x6F]))
        self.assertEqual(track(data), bytes([0xEE, 12, 0xF8, 2, 0, 0xF8, 2, 0, 0xEE, 6, 0xF8, 2, 0,
                                             0xEE, 8, 0xF8, 2, 0, 0x7F,
                                             # l5 has no driver default of its own.
                                             0xEE, 19, 0xF8, 2, 0, 0x7F]))

    def test_written_lengths_stay(self):
        data = self.binary(r"\1 { c8 l8 c } Music0 { Track0,0 l8 \1 l16 \1 c }")
        self.assertEqual(data[2:8], bytes([0xB0, 12, 0xEE, 12, 0x30, 0x6F]))
        self.assertEqual(track(data)[-5:], bytes([0xF8, 2, 0, 0x30, 0x7F]))

    def test_first_call_sets_calculated_lengths(self):
        data = self.binary(r"""\1 { c. }
Music0 { Track0,0 l%10 \1 }
Music1 { Track0,0 l8 \1 }""")
        self.assertEqual(data[4:7], bytes([0xB0, 15, 0x6F]))
        for song in range(2):
            self.assertEqual(pointer(track(data, song), 3), 4)

    def test_nested_return(self):
        data = self.binary(r"\1 { \2 } \2 { c l16 } Music0 { Track0,0 l8 \1 c. }")
        code = track(data)
        inner = pointer(data, pointer(code, 3) + 1)
        self.assertEqual(data[inner:inner + 4], bytes([0x30, 0xEE, 6, 0x6F]))
        self.assertEqual(code[5:], bytes([0xB0, 9, 0x7F]))

    def test_rounding(self):
        # l64 is 1.5 ticks: the subroutine takes it as 2.
        data = self.binary(r"\1 { ccc } Music0 { Track0,0 l64 \1 \1 c4 }")
        code = track(data)
        self.assertEqual(data[2:6], bytes([0x30, 0x30, 0x30, 0x6F]))
        self.assertEqual(code[2:4], bytes([0xEE, 2]))
        self.assertEqual(code[-3:], bytes([0xB0, 24, 0x7F]))

    def test_timebase_on_return(self):
        data = self.binary(r"""#Timebase 48
\1 { c l16 }
#Timebase 96
Music0 { Track0,0 l8 \1 c }""")
        code = track(data)
        self.assertEqual(data[2:6], bytes([0x30, 0xEE, 3, 0x6F]))
        self.assertEqual(code[5:], bytes([0xB0, 6, 0x7F]))

    def test_too_long_default(self):
        source = "#Timebase 384\n" + r"\1 { %s } Music0 { Track0,0 l1 \1 }"
        with self.assertRaises(subprocess.CalledProcessError):
            self.binary(source % "c")
        self.binary(source % "c8")

    def test_default_length_in_loops(self):
        # An l in a loop stays in effect for the next pass: nothing sets it back.
        self.assertEqual(track(self.binary("Music0 { Track0,0 l8 [2 c l16 d] }")),
                         bytes([0xEE, 12, 0x6D, 2, 0x30, 0xEE, 6, 0x32, 0x6E, 0x7F]))
        self.assertEqual(track(self.binary("Music0 { Track0,0 l8 L c l16 d }")),
                         bytes([0xEE, 12, 0xED, 0x30, 0xEE, 6, 0x32, 0x7F]))
        self.assertEqual(track(self.binary("Music0 { Track0,0 l8 [2 c8 : l16 d] e }")),
                         bytes([0xEE, 12, 0x6D, 2, 0xB0, 12, 0x6F, 0xEE, 6, 0x32, 0x6E, 0x34, 0x7F]))
        # The same in a subroutine, and for a call in a loop.
        self.assertEqual(self.binary(r"\1 { [2 c l16 d] } Music0 { Track0,0 l8 \1 }")[2:9],
                         bytes([0x6D, 2, 0x30, 0xEE, 6, 0x32, 0x6E]))
        self.assertEqual(track(self.binary(r"\1 { c } Music0 { Track0,0 l8 [2 \1 l16 d] }")),
                         bytes([0xEE, 12, 0x6D, 2, 0xF8, 2, 0, 0xEE, 6, 0x32, 0x6E, 0x7F]))

    def test_call_default_does_not_reach_next_pass(self):
        # l64 is 1 tick in the driver but the call takes 2: set back 1.
        for loop, end in [("[2 c r%8 \\1 ]", [0xEE, 1, 0x6E, 0x7F]), ("L c r%8 \\1", [0xEE, 1, 0x7F])]:
            code = track(self.binary(r"\1 { c } Music0 { Track0,0 l64 " + loop + " }"))
            self.assertEqual(code[-len(end) - 5:], bytes([0xEE, 2, 0xF8, 2, 0] + end))

    def test_pseudo_delay_length(self):
        # The echo is an eighth note, not the default length of 8 ticks.
        self.assertEqual(track(self.binary("Music0 { Track0,0 l%8 pd1,5,8 c4 }")),
                         bytes([0xEE, 8, 0xB0, 12, 0xEF, 5, 0xB0, 12, 0xEF, 15, 0x7F]))
        self.assertEqual(self.binary(r"\1 { pd1,5,8 c4 } Music0 { Track0,0 l8 \1 }")[2:11],
                         bytes([0xB0, 12, 0xEF, 5, 0xB0, 12, 0xEF, 15, 0x6F]))

    def test_volume_limits(self):
        for volume, restored in [("v15 v+2", 15), ("v2 v-5", 0), ("v20", 15)]:
            code = track(self.binary("Music0 { Track0,0 %s pd1,20,16 c4 }" % volume))
            self.assertEqual(code[-7:], bytes([0xEF, 15, 0xB0, 6, 0xEF, restored, 0x7F]))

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
