-- 1.9.0 overview (U1): notches above the top tier. Every further Ranks.NOTCH points above 1250 cut a notch, counted
-- from the sum; REPUTE_NOTCH fires once per notch, also across a reload; a book from before 1.9.0 (or a player with
-- 5000 points updating) reports none of the notches reached so far. All names are invented.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local M = require("mock_wow")
local test, eq, ok, no = M.test, M.eq, M.ok, M.no

local ME = "Player-93-0000AAAA"
local plate = 0
local function seen(name, surname, level)
  plate = plate + 1
  local o = { name = name, surname = surname, level = level or 40, guid = "Player-93-" .. name .. surname }
  M.AddEnemy("nameplate" .. plate, o)
  M.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate)
  return o.guid
end
local function kill(guid) M.FireEvent("PARTY_KILL", ME, guid) end

-- a stored book with a rap sheet of `sum` honour points (as 1.8.0 writes it: no field notch)
local function book(sum, notch)
  return { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 0, e = sum, j = 0, s = 0 }, mood = { r = 0, e = sum, j = 0, s = 0 },
      n = 400, counted = 400, tier = 10, path = "e", notch = notch } }
end

local notches
local function load(db)
  local ns = M.Load({ db = db })
  M.units.player.level = 40
  notches = {}
  ns:On("REPUTE_NOTCH", function(...) notches[#notches + 1] = { ... } end)
  return ns
end

local names = { "Feinda", "Feindb", "Feindc", "Feindd", "Feinde" }
local k = 0
-- one yellow kill (3 honour points) on a new victim each time
local function yellow()
  k = k + 1
  kill(seen(names[(k - 1) % #names + 1], "Ast" .. k, 40))
end

test("Ranks.Notch: 1249, 1250, 1499, 1500, 1750, 5000 and broken input", function()
  local ns = load(book(0))
  local N = ns.Ranks.Notch
  eq(ns.Ranks.NOTCH, 250)
  local n, f, nx = N(1249); eq(n, 0); eq(f, nil); eq(nx, nil)
  n, f, nx = N(1250); eq(n, 0); eq(f, 1250); eq(nx, 250)
  n, f, nx = N(1399); eq(n, 0); eq(f, 1250); eq(nx, 101)
  n, f, nx = N(1499); eq(n, 0); eq(nx, 1)
  n, f, nx = N(1500); eq(n, 1); eq(f, 1500); eq(nx, 250)
  n, f, nx = N(1750); eq(n, 2); eq(f, 1750)
  n, f, nx = N(5000); eq(n, 15); eq(f, 5000); eq(nx, 250)
  for _, bad in ipairs({ 0 / 0, math.huge, -5, "x" }) do eq((N(bad)), 0, "broken " .. tostring(bad)) end
end)

test("1497 -> 1500: REPUTE_NOTCH(1, 0) once; the next kill and a reload bring none", function()
  local db = book(1497)
  local ns = load(db)
  eq(db.ledger.notch, 0, "a book of 1.8.0 at 1497: no notch yet")
  yellow()
  eq(ns.Ledger.Repute().total, 1500)
  eq(#notches, 1, "one notch event"); eq(notches[1][1], 1); eq(notches[1][2], 0); eq(notches[1][3], "e")
  eq(db.ledger.notch, 1)
  yellow()
  eq(#notches, 1, "no second event for the same notch")
  ns = load(db)
  eq(#notches, 0, "nothing at the start")
  eq(db.ledger.notch, 1)
  local r = ns.Ledger.Repute()
  eq(r.notch, 1); eq(r.notchFloor, 1500); eq(r.notchNext, 247); eq(r.next, nil, "next stays nil at the top")
end)

test("1247 -> 1250 is a new rank, not a notch; 1499 -> 1502 the first notch", function()
  local db = book(1247)
  db.ledger.tier = 9
  local ns = load(db)
  local ranks = 0
  ns:On("REPUTE_RANK", function() ranks = ranks + 1 end)
  yellow()
  eq(ranks, 1); eq(#notches, 0)
  eq(ns.Ledger.Repute().notch, 0)
  db = book(1499)
  ns = load(db)
  yellow()
  eq(#notches, 1); eq(notches[1][1], 1)
end)

test("Update with 5000 points: no flood of notices, the 16th notch comes at 5250", function()
  local db = book(4998)
  local ns = load(db)
  eq(#notches, 0, "no notice for the 15 notches reached before the update")
  eq(db.ledger.notch, 14)
  yellow()   -- 5001: the 15th notch is new since the update
  eq(#notches, 1); eq(notches[1][1], 15)
  db = book(5000)
  ns = load(db)
  eq(db.ledger.notch, 15, "5000 without the field: 15 count as reported")
  for _ = 1, 10 do yellow() end
  eq(#notches, 0, "5000 .. 5030: none")
  db.ledger.acc.e = 5248
  ns = load(db)
  yellow()
  eq(#notches, 1); eq(notches[1][1], 16); eq(notches[1][2], 15)
end)

test("A broken or too high stored notch is taken back to what the sum gives", function()
  for _, bad in ipairs({ 999, -3, "x", 0 / 0 }) do
    local db = book(1600, bad)
    load(db)
    ok(db.ledger.notch == 1 or db.ledger.notch == 0, "notch " .. tostring(bad) .. " -> " .. tostring(db.ledger.notch))
    no(db.ledger.notch > 1, "never above the sum")
  end
  local db = book(1600, 999)
  load(db)
  eq(db.ledger.notch, 1, "999 at 1600 -> 1")
end)

test("Ledger.RankCard (prepared for U16): tier, path, sum, notch only; nil while the rap sheet is off", function()
  local ns = load(book(2010))
  local c = ns.Ledger.RankCard()
  eq(c.tier, 10); eq(c.path, "e"); eq(c.total, 2010); eq(c.notch, 3)
  local n = 0
  for _ in pairs(c) do n = n + 1 end
  eq(n, 4, "four fields")
  ns.Store.Setting("ledger.enabled", false)
  eq(ns.Ledger.RankCard(), nil)
end)

M.done("ue190_kerben")
