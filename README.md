# FamiDriverCLI

[日本語](README_jp.md)

FamiDriverCLI is a Famicom/NES sound driver and MML compiler. Save this example as `song.mml` and run `famidrvc song.mml` to create `song.nsf`.

```text
#Title "First Song"
#Timebase 96

Music0 {
    Track0,0
    t120 o4 l8 v12 @2
    L c d e f g a b >c<

    Track1,2
    o3 l4
    L c g a g
}
```

The pulse melody plays eight eighth notes while the triangle bass plays four quarter notes. Both tracks repeat from `L` after one bar.

## Compiler options

```text
famidrvc input.mml [-o output] [-n | -r] [--start [music:]bar]
```

| Option | Effect |
| --- | --- |
| `-o path` | Use the exact output path, relative to the launch directory. By default, replace the input file extension in place. |
| `-n` | Build a NES ROM (`.nes`) or an FDS disk image (`.fds`) for FDS audio. |
| `-r` | Write raw binary data (`.bin`). Takes precedence over `-n`. |
| `--start 17` | Start the lowest-numbered song at bar 17. Bars start at 1. |
| `--start 2:17` | Start `Music2` at bar 17. Both forms override all `!` markers. |

The default format is NSF. The extension passed to `-o` does not select the format.

```bat
famidrvc song.mml -n -o demo.nes
famidrvc song.mml -r
famidrvc song.mml --start 0:2 -o preview.nsf
```

## Song structure

Write directives outside braces. Each `Music` block contains one or more `Track` declarations. Use `//` for a line comment.

| MML | Meaning |
| --- | --- |
| `#Title "…"`, `#Artist "…"`, `#Copyright "…"` | Title, artist and copyright text. |
| `#Timebase 96` | Ticks per whole note and per bar for `--start`. Default 96, so a quarter note lasts 24 ticks. Each song or subroutine uses the last preceding setting. |
| `#ExpDevice SS5B` | Enable expansion audio. See device numbers below. |
| `#OffsetPCM C000` | Set the DPCM data address in hexadecimal. |
| `#OffsetV`, `#OffsetF`, `#OffsetN`, `#OffsetT` | Offset envelope numbers for volume, pitch, note and tone respectively. |
| `Music0 { … }` | Define song 0. Songs are output in numerical order, whatever their order in the file, and the lowest number plays first by default. |
| `Track0,2` | Track 0 on device 2. Track numbers range from 0 to 15. Lower numbers take priority on the same device. |

| Device | Channel numbers |
| --- | --- |
| 2A03 | 0–1 pulse, 2 triangle, 3 noise, 4 DPCM |
| VRC6 | 5–6 pulse, 7 sawtooth |
| MMC5 | 8–9 |
| SS5B | 10–12 |
| FDS | 13 |
| N163 | 14–21 |
| VRC7 | 22–27 |

For N163, place `N163CH 1` through `N163CH 8` before the first track of each song (default 8). Waveforms share a total of `256 - 16 × max(N163CH)` samples across songs. Each length must be a multiple of 4.

## Track commands

Case matters for `l/L`, `k/K` and `q/Q`.

### Notes and timing

| Command | Effect |
| --- | --- |
| `c d e f g a b` | Notes C through B. Use + for sharp and - for flat. |
| `t120` | Set tempo to 120 BPM. The limit is 16 ticks per frame: `t2400` at `#Timebase 96`, `t480` at 480. |
| `o4` / `>` / `<` | Set octave 4, raise one octave, lower one octave. |
| `l8` / `c4` / `c8.` | Default to eighth notes. Override with a quarter note or a dotted eighth. |
| `c%6` / `c~2` | Play C for 6 ticks or take 2 ticks from the next note for a grace note. |
| `r4` / `r-4` | Quarter rest, or quarter rest with envelopes disabled. |
| `c4^8` / `c&d` | Extend C by an eighth note, or slur C into D. |
| `q2` / `u6` / `Q6` | Key off 2 frames before the end (keeping the attack frame), after 6 frames, or after 6/8 of the note. Lowercase `q` and `u` take 1–63 frames. Zero disables gating. Each replaces the previous gate setting. |

### Tone and effects

| Command | Effect |
| --- | --- |
| `@2` | Select tone 2. On DPCM, select sample 2. |
| `v12` / `v+2` / `v-2` | Set track volume (0–15), raise or lower by 2. |
| `K2` / `k-1` | Set transposition to +2 semitones or lower the current setting by one semitone. |
| `@d2` | Detune by adding 2 to the frequency register. |
| `@v0` / `@f0` / `@n0` / `@t0` | Apply envelope 0 to volume, pitch, note or tone. Append a delay in frames with a comma, as in `@v0,4`. |
| `@v*` / `@f*` / `@n*` / `@t*` | Stop the corresponding envelope. |
| `hs` | Hardware sweep. Supply rate, direction and amount, separated by commas. |
| `he` / `he*` | Hardware envelope with rate and loop flag, or disable it. SS5B takes period (0–65535) and shape (0–15), e.g. `he300,10`. |
| `s` / `s*` | Software sweep with start pitch, end pitch, delay and speed, or stop the sweep. |
| `pd` | Pseudo-delay. Supply delay, volume and the note length to shorten by. |
| `w` | Write one byte with `w address,value`. |

Sweep pitches are semitone offsets from −64 to 63. Speed 1–7 shifts the frequency value right by 3–9 bits to obtain the step. Speed −1 to −7 sets the frame interval per unit step. Allowed delays in frames are 0–16, 18, 20, 22, 24, 28, 32, 36, 40, 48, 56, 64, 80, 96, 128 and 255.

### Repetition and playback

| Command | Effect |
| --- | --- |
| `[2 cd : ef] g` | Skip the part after `:` on the final pass. This plays `cdefcdg`. The count is 1 to 255. |
| `L` | Return here at the end of the track and repeat indefinitely. |
| `\0` | Call a subroutine defined outside the song with `\0 { cde }`. Inherits the caller’s default note length (`l8` or `l%8`, for example), rounded to whole ticks (1–255). The data is output once and shared by every call, so lengths calculated from the inherited `l`, such as `c.` or `c^8`, follow the `l` of the first call. If the calls use different `l` values, write the length out (`c8.`) or set `l` inside. Changes to `l` remain in effect after the call. |
| `$riff` | Expand a macro defined outside the song with `$riff { cde }`. |
| `@p1` | Play song 1. |
| `!` | Start all tracks of the song at this position. This also affects raw output. |

With multiple markers, the earliest reachable marker in the lowest-numbered marked song wins. A note crossing the start plays again for its remaining duration with its envelope restarted.

## Envelopes and sample mapping

```text
@E0 { 6 5 4 F4 | 3 | 0 }
```

Define this outside `Music` and select it with `@v0`. `F4` holds the preceding value for four frames. The first `|` marks the loop point and the second starts the release section. Without markers the envelope loops from the beginning.

`@n` shifts notes in semitones. `@f` adjusts the frequency register. On noise, positive pitch offsets raise the frequency and wrap through 16 steps without changing the mode.

Each DPCM entry gives a sample number, initial DAC value, loop flag (0 off, 1 on) and file path. Each `@M0` row maps an input note to a playback note and a command. Here both samples play at the same rate.

```text
@DPCM {
    0 0 0 "kick.dmc"
    1 0 0 "snare.dmc"
}
@M0 {
    c0  d+1 @0
    c+0 d+1 @1
}
Music0 {
    Track0,4
    o0 l8 @M0
    c c c+4 c c c+4
}
```
