-- 2.0.0 reach bounty: the alarm for a bounty in reach hangs on no guild (part 1), and the hook of the tracker is set again
-- after a fight, whether RealmBounty.Any is there or not, without building the realm's list (part 2; Alert.lua).
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local function world(guild, tag)
  local W = B.world("notebook", "deDE", {})
  W.AM.units.player.guild = guild
  W.AM.FireEvent("PLAYER_GUILD_UPDATE", "player"); W.tick(3)
  check(tag .. "the client says so", (_G.IsInGuild() and true or false) == (guild ~= nil) and _G.GetGuildInfo("player") == guild)
  return W
end
local function comes(W, tag)
  W.AM.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = "Player-9-Taeter" })
  W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.tick(1)
  check(tag .. "he comes in sight: the alarm", W.shown("DeathNoteAlert"))
  check(tag .. "no error", W.errors() == 0, select(2, W.errors()))
end

-- 1: the plain way, nothing touched
for _, guild in ipairs({ "Testgilde", false }) do
  local tag = (guild and "in a guild: " or "in no guild: ")
  local W = world(guild or nil, tag)
  W.bounty("Anna Apfel", 70); W.tick(3)
  check(tag .. "the tracker looks for him", W.ns.Tracker.bountyHook ~= nil)
  comes(W, tag)
end

-- 2: after a fight
for _, any in ipairs({ false, true }) do
  local tag = any and "fight, with RealmBounty.Any: " or "fight, without RealmBounty.Any: "
  local W = world(nil, tag)
  local ns = W.ns
  local asked = 0
  if any then ns.RealmBounty.Any = function() asked = asked + 1; return ns.RealmBounty.Has(B.KEY) end else ns.RealmBounty.Any = nil end
  ns.Alert.Watch()
  check(tag .. "no bounty, no hook", ns.Tracker.bountyHook == nil)
  local lists, list, watch = 0, ns.Realm.List, ns.Alert.Watch
  local inside = false
  ns.Realm.List = function(...) if inside then lists = lists + 1 end return list(...) end
  ns.Alert.Watch = function() inside = true; watch(); inside = false end
  W.combat(true)
  W.bounty("Anna Apfel", 70); W.tick(3)
  check(tag .. "heard in the fight: the hook", ns.Tracker.bountyHook ~= nil)
  ns.Tracker.bountyHook = nil              -- as if the question had failed in the fight
  W.combat(false)
  check(tag .. "it is asked again right after it", ns.Tracker.bountyHook ~= nil)
  check(tag .. "the question builds no list", lists == 0, lists)
  if any then check(tag .. "that one is asked", asked > 0) end
  comes(W, tag)
end
B.done("reachb200 alarm")
