-- DSP player test for song_select.mml (Mesen 2 --testrunner).
-- Checks the title and song number display, song switching while a loop or a
-- subroutine is in use, stop (B), restart (A) and the play time after a song ends.
-- Prints PASS/FAIL lines and exits with the number of failures.

local OCTAVE_SONG1 = 3          -- pulse 1 of song 1 (\0)
local OCTAVE_SONG2 = 6          -- pulse 1 of song 2 (\1)

-- Name table addresses of the DSP fields (dsp.s) and the font offset.
local TITLE_ADDR = 0x2046
local SONG_ADDR = 0x2086
local TIME_ADDR = 0x2093
local PULSE1_NOTE_ADDR = 0x20d1
local TILE_FONT = 0x10

local failures = 0
local held = {}
local apu = {}
local samples = nil

local function check(ok, name, detail)
  if ok then
    print("PASS " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name .. (detail and (": " .. detail) or ""))
  end
end

local function screenText(addr, length)
  local chars = {}
  for i = 0, length - 1 do
    local tile = emu.read(addr - 0x2000 + i, emu.memType.nesNametableRam)
    chars[#chars + 1] = tile >= TILE_FONT and string.char(tile - TILE_FONT) or " "
  end
  return table.concat(chars)
end

-- Pulse 1 as last written: nil when silent, otherwise the octave of its pitch.
local function pulse1Octave()
  local volume = (apu[0x4000] or 0) & 0x0f
  if volume == 0 then
    return nil
  end
  local period = (apu[0x4002] or 0) | (((apu[0x4003] or 0) & 0x07) << 8)
  local frequency = 1789773 / (16 * (period + 1))
  local midi = math.floor(69 + 12 * math.log(frequency / 440, 2) + 0.5)
  return midi // 12 - 1
end

local function wait(frames)
  for _ = 1, frames do
    coroutine.yield()
  end
end

local function press(button)
  held = { [button] = true }
  wait(3)
  held = {}
  wait(4)
end

-- Record pulse 1 for some frames and check that every sounding frame plays the
-- expected octave and that it sounds often enough (a stuck track goes silent).
local function expectPulse1(name, octave, frames, minSounding)
  samples = {}
  wait(frames)
  local sounding, wrong, seen = 0, 0, {}
  for _, o in ipairs(samples) do
    if o then
      sounding = sounding + 1
      seen[o] = true
      if o ~= octave then
        wrong = wrong + 1
      end
    end
  end
  samples = nil
  local octaves = {}
  for o in pairs(seen) do
    octaves[#octaves + 1] = tostring(o)
  end
  table.sort(octaves)
  check(wrong == 0 and sounding >= frames * minSounding, name,
    string.format("sounding %d/%d, wrong octave %d, octaves {%s}", sounding, frames, wrong, table.concat(octaves, ",")))
end

local function scenario()
  wait(60)
  check(screenText(TITLE_ADDR, 23):find("DSP TEST", 1, true) ~= nil, "title", screenText(TITLE_ADDR, 23))
  check(screenText(SONG_ADDR, 7) == "001/003", "song number at start", screenText(SONG_ADDR, 7))
  expectPulse1("song 1 plays its own data", OCTAVE_SONG1, 90, 0.5)
  local note = screenText(PULSE1_NOTE_ADDR, 4)
  check(note:match("^[A-G][ #]" .. OCTAVE_SONG1 .. " $") ~= nil, "note name shows like C#3", "'" .. note .. "'")

  -- Switch while song 1 is inside [8 \0].
  press("right")
  check(screenText(SONG_ADDR, 7) == "002/003", "right selects song 2", screenText(SONG_ADDR, 7))
  expectPulse1("song 2 keeps returning from \\1", OCTAVE_SONG2, 300, 0.6)

  -- Switch while song 2 is inside \1 and its [2 : ] loop.
  press("left")
  check(screenText(SONG_ADDR, 7) == "001/003", "left selects song 1", screenText(SONG_ADDR, 7))
  expectPulse1("song 1 after song 2 plays song 1 data", OCTAVE_SONG1, 300, 0.5)

  press("b")
  local stoppedAt = screenText(TIME_ADDR, 8)
  expectPulse1("B stops pulse 1", OCTAVE_SONG1, 60, 0)
  check(pulse1Octave() == nil, "pulse 1 silent after B")
  check(((apu[0x4008] or 0) & 0x7f) == 0, "triangle silent after B", string.format("$4008=%02X", apu[0x4008] or 0))
  check(screenText(TIME_ADDR, 8) == stoppedAt, "play time stops after B", stoppedAt .. " -> " .. screenText(TIME_ADDR, 8))

  press("a")
  expectPulse1("A restarts song 1", OCTAVE_SONG1, 90, 0.5)
  check(screenText(TIME_ADDR, 8) ~= "00:00:00", "play time runs after A", screenText(TIME_ADDR, 8))

  -- Left from the first song wraps to the last one, which ends after four notes.
  press("left")
  check(screenText(SONG_ADDR, 7) == "003/003", "left wraps to the last song", screenText(SONG_ADDR, 7))
  wait(120)
  local endedAt = screenText(TIME_ADDR, 8)
  wait(60)
  check(endedAt ~= "00:00:00" and screenText(TIME_ADDR, 8) == endedAt, "play time stops at the song end",
    endedAt .. " -> " .. screenText(TIME_ADDR, 8))
end

local runner = coroutine.create(scenario)

emu.addMemoryCallback(function(address, value)
  apu[address] = value
end, emu.callbackType.write, 0x4000, 0x4017)

emu.addEventCallback(function()
  emu.setInput(held, 0)
end, emu.eventType.inputPolled)

emu.addEventCallback(function()
  -- Mesen may still end a frame after emu.stop.
  if coroutine.status(runner) == "dead" then
    return
  end
  if samples then
    samples[#samples + 1] = pulse1Octave() or false
  end
  local ok, err = coroutine.resume(runner)
  if not ok then
    print("FAIL script error: " .. tostring(err))
    emu.stop(255)
  elseif coroutine.status(runner) == "dead" then
    print(failures == 0 and "OK" or (failures .. " failure(s)"))
    emu.stop(failures)
  end
end, emu.eventType.endFrame)
