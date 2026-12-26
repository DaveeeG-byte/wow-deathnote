-- after-hunt 200 a 42: the switch is off (Realm.GATE = false, no beta), nothing of the realm part runs. Still the book of
-- the guild bounties lays a payment on another debt than 1.10.0 did: two open guild debts to the same shooter, 30g (older)
-- and 50g (newer), a letter with 50g. 1.10.0 booked the oldest one the gold covers (30g); the new rule Debt.Next books the
-- one of exactly this sum (50g). With the switch off nothing may differ from 1.10.0 but "signs and photos" and the API.
-- Run from the project root: luajit tests/jagd200/nach_a_42_gildenschuld_anders.lua   (needs the tag v1.10.0)
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or "."
package.path = here .. "/../?.lua;" .. package.path
arg[0] = here .. "/../x.lua"
local D = require("_de1100")
local H = D.H
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(H.DIR, "v1.10.0", "Debt.lua")
if not OLD then print("skipped: " .. tostring(why)); os.exit(0) end
local OLDFILES = {}
for _, f in ipairs(D.files()) do local h = io.open(OLD .. f, "r"); if h then h:close(); OLDFILES[#OLDFILES + 1] = f end end
local red = 0
local function check(what, ok, more) print((ok and "ok    " or "ROT   ") .. what .. (not ok and more and ("  -> " .. tostring(more)) or "")); if not ok then red = red + 1 end end

local function booked(old)
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G, old and { dir = OLD, files = OLDFILES, version = "1.10.0" } or nil)
  b.login()
  local Debt = b.ns.Debt
  local gate = b.ns.Realm and b.ns.Realm.GATE
  local t = b.env.time()
  local list = { { key = "Taeter-Lamm", by = "Anton Wurst", t = t - 7200, g = 30, state = "open" },
                 { key = "Boese-Wicht", by = "Anton Wurst", t = t - 3600, g = 50, state = "open" } }
  Debt.OwedTo = function() return { list[1], list[2] } end      -- the open guild debts to Anton, oldest first
  local out = {}
  Debt.Pay = function(c) out[#out + 1] = c.g; return true end
  Debt.Book("Anton Wurst", 50, "mail")
  return table.concat(out, "+"), gate
end
local was = booked(true)
local now, gate = booked(false)
GitBase.Clean()
check("setup: the switch is off as shipped", gate == false, tostring(gate))
check("setup: 1.10.0 books the older debt of 30g", was == "30", was)
check("switch off: 50g to Anton pay the same guild debt as in 1.10.0", now == was, "1.10.0 booked " .. was .. "g, now " .. now .. "g")
os.exit(red == 0 and 0 or 1)
