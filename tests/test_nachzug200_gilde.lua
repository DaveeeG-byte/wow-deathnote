-- Most Wanted: the guild a victim claims, against the real roster of my guild (Sync.lua): full names, first names only,
-- gaps, no roster at all. In doubt never against an honest guildmate.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

-- names = the roster ({} = none loaded, nil = a client without it); false in it = a row without a name yet
local function guild(names)
  M.units.player.guild = "Meine Gilde"
  rawset(_G, "GetNumGuildMembers", names and function() return names.n or #names end or nil)
  rawset(_G, "GetGuildRosterInfo", names and function(i) return names[i] or nil end or nil)
end
local function client(names)
  local ns = K.load({ before = function() guild(names) end })
  K.toNoon()
  ns.Guild.ReadRoster()
  return ns
end
local function heard(who, vg) assert(K.hear(who, { vg = vg })); return _G.DeathNoteDB.realm.killers[G].victims[K.key(who)].g end
local MINE = "meine gilde"

test("a roster with full names: mate and stranger are told apart, whatever they claim", function()
  local ns = client({ "Varorak Narenmar-Forever", "Anna Apfel-Forever", "Berta Senf-Forever" })
  eq(heard("Anna Apfel", "Meine Gilde"), MINE); eq(heard("Berta Senf", "Andere"), MINE)
  eq(heard("Fremd Hier", "Meine Gilde"), ""); eq(heard("Anna Birne", "Meine Gilde"), "", "only the first name fits")
  eq(heard("Fremd Dort", "Andere"), "andere")
  ok(ns.Guild.SurelyNoMate("Fremd Hier")); no(ns.Guild.SurelyNoMate("Anna Apfel"))
end)

test("a roster with first names only: a mate never heard on GUILD keeps his guild", function()
  local ns = client({ "Varorak-Forever", "Anna-Forever", "Berta-Forever" })
  no(ns.Guild.IsGuildmate("Anna Apfel")); no(ns.Guild.SurelyNoMate("Anna Apfel"))
  eq(heard("Anna Apfel", "Meine Gilde"), MINE); eq(heard("Fremd Hier", "Meine Gilde"), "", "nobody of this first name")
end)

test("no roster, an empty one, one with gaps: not known, his word stands", function()
  for i, names in ipairs({ false, {}, { "Varorak-Forever", false, "Berta-Forever", n = 3 } }) do
    client(names or nil)
    eq(heard("Anna Apfel", "Meine Gilde"), MINE, "roster " .. i); eq(heard("Fremd Hier", "Andere"), "andere")
  end
end)

test("five guildmates stay one guild in every case: nobody gets on the list by them", function()
  for _, names in ipairs({ { "Varorak-Forever", "Anna-Forever", "Berta-Forever", "Cora-Forever", "Dora-Forever", "Emma-Forever" }, {} }) do
    client(names)
    for i, n in ipairs({ "Anna", "Berta", "Cora", "Dora", "Emma" }) do K.hear(n .. " Senf", { vg = "Meine Gilde", t = time() - 60 - (i % 2) * 86400 }) end
    eq(K.R.Tier(G), 0)
    local n = 0
    for _, v in pairs(_G.DeathNoteDB.realm.killers[G].victims) do eq(v.g, MINE); n = n + 1 end
    eq(n, 5)
  end
end)

test("secrets and half names: not known", function()
  local ns = client({ "Varorak-Forever", "Anna-Forever" })
  no(ns.Guild.SurelyNoMate(M.Secret("n"))); no(ns.Guild.SurelyNoMate("Fremd")); no(ns.Guild.SurelyNoMate(nil))
end)

guild(nil)
M.done("test_nachzug200_gilde")
