-- Example for RevengeBookAPI (see API.md): thanks everybody who avenged you, each of them once.
local ADDON = ...

local function thank(info)
  local db = RevengeBookExampleDB
  if db.seen[info.id] then return end
  db.seen[info.id] = info.time
  if info.time > db.last then db.last = info.time end
  print(("%s avenged you: %s is down."):format(info.avenger, info.target or "?"))
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
  RevengeBookExampleDB = RevengeBookExampleDB or { seen = {}, last = 0 }
  local API = RevengeBookAPI
  if not API or API.API_VERSION < 1 then return end      -- Revenge Book is not installed
  -- what came in while this addon was off; ten minutes of overlap, `seen` drops the repeats
  for _, info in ipairs(API.GetAvengers(RevengeBookExampleDB.last - 600)) do thank(info) end
  for id, time in pairs(RevengeBookExampleDB.seen) do
    if time < RevengeBookExampleDB.last - 600 then RevengeBookExampleDB.seen[id] = nil end
  end
  -- and from now on
  API.RegisterCallback(ADDON, "AVENGED", function(event, info) thank(info) end)
end)
