-- Relative track volumes stop at 0 and 15 (volume_limit.mml). A relative
-- volume after the limit counts from the limit: v15 v+2 v-3 is 12.

local frame, volume, last = 0, nil, nil
local seen = {}

emu.addMemoryCallback(function(_, value) volume = value & 15 end, emu.callbackType.write, 0x4000, 0x4000)

emu.addEventCallback(function()
  frame = frame + 1
  if volume and volume ~= last then
    last = volume
    seen[#seen + 1] = volume
  end
  if frame == 300 then
    local actual, expected = table.concat(seen, ","), "15,12,15,12,0,1"
    local ok = actual == expected
    print(ok and "PASS volume limits" or ("FAIL volume limits: expected " .. expected .. " got " .. actual))
    emu.stop(ok and 0 or 1)
  end
end, emu.eventType.endFrame)
