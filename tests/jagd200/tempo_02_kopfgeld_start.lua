-- Hunt 200 tempo, find 2: RealmBounty.lua repairs its whole table in one piece at the start (start -> RB.Sanitize on READY
-- and when the player joins in), while Realm.lua and RealmHonor.lua go in pieces. With the caps of Realm.C.BOUNTY reached
-- (300 posters x 60 words about them) that is 37,000 checks of a name in one frame; the plan allows 5 ms in one piece.
--   luajit tests/jagd200/tempo_02_kopfgeld_start.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
local realm, epoch = T.full()
local bounty = realm.bounty
realm.bounty, realm.killers, realm.tiers, realm.honor = nil, {}, {}, nil

-- the start itself, three times (the time of the frame of READY with and without the table)
local function ready(b)
  realm.bounty = b
  collectgarbage()
  local c = os.clock()
  local ns, M = T.logic(realm, epoch)
  return (os.clock() - c) * 1e3, ns, M
end
local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in pairs(v) do o[k] = copy(x) end return o end
local with, without = 1e9, 1e9
for _ = 1, 3 do without = math.min(without, (ready(nil))); with = math.min(with, (ready(copy(bounty)))) end
print(("  frame of READY: %.0f ms without a bounty table, %.0f ms with the fullest one (best of 3) -> %.0f ms more in one piece"):format(without, with, with - without))

-- counted: the checks of a name within the one call that starts the bounty part (the player joins in)
local _, ns, M = ready(nil)
local R = ns.Realm
R.SetJoin(false)
ns.Store.DB().realm.bounty = copy(bounty)
local n = {}
T.count(n, R, "SenderKey")
local timers = #M.timers
local c = os.clock()
R.SetJoin(true)
local ms = (os.clock() - c) * 1e3
M.Advance(5)   -- (the fix takes the long part in pieces; the caps were lowered with find 6)
local own = #ns.RealmBounty.OwnList()
print(("  joining in: %d checks of a name (Realm.SenderKey) in one call, %.0f ms, %d timers set by it"):format(n.SenderKey or 0, ms, #M.timers - timers))
local posters = 0
for _ in pairs(ns.Store.DB().realm.bounty.morale) do posters = posters + 1 end
T.check("the table was taken (every poster, 3 own bounties)", posters == R.C.BOUNTY.POSTERS_MAX and own == 3, posters .. " / " .. own)
T.check("the start of the bounty part checks at most 2000 names in one piece", (n.SenderKey or 0) <= 2000, n.SenderKey)
T.check("the fullest bounty table costs the frame of READY less than 25 ms more (was 214 to 373; goal 5, room for a busy machine)", with - without < 25, ("%.0f ms"):format(with - without))
T.done()
