"""Run with python Compiler/tests/test_music_number.py path/to/famidrvc.exe."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

INT_MAX = 2147483647


def pointer(data, offset):
    return int.from_bytes(data[offset:offset + 2], "little")


def played(data, song):
    """The song index that the track's @p command selects."""
    code = data[pointer(data, pointer(data, 2 * song) + 2):]
    return code[code.index(0x76) + 1]


class MusicNumberTests(unittest.TestCase):
    def compile(self, source, *options):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "song.mml"
            path.write_bytes((source + "\n").replace("\n", "\r\n").encode("ascii"))
            result = subprocess.run([compiler, path, "-r", *options], cwd=directory,
                                    capture_output=True, timeout=10)
            output = path.with_suffix(".bin")
            return result, output.read_bytes() if output.exists() else None

    def songs(self, *songs):
        return "\n".join("Music%d { Track0,0 l4 %s }" % song for song in songs)

    def test_play_uses_song_index(self):
        for numbers in [(0, 1, 2), (0, 5, 10), (3, 1, 2), (0, 300, INT_MAX)]:
            for target, number in enumerate(sorted(numbers)):
                source = self.songs(*((n, "c @p%d" % number) for n in numbers))
                result, data = self.compile(source)
                self.assertEqual(result.returncode, 0, result.stderr)
                for song in range(3):
                    self.assertEqual(played(data, song), target)

    def test_songs_are_in_number_order(self):
        songs = [(10, "e"), (300, "f"), (2, "c"), (5, "d @p300")]
        settings = "#Timebase 192\n"
        result, data = self.compile(settings + self.songs(*songs))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(data, self.compile(settings + self.songs(*sorted(songs)))[1])

    def test_timebase_follows_source_order(self):
        # Music1 is output first but keeps the setting written before it.
        source = "#Timebase 192\nMusic2 { Track0,0 l4 c }\n#Timebase 96\nMusic1 { Track0,0 l4 c }"
        result, data = self.compile(source)
        self.assertEqual(result.returncode, 0, result.stderr)
        lengths = [data[pointer(data, pointer(data, 2 * song) + 2) + 1] for song in range(2)]
        self.assertEqual(lengths, [24, 48])

    def test_start_uses_number_order(self):
        for options, marker in [(["--start", "2"], ""), ([], "! ")]:
            source = self.songs((9, "cdef %sgab" % marker), (4, "cdef %sgab" % marker))
            result, _ = self.compile(source, *options)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(b"Start: Music4 from tick 96 (song index 0)", result.stdout)

    def test_play_from_note_map(self):
        source = "@M0 {\n c0 c0 @p300\n}\n" + self.songs((7, "o0 @M0 c"), (300, "d"))
        result, data = self.compile(source)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(played(data, 0), 1)

    def test_play_errors(self):
        result, _ = self.compile(self.songs((0, "c @p256"), (1, "d")))
        self.assertNotEqual(result.returncode, 0)
        for target, valid in [(127, True), (128, False)]:
            songs = [(n, "c @p%d" % target if n == 0 else "c") for n in range(129)]
            result, _ = self.compile(self.songs(*songs))
            self.assertEqual(result.returncode == 0, valid)

    def test_start_number(self):
        for number in [0, 255, 256, INT_MAX]:
            source = self.songs((1, "c"), (number, "cdefgab"))
            result, _ = self.compile(source, "--start", "%d:2" % number)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(b"Start: Music%d " % number, result.stdout)
        for text in ["%d:1" % (INT_MAX + 1), "99999999999:1", "0:1000001"]:
            result, _ = self.compile(self.songs((0, "c")), "--start", text)
            self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    compiler = Path(sys.argv.pop(1)).resolve()
    unittest.main()
