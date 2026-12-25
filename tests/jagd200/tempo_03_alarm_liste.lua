-- Hunt 200 tempo, find 3: Alert.Watch (Alert.lua, AnyOthersBounty) asks "is there any bounty in reach?" with
-- #Realm.List({ bounty = true }) > 0. That builds the list of wanted players while the book is closed, asks
-- RealmBounty.Has and Store.Get once per wanted player and builds up to 50 rows, on every GUILD_UPDATED and after every
-- wave of bounties, in combat as well. In 1.10.0 the same question was two looks into a table. In combat the list is not
-- built, so a bounty heard during a fight leaves the alarm switched off after it.
--   luajit tests/jagd200/tempo_03_alarm_liste.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local realm, epoch = T.full()
local W = T.book(realm, epoch)
local ns, AM, BM = W.ns, W.AM, W.BM
local R, RB = ns.Realm, ns.RealmBounty
local one, two = R.Count()
print(("  the fullest table: %d wanted and %d most wanted players, the book is closed"):format(one, two))
local n = {}
T.count(n, R, "List"); T.count(n, RB, "Has"); T.count(n, ns.Store, "Get")
local function watch(label, combat)
  AM.inCombat, BM.combat = combat, combat
  n.List, n.Has, n.Get = 0, 0, 0
  collectgarbage(); collectgarbage("stop")
  local m0, c = collectgarbage("count"), os.clock()
  ns.Alert.Watch()
  local ms, kb = (os.clock() - c) * 1e3, collectgarbage("count") - m0
  collectgarbage("restart")
  AM.inCombat, BM.combat = false, false
  print(("  Alert.Watch %s: Realm.List %d, RealmBounty.Has %d, Store.Get %d, %.2f ms, %.0f KB"):format(label, n.List, n.Has, n.Get, ms, kb))
  return n.Has + n.Get
end
local calm = watch("out of combat", false)
local fight = watch("in combat", true)
T.check("the alarm's hook is set (there are bounties in reach)", ns.Tracker.bountyHook ~= nil)
T.check("the question 'any bounty at all?' looks at no more than 50 players", calm <= 50, calm .. " looks")
T.check("in combat as well", fight <= 50, fight .. " looks")
n.List, n.Has, n.Get = 0, 0, 0
for _ = 1, 3 do ns:Fire("GUILD_UPDATED", "deed") end
W.tick(1)
print(("  three GUILD_UPDATED in one frame, the book closed: Realm.List %d, RealmBounty.Has %d, Store.Get %d"):format(n.List, n.Has, n.Get))
T.check("a change of the guild's list does not read the realm's list", n.List == 0, n.List .. " lists")

-- a bounty that is heard during a fight, before anybody read the list; the same without a fight as the control
local function heard(combat)
  local W2 = T.book()
  local ns2, AM2, BM2 = W2.ns, W2.AM, W2.BM
  AM2.inCombat, BM2.combat = combat, combat
  local key = W2.gank("Rabe Schwarz", 10, 5, 3)
  local ok, why = ns2.RealmBounty.Receive("B", "Berta Senf", { key = key, g = 25, t = W2.G.time() - 30 }, { level = 60 })
  W2.tick(3)
  AM2.inCombat, BM2.combat = false, false
  AM2.FireEvent("PLAYER_REGEN_ENABLED")
  W2.tick(10); W2.tick(60)
  print(("  a bounty heard %s: taken %s (%s), RealmBounty.Has %s, the alarm's hook a minute later: %s")
    :format(combat and "in combat" or "out of combat", tostring(ok), tostring(why), tostring(ns2.RealmBounty.Has(key)), ns2.Tracker.bountyHook and "set" or "missing"))
  return ok and ns2.RealmBounty.Has(key) == true, ns2.Tracker.bountyHook ~= nil
end
local stands, hook = heard(false)
T.check("control, out of combat: the bounty stands and the alarm watches", stands and hook)
stands, hook = heard(true)
T.check("in combat: the bounty stands", stands)
T.check("after the fight the alarm watches for him", hook)
T.done()
