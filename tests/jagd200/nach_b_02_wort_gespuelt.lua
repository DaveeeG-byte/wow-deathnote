-- After-hunt b, 2 (on the fix of hunt "fehler" 9): a poster washes his own word "paid" out of the others' memory.
-- "Not received" counts only when this client holds the poster's Q 1 for that shooter and kill (said: morale.rep).
-- rep keeps C.SHOOTERS_MAX = 6 shooters per poster, the oldest kill goes (note). The poster's changed client says
-- "paid" to three shooters (their books read "reported as paid", the bounties are over, he pays nothing) and then
-- "paid" to six names he made up, with later kill times. Every client that heard it forgets the three real words; when
-- the three may report him a week later, their N is "unproven". fix-fehler.md says: three shooters he told "paid" can
-- still mark him. With seven more messages they cannot.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, P = "Taeter-Lamm", "Nie Zahler"
local SHOOTERS = { "Emil Rot", "Frida Blau", "Gustav Gelb" }

local function run(wash)
  local W, X, a = F.world(1)
  F.wanted(a)
  local B = a.ns.RealmBounty
  local t0 = time()
  F.forge(a, P, "B", { KEY, 50, t0 }); W.run(5)
  eq((B.Total(KEY)), 50, "the bounty was heard")
  -- (kill times within the minute the bounty stood for this client: the first "paid" ends it)
  for i, s in ipairs(SHOOTERS) do F.forge(a, P, "Q", { s, KEY, t0 + i, t0, 1, 50 }) end
  if wash then for i = 1, 6 do F.forge(a, P, "Q", { "Nie" .. string.char(96 + i) .. " Mand", KEY, t0 + 10 + i, t0, 1, 50 }); W.run(700) end end
  W.run(7.2 * F.DAY)
  for i, s in ipairs(SHOOTERS) do F.forge(a, s, "N", { P, KEY, t0 + i, t0 }); W.run(600) end
  local mo, n = B.Morale(P)
  local reps = 0
  for _, m in pairs(a.env.DeathNoteDB.realm.bounty.morale) do for _ in pairs(m.rep) do reps = reps + 1 end end
  print("  words paid kept: " .. reps)
  for k, v in pairs(B.Counters()) do if k:find("drop") then print("   ", k, v) end end
  print(("  washed: %s, morale: %s (%s), N unproven: %d"):format(tostring(wash), tostring(mo), tostring(n),
    B.Counters and (B.Counters()["drop.N.unproven"] or 0) or -1))
  return mo
end

test("control: he said 'paid' to three who got nothing: marked", function() eq(run(false), "unpaid") end)
test("the same, and six more 'paid' to invented names: still marked", function() eq(run(true), "unpaid") end)

M.done("nach_b_02_wort_gespuelt")
