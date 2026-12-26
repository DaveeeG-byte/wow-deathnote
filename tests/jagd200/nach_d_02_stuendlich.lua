-- after-hunt 200 d 02 (behind the switch): fix-nach-b.md says "every answer ends that: then the old gap holds again (open:
-- once a day)". RB.Round calls sendC(x, false) for a record without x.no, which sets x.no = 1: the first daily try after
-- the answer puts the record back into "once an hour", for up to 14 days, half of it over the channel.
arg[0] = (arg[0]:match("^(.*)/") or ".") .. "/_"
local F = dofile(arg[0]:match("^(.*)/") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, GUID, H = "Taeter-Lamm", "Player-93-0000BEEF", 3600
test("an answered claim (open) is asked for about once a day while the poster is away", function()
  local W, X, p, s = F.world(2)
  W.guids = true
  F.wanted(p); F.wanted(s)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(p.ns.RealmBounty.Post(KEY, 50)); W.run(120)
  s.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); s.fire("PARTY_KILL", s.env.UnitGUID("player"), GUID); W.run(60)
  eq(s.ns.RealmBounty.Earned()[1].state, "open"); eq(s.ns.RealmBounty.Earned()[1].no, nil)
  F.logout(p, W)
  W.run(30 * H)
  local n = N.count(s, "sent.C")
  W.run(48 * H)
  local two = N.count(s, "sent.C") - n
  print("claims in two days after the answer: " .. two)
  ok(two <= 6, "two days: " .. two)
end)
M.done("nach_d_02_stuendlich")
