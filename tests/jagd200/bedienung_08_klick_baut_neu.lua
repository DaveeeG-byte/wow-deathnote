-- hunt 200 bedienung 08: in the view Bounties every click on a row reads and sorts the whole list again (Realm.List,
-- RealmBounty.Rows and Morale for every target), where a click in Wanted reads nothing. With 50 bounties: 1 + 103 + 103
-- reads for one click. Run from the project root: luajit tests/jagd200/bedienung_08_klick_baut_neu.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 5000, plain = true })
local ns = W.ns
W.most(50); W.pass()
for i, r in ipairs(ns.Realm.List({})) do
  W.net.inject("Geber" .. D.Q.word(i) .. " Gold", "B", { r.key, tostring(10 + i), tostring(_G.time() - 60) }, 60)
end
W.net.deliver(); W.pass()
check("setup: 50 bounties in reach", #ns.Realm.List({ bounty = true }) == 50)
local n = { list = 0, rows = 0, morale = 0 }
local function count(t, name, slot) local f = t[name]; t[name] = function(...) n[slot] = n[slot] + 1; return f(...) end end
count(ns.Realm, "List", "list"); count(ns.RealmBounty, "Rows", "rows"); count(ns.RealmBounty, "Morale", "morale")
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
n.list, n.rows, n.morale = 0, 0, 0
W.click(W.rows()[4]); W.settle()
check("Wanted: a click on a row reads no list", n.list == 0, n.list)
W.view()
n.list, n.rows, n.morale = 0, 0, 0
W.click(W.brows()[4]); W.settle()
check("Bounties: a click on a row reads no list either", n.list == 0, ("Realm.List %d, Rows %d, Morale %d"):format(n.list, n.rows, n.morale))
check("Bounties: a click asks only for the rows it shows", n.rows <= 20, n.rows)
D.done("bedienung 08 klick baut neu")
