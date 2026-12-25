-- Hunt 200 (feature), finding 3: API.md against API.lua. API.md: confidence "certain" = "the player's own game confirmed
-- it (his killing blow, an honorable kill, gold by mail or trade)". A Most Wanted bounty the player RECEIVES by mail,
-- recognised by his own client (way = "mail"), comes as BOUNTY_PAID with confidence "reported".
-- (changed by the fixer: decided for the code, API.md says "reported" now.) Red while API.md and the code disagree.
package.path = "tests/?.lua;" .. package.path
local T = require("_kopf200")
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end

local b, a = T.drei(50)
local got = {}
a.env.RevengeBookAPI.RegisterCallback("hunt", "BOUNTY_PAID", function(_, info) got[#got + 1] = info end)
T.toetet(a); T.lauf()
T.brief(b, a, 50); T.lauf()      -- Berta sends the letter
T.nimmt(a); T.lauf()             -- Anton takes the gold out of it: his client books "received by mail"
check("one BOUNTY_PAID for the shooter", #got == 1, #got)
local i = got[1] or {}
check("way = mail, source = realm", i.way == "mail" and i.source == "realm", tostring(i.way) .. " " .. tostring(i.source))
local h = io.open("API.md"); local doc = h:read("*a"); h:close()
local row = doc:match("\n| `confidence` |([^\n]*)") or ""
check("API.md says so: only gold he sent is certain, gold he received is reported", i.confidence == "reported"
  and row:find("gold he **sent** by mail or trade", 1, true) and row:find("gold he received", 1, true), i.confidence)
os.exit(bad == 0 and 0 or 1)
