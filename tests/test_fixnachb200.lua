-- 2.0.0, the fixes of the second hunt after the fixes: the edges beside its proofs (tests/jagd200/nach_b_*.lua). All
-- names are made up.
arg[0] = (arg[0]:match("^(.*)/") or ".") .. "/jagd200/_"   -- (_fehler.lua looks for its neighbours there)
local F = dofile(arg[0]:match("^(.*)/") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, GUID, H = "Taeter-Lamm", "Player-93-0000BEEF", 3600

-- poster p with a bounty on KEY that shooter s heard
local function pair()
  local W, X, p, s = F.world(2)
  W.guids = true
  F.wanted(p); F.wanted(s)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(p.ns.RealmBounty.Post(KEY, 50)); W.run(120)
  return W, X, p, s
end
local function kill(s) s.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); s.fire("PARTY_KILL", s.env.UnitGUID("player"), GUID) end
local function asked(s) return N.count(s, "sent.C") end   -- how often a claim went out

test("1: who moved up while he was away learns it on one evening, though he logs in an hour before the poster", function()
  local W, X, p, s = pair()
  local b = p.ns.RealmBounty.OwnList()[1].t
  F.forge(p, "Luegen Baron", "C", { "Anton Wurst", KEY, time() - 100, b, 1434 }, 60, "WHISPER")
  kill(s); W.run(60)
  eq(s.ns.RealmBounty.Earned()[1].state, "gone")
  local dbS = F.logout(s, W)
  for _, c in ipairs(p.ns.RealmBounty.Claims()) do if c.by == "Luegen Baron" then ok(p.ns.RealmBounty.Decide(c, "declined")); break end end
  W.run(600)
  local dbP = F.logout(p, W)
  W.run(8 * F.DAY)   -- (the bounty has run out, the poster has nothing to say any more)
  s = F.login(W, X, s, dbS); W.run(H); eq(s.ns.RealmBounty.Earned()[1].state, "gone")
  p = F.login(W, X, p, dbP); W.run(2 * H)
  eq(s.ns.RealmBounty.Earned()[1].state, "open")
end)

test("1: any message of the poster calls the claim up within a round", function()
  local W, X, p, s = pair()
  F.logout(p, W)
  kill(s); W.run(300)
  local n = asked(s)
  eq(s.ns.RealmBounty.Earned()[1].no, 1)
  F.forge(s, "Anton Wurst", "D", { "Rabe Schwarz", "", "r", 60, "", time() - 60, 1434, 40, "", 9, "000" })
  W.run(1100)
  eq(asked(s), n + 1); eq(s.ns.RealmBounty.Earned()[1].no, nil); eq(s.ns.RealmBounty.Earned()[1].cn, 1)
end)

test("1: into the silence once an hour, no more; many of them never keep another one waiting", function()
  local W, X, p, s = pair()
  F.logout(p, W)
  kill(s); W.run(300)
  local list = s.env.DeathNoteDB.realm.bounty.earned
  for i = 1, 19 do
    local x = F.copy(list[1])
    x.owner = "Aus Lober" .. string.char(96 + i)
    list[#list + 1] = x
  end
  W.run(6 * H)
  local n = asked(s)
  for i, x in ipairs(list) do ok(x.c > time() - 5 * H, "record " .. i .. " was asked for") end
  W.run(6 * H)
  local rate = (asked(s) - n) / 6
  ok(rate >= 4 and rate <= 10, "an hour: " .. rate)
  for i = 2, #list do list[i] = nil end
  n = asked(s); W.run(6 * H)
  local one = asked(s) - n
  ok(one >= 3 and one <= 6, "one record in six hours: " .. one)
end)

test("1: answered, it is asked for once a day only", function()
  local W, X, p, s = pair()
  kill(s); W.run(60)
  eq(s.ns.RealmBounty.Earned()[1].state, "open"); eq(s.ns.RealmBounty.Earned()[1].no, nil)
  F.logout(p, W)
  local n = asked(s)
  W.run(20 * H)
  eq(asked(s), n)
end)

M.done("test_fixnachb200")
