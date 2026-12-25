-- Most Wanted, core: the saved table. Repair at the start; 1.10.0 leaves it alone (the real code of v1.10.0 from git).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

local GitBase = dofile((arg[0]:match("^(.*)/") or ".") .. "/git_base.lua")
local ROOT = (arg[0]:match("^(.*)/tests/") or ".")

local function copy(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do o[k] = copy(x) end
  return o
end
local function same(a, b, path)
  path = path or "realm"
  if type(a) ~= "table" or type(b) ~= "table" then eq(a, b, path); return end
  for k, v in pairs(a) do same(v, b[k], path .. "." .. tostring(k)) end
  for k in pairs(b) do ok(a[k] ~= nil, path .. "." .. tostring(k)) end
end
local function filled()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2); K.gank("Rabe Schwarz", 2, 2, 2, 50); K.die({ name = "Tod", guid = "Player-93-0000EEEE" })
  R.Hide("Rabe-Schwarz", true); R.Serve(G, time() - 60)
  return _G.DeathNoteDB, R
end

test("a sound table comes through the start unchanged", function()
  local d, R = filled()
  local before = copy(d.realm)
  for _, k in pairs(before.killers) do k.p = nil end
  R.Init(d, true); same(before, d.realm); eq(R.Tier(G), 1); ok(R.Hidden("Rabe-Schwarz")); eq(#R.OwnDeeds(), 1)
end)

test("broken data: every node replaced by rubbish, one after the other; never an error, the rest works", function()
  local d0 = filled()
  local clean = copy(d0.realm)
  local rubbish = { 5, "x", false, {}, -1, 0 / 0, 1e300, { 1, 2 } }
  local paths = {}
  local function walk(t, p) for k, v in pairs(t) do local q = copy(p); q[#q + 1] = k; paths[#paths + 1] = q; if type(v) == "table" then walk(v, q) end end end
  walk(clean, {})
  local db = d0
  for i, p in ipairs(paths) do
    for _, x in ipairs(rubbish) do
      db.realm = copy(clean)
      local t = db.realm
      for j = 1, #p - 1 do t = t[p[j]] end
      t[p[#p]] = copy(x)
      local good, err = pcall(function() K.R.Init(db, true); K.R.List(); K.R.Tier(G); K.R.OwnDeeds(); K.R.Stats(); K.hear("Neu Hier", { name = "Tod Zorn" }) end)
      ok(good, table.concat({ tostring(p[1]), tostring(p[2]), tostring(p[3]), tostring(p[4]) }, ".") .. " = " .. tostring(x) .. ": " .. tostring(err))
    end
  end
  ok(#paths > 60)
  db.realm = 5; ok(pcall(K.R.Init, db, true)); no(K.R.Available())
end)

test("the start goes in pieces: nothing known until the last one, an own death waits, then all is there", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2)
  for i = 1, 200 do K.hear(K.victim(100 + i), { name = "K" .. K.word(i) .. " Zorn" }) end
  R.Init(_G.DeathNoteDB)
  ok(R.Stats().starting); eq(R.Tier(G), 0); eq(#R.List(), 0)
  local h, why = K.hear("Aa Bb"); no(h); eq(why, "off")
  K.ns:Fire("DEATH_RECORDED", { t = 1 }, "X")     -- waits, then falls through its own checks
  eq(R.Counters()["own-killer"], nil)
  M.ClearFired(); M.Advance(1)
  no(R.Stats().starting); eq(R.Tier(G), 1); eq(#R.List(), 1); eq(R.Counters()["own-killer"], 1)
  eq(K.size(_G.DeathNoteDB.realm.killers), 201); eq(#M.Fired("REALM_TIER"), 0); eq(#M.Fired("REALM_LIST_CHANGED"), 1)
  -- switched off in the middle: the rest of the start does nothing
  R.Init(_G.DeathNoteDB); R.SetJoin(false); M.Advance(1); no(R.Stats().starting); eq(#R.List(), 0)
  R.SetJoin(true); M.Advance(1); eq(#R.List(), 1)
end)

local FILES = K.M.FILES
local old, why = GitBase.Archive(ROOT, "v1.10.0")
if old then
  test("1.10.0 loads the data of the new version, leaves the table alone, and back", function()
    local d = filled()
    local before = copy(d.realm)
    local ns = K.load({ db = copy(d), dir = old, files = FILES })
    eq(ns.Realm, nil); K.die({ name = "Neuer", guid = "Player-93-0000FFFF" }); M.FireEvent("PLAYER_LOGOUT")
    eq(#M.errors, 0); ok(ns.Store.Get("Neuer-Zorn"))
    same(before, _G.DeathNoteDB.realm)
    local _, R = K.load({ db = copy(_G.DeathNoteDB), off = true, before = function() end })
    ok(R.Enabled(), "still joined"); eq(#M.errors, 0)
  end)
  test("a book of 1.10.0 in the new version: no table appears", function()
    K.load({ dir = old, files = FILES }); K.die()
    local ns = K.load({ db = copy(_G.DeathNoteDB), off = true })
    eq(_G.DeathNoteDB.realm, nil); ok(ns.Store.Get(G)); eq(ns.Realm.Joined(), nil)
  end)
else
  GitBase.Skip("test_kern200_daten", why)
end
GitBase.Clean()

M.done("test_kern200_daten")
