-- More than two ticks per frame (fast_tempo.mml): notes start on the right
-- frame and q, u and Q release on time, also when q reaches past 255 ticks.
local writes, started = {}, false
emu.addMemoryCallback(function(_, value)
  local volume = value & 15
  started = started or volume == 12
  if started then writes[#writes + 1] = volume ~= 0 and "+" or "-" end
end, emu.callbackType.write, 0x4000, 0x4000)

local frame = 0
emu.addEventCallback(function()
  frame = frame + 1
  if frame == 80 then
    -- One write a frame; the notes start at frames 0, 8, 16 and 24.
    local expected = "+++++---" .. "+++++---" .. "++++----" .. "+---------------"
    local actual = table.concat(writes, "", 1, math.min(#writes, 40))
    if actual == expected then
      print("PASS fast tempo gate timing")
      emu.stop(0)
    else
      print("FAIL expected " .. expected .. " got " .. actual)
      emu.stop(1)
    end
  end
end, emu.eventType.endFrame)
