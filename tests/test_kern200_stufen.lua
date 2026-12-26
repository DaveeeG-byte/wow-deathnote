-- Most Wanted, core: tiers at their bounds, heads before weight, expiry, the history, caps, the list and its order.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

test("wanted: 5 victims, 3 guilds, 2 days; one less of each is not enough", function()
  for _, x in ipairs({ { 5, 3, 2, 1 }, { 4, 3, 2, 0 }, { 5, 2, 2, 0 }, { 5, 3, 1, 0 }, { 10, 5, 3, 2 }, { 9, 5, 3, 1 },
    { 10, 4, 3, 1 }, { 10, 5, 2, 1 } }) do
    local _, R = K.load(); K.toNoon()
    K.gank("Grimm Zorn", x[1], x[2], x[3])
    eq(R.Tier(G), x[4], table.concat(x, "/"))
  end
end)

test("all victims without a guild are one guild; the case of a name makes no second one", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 8, 1, 2, 0, { vg = "" }); eq(R.Tier(G), 0)
  K.hear("Aa Bb", { vg = "Morgen" }); K.hear("Ab Bb", { vg = "MORGEN" }); eq(R.Tier(G), 0)
  K.hear("Ac Bb", { vg = "Abend" }); eq(R.Tier(G), 1)
end)

test("events: REALM_TIER once per change, REALM_LIST_CHANGED bundled and never in combat", function()
  local _, R = K.load(); K.toNoon(); M.ClearFired()
  K.gank("Grimm Zorn", 10, 5, 3); M.Advance(1)
  local t = M.Fired("REALM_TIER")
  eq(#t, 2); eq(t[1][3] .. ">" .. t[1][4], "0>1"); eq(t[2][3] .. ">" .. t[2][4], "1>2")
  eq(#M.Fired("REALM_LIST_CHANGED"), 1)
  M.inCombat = true
  K.gank("Rabe Schwarz", 5, 3, 2, 100); M.Advance(60)
  eq(#M.Fired("REALM_LIST_CHANGED"), 1, "waits"); eq(#R.List(), 0, "nothing is built in a fight")
  M.inCombat = false; M.FireEvent("PLAYER_REGEN_ENABLED"); M.Advance(6)
  eq(#M.Fired("REALM_LIST_CHANGED"), 2); eq(#R.List(), 2)
end)

test("the list: tier, then score; a copy; Why; Stats; Count", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Leicht Zorn", 6, 3, 2, 0, { vl = 60 }); K.gank("Schwer Zorn", 5, 3, 2, 50, { vl = 10, vk = 0 })
  K.gank("Viele Zorn", 10, 5, 3, 100, { vl = 60, cr = 2 })
  local l = R.List()
  eq(l[1].name, "Viele Zorn", "tier before weight"); eq(l[2].name, "Schwer Zorn"); eq(l[3].name, "Leicht Zorn")
  eq(l[2].place, 2); eq(l[2].victims, 5); eq(l[2].guilds, 3); eq(l[2].days, 2); eq(l[2].class, "ROGUE"); eq(l[2].maps[1], 1434)
  l[1].name = "x"; l[1].maps[1] = 0; eq(R.List()[1].name, "Viele Zorn"); eq(R.Get("Viele-Zorn").maps[1], 1434)
  local key, a, b, c = R.Why(l[2]); eq(key, "REALM_WHY_LOW"); eq(a + b + c, 10); eq((R.Why(l[3])), "REALM_WHY")
  local one, two = R.Count(); eq(one, 2); eq(two, 1)
end)

test("filters and hiding", function()
  local ns, R = K.load(); K.toNoon()
  K.gank("Aas Zorn", 5, 3, 2, 0, { level = 30, vl = 20 }); K.gank("Bbs Zorn", 5, 3, 2, 50, { map = 7 })
  eq(#R.List({ zone = 7 }), 1); eq(#R.List({ minLevel = 40 }), 1); eq(R.List({ maxLevel = 40 })[1].name, "Aas Zorn")
  eq(#R.List({ killedMe = true }), 0); eq(#R.List({ bounty = true }), 0)
  ns.RealmBounty = { Has = function(key) return key == "Aas-Zorn" end }; eq(#R.List({ bounty = true }), 1)
  K.die({ name = "Bbs", guid = "Player-93-0000CCCC" }); eq(#R.List({ killedMe = true }), 1); ok(R.Get("Bbs-Zorn").killedMe)
  ok(R.Hide("Aas-Zorn", true)); eq(#R.List(), 1); eq(#R.List({ hidden = true }), 1); ok(R.Hidden("Aas-Zorn"))
  eq(R.Tier("Aas-Zorn"), 1, "only the view"); R.Hide("Aas-Zorn", false); eq(#R.List(), 2)
end)

test("expiry: gone after 14 days, the history keeps the day; also when nobody looked", function()
  local _, R = K.load(); K.toNoon()
  local t0 = time()
  K.gank("Grimm Zorn", 5, 3, 2, 0); eq(R.Tier(G), 1)
  M.Advance(12.9 * 86400); eq(R.Tier(G), 1); eq(#R.List(), 1)
  M.Advance(6 * 86400)
  eq(R.Tier(G), 0); eq(#R.List(), 0); eq(R.Get(G), nil); eq(_G.DeathNoteDB.realm.killers[G], nil)
  eq(R.Tier(G, t0 - 1), 0, "before"); eq(R.Tier(G, t0 + 5), 1); eq(R.Tier(G, t0 + 12.5 * 86400), 1)
  eq(R.Tier(G, t0 + 14 * 86400), 0, "sank when the deeds ran out")
end)

test("the same over a logout of days", function()
  local _, R = K.load(); K.toNoon()
  local t0 = time()
  K.gank("Grimm Zorn", 5, 3, 2, 0)
  M.Advance(15 * 86400); R.Init(_G.DeathNoteDB, true)
  eq(R.Tier(G), 0); eq(R.Tier(G, t0 + 86400), 1); eq(R.Tier(G, t0 + 13.5 * 86400), 0)
end)

test("a deed heard later changes nothing about the tier of the past", function()
  local _, R = K.load(); K.toNoon()
  local t = time() - 3600
  K.gank("Grimm Zorn", 5, 3, 2)
  eq(R.Tier(G), 1); eq(R.Tier(G, t), 0)
end)

test("twenty victims: one guild cannot push the others out, a day of the dropped ones stays", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 10, 5, 3, 0); eq(R.Tier(G), 2)
  for i = 1, 60 do K.hear(K.victim(500 + i), { vg = "Meute", t = time() - 30 }) end
  local k = _G.DeathNoteDB.realm.killers[G]
  eq(K.size(k.victims), 20); eq(R.Tier(G), 2); eq(R.Get(G).guilds, 6); eq(R.Get(G).days, 3)
end)

test("repeated deaths: five per victim are kept, each weighs half, the order of arrival does not matter", function()
  local sums = {}
  for _, order in ipairs({ { 1, 2, 3, 4, 5, 6, 7 }, { 7, 3, 5, 1, 6, 4, 2 } }) do
    local _, R = K.load(); K.toNoon()
    K.gank("Grimm Zorn", 5, 3, 2, 0, { vl = 60 })
    for _, d in ipairs(order) do K.hear("Aa Bb", { t = time() - d * 86400, vl = 60 }) end
    eq(#_G.DeathNoteDB.realm.killers[G].victims["Aa-Bb"], 15)
    sums[#sums + 1] = R.Get(G).score
    local h, why = K.hear("Aa Bb", { t = time() - 9 * 86400 }); no(h); eq(why, "full")
  end
  eq(sums[1], sums[2]); eq(sums[1], 5 + 1 + 0.5 + 0.25 + 0.25 + 0.25)
end)

test("full store: 500 killers, those with the fewest independent victims go first", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2, 0)
  M.Advance(10000)   -- every one of the 700 is newer than his deeds
  for i = 1, 700 do ok((K.hear(K.victim(1000 + i), { name = "K" .. K.word(i) .. " Zorn", t = time() - 7000 + i }))) end
  local ks = _G.DeathNoteDB.realm.killers
  ok(K.size(ks) <= 500 and K.size(ks) >= 480, K.size(ks)); eq(R.Tier(G), 1)
  no(ks["K" .. K.word(1) .. "-Zorn"], "the oldest is gone"); ok(ks["K" .. K.word(700) .. "-Zorn"])
end)

test("served: the place sinks, never the tier", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Aas Zorn", 6, 3, 2, 0, { vl = 60 }); K.gank("Bbs Zorn", 5, 3, 2, 50, { vl = 60 })
  eq(R.List()[1].name, "Aas Zorn")
  ok(R.Serve("Aas-Zorn", time() - 600)); no(R.Serve("Aas-Zorn", time() - 610), "the same revenge")
  eq(R.List()[1].name, "Bbs Zorn"); eq(R.Get("Aas-Zorn").served, 1)
  for i = 1, 30 do R.Serve("Aas-Zorn", time() - 3600 * i) end
  eq(R.Tier("Aas-Zorn"), 1); eq(#R.List(), 2); no(R.Serve("Niemand-Hier"))
end)

test("class and guild: what most victims name; two alone write no text under a name", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Get(G).guild, "Nacht")
  K.hear("Aa Bb", { guild = "Trottel", class = "MAGE" }); K.hear("Aa Bb", { guild = "Trottel", class = "MAGE", t = time() - 86400 })
  eq(R.Get(G).guild, "Nacht"); eq(R.Get(G).class, "ROGUE")
  K.hear("Ab Bb", { guild = "Neue Gilde" }); K.hear("Ac Bb", { guild = "Neue Gilde" }); eq(R.Get(G).guild, "Nacht")
end)

M.done("test_kern200_stufen")
