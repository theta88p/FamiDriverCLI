local frame, first = 0, nil
local writes = {}
emu.addMemoryCallback(function(_, value)
  local on = (value & 15) ~= 0
  if not first and (value & 15) == 12 then first = frame end
  if first then
    local i = frame - first + 1
    writes[i] = (writes[i] or "") .. (on and "+" or "-")
  end
end, emu.callbackType.write, 0x4000, 0x4000)

emu.addEventCallback(function()
  frame = frame + 1
  if frame == 60 then
    -- Each sign is one pulse volume write. A first-tick event splits
    -- the frame (two writes), including the transition from e to f.
    local expected = "+,+,--,+,+,-,-,+,+,--,-,++"
    local actual = table.concat(writes, ",", 1, math.min(#writes, 12))
    if actual == expected then
      print("PASS tick batching and Q gate timing")
      emu.stop(0)
    else
      print("FAIL expected " .. expected .. " got " .. actual)
      emu.stop(1)
    end
  end
end, emu.eventType.endFrame)
