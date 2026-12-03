-- ja40: package 3 took the tab Unsolved out of the band (Wanted, Death Log, Bounties, Guild & Friends, Rap Sheet).
-- README ("Bounties tab") still calls Bounties "The fourth tab" and CHANGELOG 1.9.0 "fourth in the band" (while its
-- own section Changed lists it third); README ("Death Log") still calls the Death Log "The third tab" (now second).
-- The band order is read from UX.FILTERS in UI.lua (entries with `tab = ...` are views, `pos` moves a tab).
-- usage: luajit ja40_reiterplatz.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
local function read(p) local f = assert(io.open(root .. "/" .. p)); local s = f:read("*a"); f:close(); return s end
local ui = read("DeathNote/UI.lua")
local blk = assert(ui:match("UX%.FILTERS = (%b{})"), "UX.FILTERS not found")
local band, i = {}, 0
for entry in blk:sub(2, -2):gmatch("%b{}") do
  local id = entry:match('id%s*=%s*"(%w+)"')
  if id then
    i = i + 1
    if not entry:find('tab%s*=%s*"') then band[#band + 1] = { id = id, pos = tonumber(entry:match("pos%s*=%s*([%d%.]+)")) or i } end
  end
end
table.sort(band, function(a, b) return a.pos < b.pos end)
local place = {}
for n, t in ipairs(band) do place[t.id] = n end
local WORD = { "first", "second", "third", "fourth", "fifth", "sixth" }
io.write("band: ")
for _, t in ipairs(band) do io.write(t.id, " ") end
io.write("\n")
local rot = 0
local function check(name, ok, detail)
  if not ok then rot = rot + 1; io.write("ROT ", name, ": ", detail, "\n") end
end
local readme = read("README.md"):gsub("%s+", " ")
local ch = read("CHANGELOG.md")
local a, b = ch:find("## 1.9.0", 1, true), ch:find("\n## 1.8.0", 1, true)
local log190 = ch:sub(a, b):gsub("%s+", " ")
local said = readme:match('The (%w+) tab, "Bounties"')
check("README Bounties tab", said == nil or said == WORD[place.bounty],
  ('README says "The %s tab, \\"Bounties\\"", the band has it at place %d'):format(tostring(said), place.bounty))
said = log190:match('"Bounties"%*%*, (%w+) in the band')
check("CHANGELOG 1.9.0 Added", said == nil or said == WORD[place.bounty],
  ('CHANGELOG says "%s in the band", the band has it at place %d'):format(tostring(said), place.bounty))
said = readme:match("## Death Log %b() The (%w+) tab lists your own deaths")
check("README Death Log", said == nil or said == WORD[place.journal],
  ('README says "The %s tab lists your own deaths", the band has the Death Log at place %d'):format(tostring(said), place.journal))
io.write(("ja40_reiterplatz: %d rot\n"):format(rot))
os.exit(rot == 0 and 0 or 1)
