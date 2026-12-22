-- Two ticks per frame (tick_batch.mml): each device is written once a frame,
-- with the state after the last tick. Q4 key-off timing is kept, a note that
-- ends within the frame is silent, and a key-off is still output when the track
-- ends in the same frame.

local frame, first = 0, nil
local pulse1, pulse2 = {}, {}

local function record(writes, value)
  if first then
    local i = frame - first + 1
    writes[i] = (writes[i] or "") .. ((value & 15) ~= 0 and "+" or "-")
  end
end

-- Pulse 2 is recorded from the same frame: its registers are written later.
emu.addMemoryCallback(function(_, value)
  if not first and (value & 15) == 12 then first = frame end
  record(pulse1, value)
end, emu.callbackType.write, 0x4000, 0x4000)
emu.addMemoryCallback(function(_, value) record(pulse2, value) end, emu.callbackType.write, 0x4004, 0x4004)

local failures = 0
local function check(name, writes, expected)
  local actual = table.concat(writes, ",", 1, math.min(#writes, 12))
  if actual == expected then
    print("PASS " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name .. ": expected " .. expected .. " got " .. actual)
  end
end

emu.addEventCallback(function()
  frame = frame + 1
  if frame == 60 then
    check("one write a frame and Q gate timing", pulse1, "+,+,-,+,+,-,-,+,+,-,-,+")
    check("short notes and the end of the track", pulse2, "+,-,-,+,+,-,-,-,-,+,-,-")
    emu.stop(failures)
  end
end, emu.eventType.endFrame)
