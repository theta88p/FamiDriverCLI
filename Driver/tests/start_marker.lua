-- Start position test for start_marker.mml (Mesen 2 --testrunner).
-- The ROM must boot into Music1 at the ! marker: pulse 1 plays the notes after
-- the marker in order, and the triangle plays only the note it was in.

local SONG_ADDR = 0x2086
local TILE_FONT = 0x10
-- After !: \0 = c d e c d f (o5), then b (o4), then the next passes g a ...; all with k2.
local EXPECTED_PULSE = { 74, 76, 78, 74, 76, 79, 73, 69, 71, 74 }
local EXPECTED_TRIANGLE = { 48 }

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

local function screenText(addr, length)
  local chars = {}
  for i = 0, length - 1 do
    local tile = emu.read(addr - 0x2000 + i, emu.memType.nesNametableRam)
    chars[#chars + 1] = tile >= TILE_FONT and string.char(tile - TILE_FONT) or " "
  end
  return table.concat(chars)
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

local function startsWith(values, prefix)
  for i, v in ipairs(prefix) do
    if values[i] ~= v then
      return false
    end
  end
  return true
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
  if frame == 60 then
    check(screenText(SONG_ADDR, 7) == "002/002", "boots into the song with the marker", screenText(SONG_ADDR, 7))
  end
  if frame == 600 then
    check(startsWith(heard.P, EXPECTED_PULSE), "pulse 1 plays on from the marker", list(heard.P))
    check(startsWith(heard.T, EXPECTED_TRIANGLE) and #heard.T == #EXPECTED_TRIANGLE, "triangle plays only the note it was in",
      list(heard.T))
    print(failures == 0 and "OK" or (failures .. " failure(s)"))
    emu.stop(failures)
  end
end, emu.eventType.endFrame)
