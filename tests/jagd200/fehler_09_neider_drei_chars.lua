-- Hunt 200 "fehler" 9: ONE envious player with three throwaway characters marks any poster as "several payouts open".
-- bericht-kopfgeld.md: "one envious player: warded off" and, for three shooters in league, "damped: ... not with
-- characters more than 20 levels below the target". The level is the number the SENDER writes into the head of his
-- message (RealmNet head, Realm.LevelOK only checks that it does not jump), so a changed client writes 60 for a
-- character of level 1. Nothing else is asked of an N: no claim the poster ever got, no kill anybody saw, only a
-- bounty of the poster that stood 7 days ago. The three characters need not be online together. The poster cannot
-- clear the mark (only an R of the same three would), his gold leaves the sum for 30 days.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY = "Taeter-Lamm"

test("three fresh characters of one player, no kill, no claim: the poster is not marked", function()
  local W, X, a = F.world(1)
  F.wanted(a)
  local b = time()
  F.forge(a, "Ehrlich Zahler", "B", { KEY, 500, b }, 60); W.run(5)
  eq((a.ns.RealmBounty.Total(KEY)), 500)
  eq(a.ns.RealmBounty.Morale("Ehrlich Zahler"), "none")
  W.run(7 * F.DAY + 3600)
  -- one evening: the same player logs in three characters of level 1, one after the other
  for i, n in ipairs({ "Wegwerf Eins", "Wegwerf Zwei", "Wegwerf Drei" }) do
    F.forge(a, n, "N", { "Ehrlich Zahler", KEY, b + 600 * i, b }, 60)
    W.run(600)
  end
  pcall(F.wanted, a)
  local m, n = a.ns.RealmBounty.Morale("Ehrlich Zahler")
  print(("  the poster's paying habit after three messages: %s (%d)"):format(m, n))
  eq(m ~= "unpaid", true, "no mark from characters nobody ever saw near the target")
end)

-- the other way round: RB.Morale shows "paid" (confirmed payments by different shooters) on the word R of any
-- character alone, the poster's own second character included; no receipt of the poster, no claim, no kill
test("a poster's own throwaway character says 'I got the gold': that is not a confirmed payment", function()
  local W, X, a = F.world(1)
  F.wanted(a)
  local b = time()
  F.forge(a, "Nie Zahler", "B", { KEY, 500, b }, 60); W.run(5)
  F.forge(a, "Wegwerf Eins", "R", { "Nie Zahler", KEY, b + 60, b, 500, "m" }, 60); W.run(5)
  local m, n = a.ns.RealmBounty.Morale("Nie Zahler")
  print(("  the poster's paying habit after one R of his second character: %s (%d)"):format(m, n))
  eq(m ~= "paid", true)
end)

M.done("fehler_09_neider_drei_chars")
