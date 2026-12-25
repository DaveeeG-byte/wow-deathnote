-- Most Wanted, core: attacks on the heads (plan 4.6). Every test says what holds and what stays open.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

test("one player with 5 characters, true guild: warded off, whatever he sends", function()
  local _, R = K.load(); K.toNoon()
  for d = 0, 13 do for i = 1, 5 do K.hear(K.victim(i), { vg = i % 2 == 0 and "Eigene" or "", t = time() - 60 - d * 86400, vk = 0 }) end end
  eq(R.Tier(G), 0); eq(#R.List(), 0)
end)

test("OPEN (kept as it is): 5 characters that lie about their guild reach wanted, never most wanted", function()
  local _, R = K.load(); K.toNoon()
  for d = 0, 13 do for i = 1, 5 do K.hear(K.victim(i), { vg = "Gilde " .. K.word(i), t = time() - 60 - d * 86400 }) end end
  eq(R.Tier(G), 1)
end)

test("one guild against an innocent: 40 members, 14 days, no entry", function()
  local _, R = K.load(); K.toNoon()
  for d = 0, 13 do for i = 1, 40 do K.hear(K.victim(i), { vg = "Meute", t = time() - 60 - d * 86400, vk = 0 }) end end
  eq(R.Tier(G), 0); eq(#R.List(), 0)
end)

test("my own guild is checked: a stranger who claims it has none, a guildmate is one whatever he claims", function()
  local ns, R = K.load({ before = function() M.units.player.guild = "Meine Gilde" end }); K.toNoon()
  ns.Guild.IsGuildmate = function(full) return full:find("^Mate") ~= nil end
  ns.Guild.SurelyNoMate = function(full) return full:find("^Mate") == nil end
  for i = 1, 5 do K.hear("Mate" .. K.word(i) .. " Bb", { vg = "Gilde " .. K.word(i), t = time() - 60 - (i % 2) * 86400 }) end
  eq(R.Tier(G), 0)
  local vs = _G.DeathNoteDB.realm.killers[G].victims
  eq(vs["Mate" .. K.word(1) .. "-Bb"].g, "meine gilde")
  K.hear("Fremd Bb", { vg = "Meine Gilde" }); eq(vs["Fremd-Bb"].g, "")
end)

test("OPEN (kept as it is): three guilds in league put an innocent on the list", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 1)
  K.gank("Grimm Zorn", 30, 3, 3, 100); eq(R.Tier(G), 1, "most wanted needs five guilds")
end)

test("forged weights lift nobody in: the heaviest deeds of 4 victims, and a weight in the message", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 4, 4, 4, 0, { vk = 0, vl = 10, level = 100, w = 1e9, score = 1e9, tier = 2 })
  eq(R.Tier(G), 0)
  -- in the list a forged weight moves a place, at most twice the normal weight per head
  K.gank("Grimm Zorn", 1, 1, 1, 50, { vk = 0, vl = 10, level = 100 })
  ok(R.Get(G).score <= 5 * R.C.W_MAX)
end)

test("the victim is the sender: a victim named in the text is not read", function()
  local _, R = K.load(); K.toNoon()
  for i = 1, 20 do K.hear("Aa Bb", { victim = K.victim(i), vk2 = "x", me = K.victim(i), t = time() - i }) end
  local vs = _G.DeathNoteDB.realm.killers[G].victims
  eq(K.size(vs), 1); ok(vs["Aa-Bb"])
end)

M.done("test_kern200_angriff_koepfe")
