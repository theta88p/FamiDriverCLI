-- @p test for play_song.mml (Mesen 2 --testrunner).
-- Every song that @p starts must play from its first note on both tracks.
-- Formats: nes nsf

local EXPECTED_PULSE = "{60,62,64,67,69,71}"
-- The triangle sounds an octave below its written pitch.
local EXPECTED_TRIANGLE = "{36,41,43,45,47,48}"

local failures = 0
local apu = {}
local frame = 0
local heard = { P = {}, T = {} }
local last = {}

local function check(ok, name, detail)
  if ok then
    print("PASS " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name .. (detail and (": " .. detail) or ""))
  end
end

-- MIDI note of a channel, or nil when it is silent.
local function pitch(lo, hi, divider, volume)
  if volume == 0 then
    return nil
  end
  local period = (apu[lo] or 0) | (((apu[hi] or 0) & 7) << 8)
  return math.floor(69 + 12 * math.log(1789773 / (divider * (period + 1)) / 440, 2) + 0.5)
end

local function list(values)
  local text = {}
  for i, v in ipairs(values) do
    text[i] = tostring(v)
  end
  return "{" .. table.concat(text, ",") .. "}"
end

emu.addMemoryCallback(function(address, value)
  apu[address] = value
end, emu.callbackType.write, 0x4000, 0x4017)

emu.addEventCallback(function()
  frame = frame + 1
  -- Frames before the first note hold the power-on register values.
  if frame > 3 then
    local now = {
      P = pitch(0x4002, 0x4003, 16, (apu[0x4000] or 0) & 0x0f),
      T = pitch(0x400a, 0x400b, 32, (apu[0x4008] or 0) & 0x7f),
    }
    for _, channel in ipairs({ "P", "T" }) do
      if now[channel] ~= last[channel] then
        last[channel] = now[channel]
        if now[channel] and now[channel] < 128 then
          table.insert(heard[channel], now[channel])
        end
      end
    end
  end
  if frame == 600 then
    check(list(heard.P) == EXPECTED_PULSE, "pulse 1 plays every note of the three songs", list(heard.P))
    check(list(heard.T) == EXPECTED_TRIANGLE, "triangle plays every note of the three songs", list(heard.T))
    print(failures == 0 and "OK" or (failures .. " failure(s)"))
    emu.stop(failures)
  end
end, emu.eventType.endFrame)
