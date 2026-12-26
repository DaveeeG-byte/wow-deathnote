-- Hunt 200 tempo, find 4: the view "Bounties" of the tab reads everything anew on every refresh (RealmBountyUI.lua, Show ->
-- RBU.Load), and a click on a row is such a refresh (Pick -> ShowRight -> Show). With the caps reached one click reads the
-- realm's list, asks Realm.Get once per claim and record (each builds a row with its zones), RealmBounty.Rows twice per
-- target and the paying habit of every poster each time: 12 ms and half a megabyte of garbage for a click that changes
-- no data.   luajit tests/jagd200/tempo_04_kopfgeldansicht.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local realm, epoch = T.full()
local W = T.book(realm, epoch)
local ns, AM, BM = W.ns, W.AM, W.BM
local R, RB, RBU = ns.Realm, ns.RealmBounty, ns.RealmBountyUI
ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
ns.UI.SetFilter("reach"); W.tick(); W.settle()
ns.RealmUI.SetView("bounty"); W.tick(); W.settle()
local rows = {}
for _, f in ipairs(BM.frames) do
  if f._kind == "Button" and f.item and f.item.kind and f:IsVisible() then rows[#rows + 1] = f end
end
T.check("the view shows rows", #rows >= 5, #rows)
local n = {}
T.count(n, R, "List"); T.count(n, R, "Get"); T.count(n, RB, "Rows"); T.count(n, RB, "Morale"); T.count(n, RBU, "Load")
local function measure(label, fn)
  for k in pairs(n) do n[k] = 0 end
  collectgarbage(); collectgarbage("stop")
  local m0, c = collectgarbage("count"), os.clock()
  fn()
  local ms, kb = (os.clock() - c) * 1e3, collectgarbage("count") - m0
  collectgarbage("restart")
  print(("  %s: RBU.Load %d, Realm.List %d, Realm.Get %d, RealmBounty.Rows %d, RealmBounty.Morale %d | %.1f ms, %.0f KB (the mock's widgets included)")
    :format(label, n.Load or 0, n.List or 0, n.Get or 0, n.Rows or 0, n.Morale or 0, ms, kb))
  return (n.Get or 0) + (n.Rows or 0) + (n.Morale or 0)
end
local click = measure("a click on another row", function() W.click(rows[3]); W.tick(0.1) end)
local click2 = measure("a click on the row before", function() W.click(rows[2]); W.tick(0.1) end)
local best = 1e9
for _ = 1, 5 do local c = os.clock(); RBU.Load(); best = math.min(best, (os.clock() - c) * 1e3) end
print(("  RBU.Load alone: %.1f ms (best of 5)"):format(best))
T.check("a click on a row reads the data of at most 20 players again", click <= 20, click .. " reads")
T.check("the next click as well", click2 <= 20, click2 .. " reads")
T.check("RBU.Load stays under 5 ms with the fullest table", best < 5, ("%.1f ms"):format(best))
T.done()
