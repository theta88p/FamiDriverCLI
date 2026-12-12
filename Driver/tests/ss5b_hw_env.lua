-- Sunsoft 5B hardware envelope test for ss5b_hw_env.mml (Mesen 2 --testrunner).
-- he300,10 writes the period ($012C) and the shape to registers $0B-$0D and
-- sets the envelope bit of channel A's volume; he* clears it. Every note must
-- play, so the data after each command is read with the right length.

local EXPECTED_NOTES = 8
local failures = 0
local reg = {}			-- last value written to each 5B register
local selected = 0
local frame = 0
local periods = {}		-- channel A period at each change, from register 0/1
local lastPeriod = nil
local envelopeOnSeen, envelopeOffAfterOn = false, false

local function check(ok, name, detail)
  if ok then
    print("PASS " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name .. (detail and (": " .. detail) or ""))
  end
end

emu.addMemoryCallback(function(address, value)
  if address == 0xc000 then
    selected = value & 0x0f
  else
    reg[selected] = value
  end
end, emu.callbackType.write, 0xc000, 0xe000)

emu.addEventCallback(function()
  frame = frame + 1
  local period = (reg[0] or 0) | (((reg[1] or 0) & 0x0f) << 8)
  if reg[0] and period ~= lastPeriod then
    lastPeriod = period
    periods[#periods + 1] = period
  end
  local envelope = ((reg[8] or 0) & 0x10) ~= 0
  if envelope then
    envelopeOnSeen = true
  elseif envelopeOnSeen then
    envelopeOffAfterOn = true
  end
  if frame == 300 then
    check(reg[0x0b] == 0x2c and reg[0x0c] == 0x01, "envelope period is written",
      string.format("$0B=%s $0C=%s", tostring(reg[0x0b]), tostring(reg[0x0c])))
    check(reg[0x0d] == 10, "envelope shape is written", "$0D=" .. tostring(reg[0x0d]))
    check(envelopeOnSeen, "he300,10 turns the envelope on")
    check(envelopeOffAfterOn, "he* turns the envelope off")
    check(#periods >= EXPECTED_NOTES, "every note plays", #periods .. " of " .. EXPECTED_NOTES .. " notes")
    print(failures == 0 and "OK" or (failures .. " failure(s)"))
    emu.stop(failures)
  end
end, emu.eventType.endFrame)
