-- Hunt 200 "fehler" 5: a claim never reaches a poster who was offline until his bounty ran out.
-- The shooter sends his claim C at the kill, and again only when he hears a bounty message of the poster
-- (RealmBounty.lua ownerSeen, called from Receive). RB.Round never sends C. A poster whose bounty has run out sends no
-- bounty message any more (Round: no B, and b only while "at < e.t + life()"). So: kill on day 6 while the poster is
-- offline, the poster comes back on day 8: both are online together for a day, the claim stays "sent" for good. From
-- day 7 after the kill the honest shooter may say "not paid" about an honest poster who never heard of the kill.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, GUID = "Taeter-Lamm", "Player-93-0000BEEF"

test("poster offline at the kill, back after the bounty ran out: the claim still arrives", function()
  local W, X, a, b = F.world(2)
  W.guids = true
  F.wanted(a); F.wanted(b)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(b.ns.RealmBounty.Post(KEY, 50)); W.run(30)
  ok(a.ns.RealmBounty.Has(KEY), "the shooter heard the bounty")
  local db = F.logout(b)
  W.run(6 * F.DAY)
  F.wanted(a)   -- (still most wanted)
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); a.fire("PARTY_KILL", a.env.UnitGUID("player"), GUID)
  W.run(600)
  eq(#a.ns.RealmBounty.Earned(), 1, "the kill is the shooter's record"); eq(a.ns.RealmBounty.Earned()[1].state, "sent")
  W.run(2 * F.DAY - 600)
  b = F.login(W, X, b, db)
  W.run(F.DAY)   -- both online, in the same channel, for a whole day
  print(("  claims at the poster: %d, shooter's record: %s, C sent: %d"):format(#b.ns.RealmBounty.Claims(),
    a.ns.RealmBounty.Earned()[1].state, N.count(a, "sent.C")))
  eq(#b.ns.RealmBounty.Claims(), 1, "the poster knows of the kill")
end)

M.done("fehler_05_anspruch_nach_ablauf")
