-- Hunt 200 "fehler" 2: two characters of one account on the two sides share one list.
-- DeathNoteDB.realm is account-wide and keeps no side (and no realm). What the Horde character heard about Alliance
-- killers is the list of the Alliance character too: he sees players of his OWN side as "most wanted in his reach",
-- with the bounties and the avengers of the other side. The channel keeps the sides apart (head H/A), the store does not.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok

test("the Alliance character of the account does not see the Alliance players his Horde character heard about", function()
  math.randomseed(200); M.Reset(); M.epoch = 1700000000
  local W = M.NewWorld(); local X = M.NewChannels(W)
  local db = {}
  local h = W.client("Anton", "Wurst", nil, { fullSender = true, files = N.FILES, db = db })
  X.attach(h, { faction = "Horde" })
  h.login(); N.on(h); W.run(20)
  F.wanted(h, "Taeter Lamm")                         -- an Alliance player kills ten of the Horde
  eq(#h.ns.Realm.List(), 1); eq(h.ns.Realm.Tier("Taeter-Lamm"), 2)
  -- the same account, the Alliance character (same saved table)
  local saved = h.env.DeathNoteDB
  local al = W.client("Berta", "Senf", nil, { fullSender = true, files = N.FILES, db = saved })
  X.attach(al, { faction = "Alliance" })
  al.login(); W.run(20)
  ok(al.ns.Realm.Enabled(), "the answer 'I take part' is account-wide")
  local list = al.ns.Realm.List()
  print(("  rows on the Alliance character: %d%s"):format(#list, list[1] and (" (" .. list[1].name .. ", tier " .. list[1].tier .. ")") or ""))
  eq(#list, 0, "nobody of the own side is wanted")
  eq(al.ns.Realm.Tier("Taeter-Lamm"), 0)
  eq((al.ns.RealmBounty.CanPost("Taeter-Lamm", 10)), false, "no bounty on a player of the own side")
end)

M.done("fehler_02_zwei_seiten")
