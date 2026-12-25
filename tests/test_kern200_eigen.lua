-- Most Wanted, core: the own deaths. Only the sure killing blow from the recap goes out; everything else never.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local function sent() return M.Fired("REALM_OWN_DEED") end

test("a sure death: the statement, the own list, my own voice counts", function()
  local _, R = K.load({ before = function() M.units.player.guild = "Meine Gilde" end })
  K.die()
  eq(#sent(), 1)
  local d = sent()[1][2]
  eq(d.key, "Grimm-Zorn"); eq(d.name, "Grimm Zorn"); eq(d.guid, "Player-93-0000BBBB"); eq(d.class, "ROGUE"); eq(d.level, 60)
  eq(d.guild, "Nacht"); eq(d.vl, 40); eq(d.vg, "Meine Gilde"); eq(d.map, 1434); eq(d.vk, 0); eq(d.fe, 0); eq(d.cr, 0); eq(d.rp, 0)
  for k in pairs(d) do ok(("key name guid class level guild t map vl vg vk fe cr rp"):find(k, 1, true), "extra field " .. k) end
  eq(#R.OwnDeeds(), 1); eq(R.OwnDeeds()[1].rp, 1)
  ok(_G.DeathNoteDB.realm.killers["Grimm-Zorn"].victims["Varorak-Narenmar"])
  R.MarkSent(d.key, d.t); eq(R.OwnDeeds()[1].sent, time())
  -- what I send, another client takes
  M.units.player.name = "Anderer"; R.Init({ realm = { beta = true, join = true } }, true)
  ok((R.Hear("Varorak Narenmar-Forever", d, { level = 40 })))
end)

test("a second death by him on the same day stays here", function()
  K.load(); K.toNoon(); K.die(); K.die(); eq(#sent(), 1)
  M.Advance(86400); K.die(); eq(#sent(), 2); eq(#K.R.OwnDeeds(), 2)
end)

local function never(what, fn)
  test("never sent: " .. what, function()
    local ns, R = K.load()
    fn(ns, R)
    eq(#sent(), 0); eq(#R.OwnDeeds(), 0); eq(next(_G.DeathNoteDB.realm.killers), nil)
  end)
end
never("entered by hand", function(ns)
  ns.Store.AddManual("Grimm Zorn")
  K.die({ events = { { sourceName = "Wolf", sourceGUID = "Creature-0-1-2-3-4-5", amount = 5, overkill = 1, timestamp = time() } } })
end)
never("a suspicion (had me targeted), also confirmed by hand", function(ns)
  K.die({ norecap = true, target = "player" })
  local e = ns.Store.Get("Grimm-Zorn"); ok(e and e.suspected == 1)
  ok(ns.Store.ConfirmSuspect("Grimm-Zorn")); ns:Fire("DEATH_RECORDED", ns.Store.Deaths()[1], "Grimm-Zorn")
end)
never("a death given to somebody by hand", function(ns)
  K.die({ events = { { sourceName = "Niemand", amount = 5, overkill = 1, timestamp = time() } } })
  ns.Store.AddManual("Grimm Zorn"); ok(ns.Store.AssignDeath(1, "Grimm-Zorn"))
  ns:Fire("DEATH_RECORDED", ns.Store.Deaths()[1], "Grimm-Zorn")
end)
never("an attack without a death", function(ns)
  ok(ns.Store.AddAttack({ name = "Grimm", surname = "Zorn", guid = "Player-93-0000BBBB" }, { t = time() }))
  ns:Fire("DEATH_RECORDED", { t = time(), kind = "pvp", killerKey = "Grimm-Zorn", sure = true, source = "recap", counted = true,
    me = "Varorak Narenmar", myLevel = 40 }, "Grimm-Zorn")
end)
never("a battleground", function() M.instance = { true, "pvp" }; K.die() end)
never("a dungeon", function() M.instance = { true, "party" }; K.die() end)
never("a duel", function() M.FireEvent("DUEL_REQUESTED", "Grimm"); M.FireEvent("DUEL_INBOUNDS"); K.die() end)
never("my own side", function() K.die({ faction = "Horde" }) end)
never("an unknown side", function() K.die({ faction = M.Secret("f"), race = "Unbekannt" }) end)
never("only a first name", function() K.die({ surname = "none" }) end)
never("the damage meter names him", function()
  M.meter = { combatSpells = { { totalAmount = 50, isDeadly = true, combatSpellDetails = { { unitName = "Grimm Zorn",
    unitClassFilename = "ROGUE", isMob = false, isPet = false } } } } }
  K.die({ norecap = true })
end)

test("each condition alone keeps the statement back, with its reason", function()
  local ns, R = K.load(); K.die()
  local base = ns.Store.Deaths()[1]
  ok(R.OwnDeed(base, "Grimm-Zorn"))
  local function why(over, key)
    local j = {}
    for k, v in pairs(base) do j[k] = v end
    for k, v in pairs(over) do j[k] = v end
    local d, w = R.OwnDeed(j, key or "Grimm-Zorn"); eq(d, nil); return w
  end
  eq(why({ sure = false }), "unsure"); eq(why({ kind = "unknown" }), "unsure"); eq(why({ counted = false }), "place")
  for _, s in ipairs({ "meter", "combatlog", "suspect", "manual" }) do eq(why({ source = s }), "unsure") end
  eq(why({ killerKey = "Ein-Anderer" }), "killer"); eq(why({ me = "Zweit Char" }), "me"); eq(why({ me = "Varorak" }), "me")
  eq(why({ t = base.t + 1 }), "unsure", "no deed in the book for it"); eq(why({ myLevel = 0 }), "level"); eq(why({ myLevel = 9 }), "young")
  local e = ns.Store.Get("Grimm-Zorn")
  for _, role in ipairs({ "assist", "suspect", "attack" }) do e.deaths[1].role = role; eq(why({}), "unsure") end
  e.deaths[1].role, e.deaths[1].source = "kill", "manual"; eq(why({}), "unsure"); e.deaths[1].source = "recap"
  e.guid = nil; eq(why({}), "guid")
end)

test("an assist never goes out, only the killing blow does", function()
  local ns = K.load()
  M.AddEnemy("nameplate1", { name = "Helfer", surname = "Tal", guid = "Player-93-0000DDDD" })
  M.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
  K.die({ events = { { sourceGUID = "Player-93-0000BBBB", sourceName = "Grimm Zorn", amount = 50, overkill = 5, timestamp = time() },
    { sourceGUID = "Player-93-0000DDDD", sourceName = "Helfer Tal", amount = 90, timestamp = time() - 1 } } })
  ok(ns.Store.Get("Helfer-Tal").assists == 1)
  eq(#sent(), 1); eq(sent()[1][2].key, "Grimm-Zorn"); eq(sent()[1][2].cr, 1, "two hit me")
end)

test("a feud, my own kills, a battle", function()
  local ns, R = K.load(); K.toNoon()
  M.AddEnemy("target", { name = "Grimm", surname = "Zorn", guid = "Player-93-0000BBBB", level = 60 }); M.FireEvent("PLAYER_TARGET_CHANGED")
  M.FireEvent("PARTY_KILL", "Player-93-0000AAAA", "Player-93-0000BBBB"); M.Advance(60)
  eq(ns.Ledger.DB().n, 1)
  K.die(); eq(sent()[1][2].fe, 1); eq(sent()[1][2].vk, 1)
  M.Advance(2 * 86400)
  for i = 1, 10 do M.AddEnemy("nameplate" .. i, { name = "M" .. K.word(i), surname = "Tal" }); M.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
  K.die(); eq(sent()[2][2].fe, 0); eq(sent()[2][2].cr, 2)
  ns.Store.Setting("ledger.enabled", false); M.Advance(86400); K.die()
  eq(sent()[3][2].vk, R.C.FEW_KILLS + 1, "without a rap sheet a figure that changes nothing")
end)

test("another character of mine sends only his own deaths", function()
  local _, R = K.load(); K.die(); eq(#R.OwnDeeds(), 1)
  M.units.player.name = "Zweitchar"; eq(#R.OwnDeeds(), 0)
end)

test("secrets in the journal: no error, nothing goes out", function()
  local ns, R = K.load(); K.die()
  local base = ns.Store.Deaths()[1]
  for f, v in pairs(base) do
    local j = {}
    for k, x in pairs(base) do j[k] = x end
    j[f] = M.Secret(f, type(v))
    local good, d = pcall(R.OwnDeed, j, "Grimm-Zorn")
    ok(good, f .. ": " .. tostring(d)); no(M.ContainsSecret(d or {}), f)
  end
  eq((R.OwnDeed(M.SecretTable(), "Grimm-Zorn")), nil); eq((R.OwnDeed(base, M.Secret("k"))), nil)
  -- the order of the guards, read in the source (as test_secrets does): a field of the journal is only read through a guard
  local h = assert(io.open(M.ADDON_DIR .. "Realm.lua")); local src = h:read("*a"); h:close()
  for line in src:gmatch("[^\n]+") do
    local code = line:gsub("%-%-.*$", "")
    for pos in code:gmatch("()journal%.%w+") do
      local before = code:sub(1, pos - 1)
      ok(before:find("Str%($") or before:find("True%($") or before:find("Num%($") or before:find("int%($") or before:find("cand = $"), line)
    end
  end
end)

M.done("test_kern200_eigen")
