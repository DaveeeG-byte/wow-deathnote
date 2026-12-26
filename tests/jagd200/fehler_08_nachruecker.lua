-- Hunt 200 "fehler" 8: the honest second shooter who moves up while he is offline never learns of it.
-- A liar claims the kill with an earlier time (bericht-kopfgeld.md: "stands in front until he is declined"). The honest
-- shooter is told "no bounty" (Q 3, his record: gone). When the poster declines the liar, the honest claim becomes the
-- open debt and one receipt Q 0 goes out, once, as a whisper. Is the shooter offline at that moment, nothing ever
-- repeats it: the poster repeats receipts only on a repeated claim (ON.C), and a record that is "gone" never claims
-- again (mayResend: sent and open only). The poster's book shows the debt and pays; the shooter's book shows "no
-- bounty", RB.Incoming does not take the gold for it (gone is not WAITING), no R goes out, the payment is never
-- confirmed and never counts for the board of the avengers.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY, GUID = "Taeter-Lamm", "Player-93-0000BEEF"

test("declined liar in front, honest shooter offline at that moment: his record becomes open, the gold is recognised", function()
  local W, X, p, s = F.world(2)
  W.guids = true
  F.wanted(p); F.wanted(s)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = GUID, level = 60 })
  ok(p.ns.RealmBounty.Post(KEY, 50)); W.run(120)
  local b = p.ns.RealmBounty.OwnList()[1].t
  -- the liar: a kill 100 s ago, before the honest one
  F.forge(p, "Luegen Baron", "C", { "Anton Wurst", KEY, time() - 100, b, 1434 }, 60, "WHISPER")
  s.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); s.fire("PARTY_KILL", s.env.UnitGUID("player"), GUID)
  W.run(60)
  local liar, honest
  for _, c in ipairs(p.ns.RealmBounty.Claims()) do if c.by == "Luegen Baron" then liar = c else honest = c end end
  eq(liar.state, "open"); eq(honest.state, "later"); eq(s.ns.RealmBounty.Earned()[1].state, "gone")
  -- the shooter logs out; the poster looks at the evidence and declines the liar
  local db = F.logout(s, W)
  W.run(3600)
  ok(p.ns.RealmBounty.Decide(liar, "declined")); eq(honest.state, "open", "the honest claim is the debt now")
  W.run(3600)
  s = F.login(W, X, s, db)
  for _ = 1, 4 do W.run(12 * 3600); pcall(F.wanted, p); pcall(F.wanted, s) end   -- two days, both online
  local x = s.ns.RealmBounty.Earned()[1]
  print(("  poster's claim: %s, shooter's record after two days together: %s"):format(honest.state, x.state))
  -- the poster pays by mail; the shooter takes the gold
  s.env.GetInboxHeaderInfo = function() return "icon", "icon", "Anton Wurst", "", 50 * 10000 end
  s.env.TakeInboxMoney = s.env.TakeInboxMoney or function() end
  local n = s.ns.RealmBounty.Incoming("Anton Wurst", 50, "mail")
  print(("  50 gold of the poster by mail: %d record(s) booked as received"):format(n))
  eq(x.state == "open" or x.state == "paid", true, "the shooter knows that he is owed")
  eq(n, 1, "the gold of the poster is taken for the record")
end)

M.done("fehler_08_nachruecker")
