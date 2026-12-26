-- After-hunt b, 1 (on the fix of hunt "fehler" 5): the claim still does not reach a poster whose bounty ran out, when
-- the shooter's evenings begin before the poster's. RealmBounty.lua Round asks again by the clock: mayResend(x, t, true)
-- lets a record "sent" go every C.CLAIM_GAP_LONG (4 hours), and sendC sets x.c whether anybody was there or not. A
-- session shorter than four hours so asks exactly once, a minute after the login. A poster who logs in later that
-- evening sends nothing about a bounty that is over, so ownerSeen never runs either. Six evenings, two hours together
-- on each: the poster never hears of the kill; from day 7 after it the honest shooter may report him as "not paid".
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, GUID = "Taeter-Lamm", "Player-93-0000BEEF"

test("shooter plays 19 to 22:30, poster 20 to 22: after six such evenings the poster knows of the kill", function()
  local W, X, a, b = F.world(2)
  W.guids = true
  F.wanted(a); F.wanted(b)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(b.ns.RealmBounty.Post(KEY, 50)); W.run(30)
  ok(a.ns.RealmBounty.Has(KEY), "the shooter heard the bounty")
  local dbB = F.logout(b, W)
  W.run(6 * F.DAY)
  F.wanted(a)
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); a.fire("PARTY_KILL", a.env.UnitGUID("player"), GUID)
  W.run(600)
  eq(a.ns.RealmBounty.Earned()[1].state, "sent")
  local dbA = F.logout(a, W)
  W.run(2 * F.DAY)   -- the bounty has run out
  local together = 0
  for _ = 1, 6 do
    a = F.login(W, X, a, dbA); W.run(3600)
    b = F.login(W, X, b, dbB); W.run(2 * 3600); together = together + 2
    dbB = F.logout(b, W); W.run(1800)
    dbA = F.logout(a, W); W.run(F.DAY - 3.5 * 3600)
  end
  local x
  for _, y in ipairs(dbA.realm.sides and (dbA.realm.bounty or {}).earned or dbA.realm.bounty.earned) do x = x or y end
  local claims = dbB.realm.bounty.claims
  print(("  hours online together: %d, claims at the poster: %d, shooter's record: %s, asked on its last day: %s"):format(
    together, #claims, x.state, tostring(x.cn)))
  eq(#claims, 1, "the poster knows of the kill")
end)

M.done("nach_b_01_abendspieler")
