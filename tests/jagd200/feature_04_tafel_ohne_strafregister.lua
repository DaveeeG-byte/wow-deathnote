-- Hunt 200 (feature), finding 4: the board of the avengers hangs on the rap sheet without saying so. RealmHonor sends
-- "I killed X" only on OWN_KILL of Ledger.lua, which is not fired while the switch "Strafregister" (ledger.enabled) is
-- off. Such a player kills a wanted one with a mate beside him: the mate's witness message goes out, his own never, he
-- never stands on the board and his own row says "no catch yet". (The bounty claim of RealmBounty.lua does not need the
-- rap sheet: it listens to PARTY_KILL itself.) Red while the sure killing blow of such a player counts for nothing.
package.path = "tests/?.lua;" .. package.path
local N = require("_net200_ehre")
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end

local W = N.world()
local a = W.join("Anton", "Wurst", { db = { version = 5, settings = { ledger = { enabled = false } }, enemies = {}, deaths = {} } })
local b, c = W.join("Berta", "Senf"), W.join("Cora", "Klee")
assert(a.ns.Ledger.Enabled() == false and b.ns.Ledger.Enabled() == true)
N.toNoon(a); W.wanted("Grimm Zorn")
local g = W.enemy("Grimm", "Zorn")
W.kill(a, g, b)                  -- Anton's killing blow, Berta in his group
local said = {}
for _, m in ipairs(W.said) do said[#said + 1] = m.from.name .. m.kind end
table.sort(said)
check("the avenger says his kill (A) and the mate bears witness (W)", table.concat(said, " ") == "AntonA BertaW", table.concat(said, " "))
W.pass()
check("the onlooker's board shows the catch", #c.H.List("week") == 1, #c.H.List("week"))
local mine = a.H.Mine("week")
check("the avenger's own row knows his catch", mine.catches == 1 or mine.open == 1, "catches " .. mine.catches .. ", open " .. mine.open)
os.exit(bad == 0 and 0 or 1)
