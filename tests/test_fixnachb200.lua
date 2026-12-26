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

test("1: who moved up while he was away learns it on one evening, though he logs in an hour before the poster, once the poster says anything", function()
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
  p = F.login(W, X, p, dbP); W.run(600)
  -- (answered before, he is asked once a day only while nothing is heard of him: after-hunt d 02)
  F.forge(s, "Anton Wurst", "D", { "Rabe Schwarz", "", "r", 60, "", time() - 60, 1434, 40, "", 9, "000" }, p.env.UnitLevel("player"))
  W.run(1100)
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

local P, R1 = "Nie Zahler", "Emil Rot"
local function paid(a, name, t, b) F.forge(a, P, "Q", { name, KEY, t, b, 1, 50 }); return a end
local function invented(W, a, n, t, b) for i = 1, n do paid(a, "Nie" .. string.char(96 + i) .. " Mand", t + i % 5, b); W.run(700) end end
local function rep(a) local _, m = next(a.env.DeathNoteDB.realm.bounty.morale); return m.rep end
local function board(a, name, t) F.forge(a, name, "A", { "Taeter Lamm", t, 1434, "WARRIOR", 0, "-" }) end

test("2: the poster's word for a kill the shooter stated gets in though six invented names were first, and stays", function()
  local W, X, a = F.world(1)
  F.wanted(a)
  local b = time()
  F.forge(a, P, "B", { KEY, 50, b }); W.run(5)
  board(a, R1, b + 2); W.run(5)
  invented(W, a, 6, b + 10, b); eq(rep(a)["Emil-Rot"], nil)
  paid(a, R1, b + 2, b); ok(rep(a)["Emil-Rot"], "the known shooter took a place")
  paid(a, "Frida Blau", b + 2, b); eq(rep(a)["Frida-Blau"], nil, "an unknown one waits")
  -- nor can another kill under his own name wash it out
  paid(a, R1, b + 63, b)
  invented(W, a, 9, b + 20, b); eq(rep(a)["Emil-Rot"].t, b + 2)
  W.run(7.2 * F.DAY); F.forge(a, R1, "N", { P, KEY, b + 2, b })
  eq(a.ns.RealmBounty.Counters()["drop.N.unproven"], nil)
  -- six places, whatever is said
  local n = 0; for _ in pairs(rep(a)) do n = n + 1 end; eq(n, 6)
end)

test("2: after two weeks an unknown one gives way to the next", function()
  local W, X, a = F.world(1)
  F.wanted(a)
  local b = time()
  F.forge(a, P, "B", { KEY, 50, b }); W.run(5)
  invented(W, a, 6, b + 10, b); W.run(15 * F.DAY)
  F.wanted(a); b = time()
  F.forge(a, P, "B", { KEY, 50, b }); W.run(5)
  paid(a, R1, b + 2, b); ok(rep(a)["Emil-Rot"])
end)

-- from..to: victims who name the killer; their guilds repeat after g
local function name3(R, from, to, guild, g)
  for i = from, to do
    ok(R.Hear("V" .. string.char(96 + i) .. " Opfer", { name = "Grimm Zorn", class = "ROGUE", level = 60, guild = guild, t = time() - 60 - (i % 3) * F.DAY,
      map = 1434, vl = 40, vg = "Gilde " .. string.char(97 + i % g), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 }))
  end
  return R.Get("Grimm-Zorn") and R.Get("Grimm-Zorn").guild
end
test("3: the guild: four name it, or five of two guilds: nothing; five of three guilds: shown; half of those who name one: nothing", function()
  local W, X, a = F.world(1)
  local R = a.ns.Realm
  name3(R, 1, 5, "", 5)
  eq(name3(R, 6, 9, "Nacht", 5), ""); eq(name3(R, 10, 10, "Nacht", 5), "Nacht", "five of ten, the others name none")
  eq(name3(R, 11, 15, "Morgen", 5), ""); eq(name3(R, 16, 16, "Nacht", 5), "Nacht", "six of eleven")
  W, X, a = F.world(1); R = a.ns.Realm
  name3(R, 1, 5, "", 5)
  eq(name3(R, 6, 11, "Nacht", 2), "")
end)

M.done("test_fixnachb200")
