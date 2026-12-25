-- Most Wanted, board of the avengers: the attacks. What is written "open" here is open on purpose and stands in the report.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_net200_ehre")
local M, test, eq, ok, no, G = N.M, N.test, N.eq, N.ok, N.no, N.G

local W, c
local function wanted(...) W.wanted(...); M.Advance(7200) end   -- a kill counts from then on
local A, B = "Anton Wurst", "Berta Senf"
local function one() W = N.world(); c = W.join("Cora", "Klee"); N.toNoon(c); wanted("Grimm Zorn") return c end
-- the target stays wanted: new victims every day
local serial = 100
local function keepWanted(name)
  serial = serial + 5
  for i = 1, 5 do
    c.R.Hear("V" .. N.word(serial + i) .. " Opfer", { name = name, class = "ROGUE", level = 60, guild = "", t = time() - 30, map = 1, vl = 40,
      vg = "Gilde " .. N.word(i), vk = 9, fe = 0, cr = 0 }, { level = 60 })
  end
end

test("two friends push points at each other: a wanted alt, killed and witnessed every day (damped: at most twice his price a week)", function()
  one(); local top = 0
  for _ = 1, 28 do
    ok((N.A(c, A))); ok((N.W(c, B, A)))
    top = math.max(top, c.H.List("week")[1].points)
    M.Advance(86400); keepWanted("Grimm Zorn")
  end
  eq(c.R.Tier(G), 2, "all those victims made him most wanted: 2 points each")
  ok(top < 4.01, top); local all = c.H.List("all")[1]; eq(all.catches, 28); ok(all.points < 8.01, all.points)
  -- an honest hunter with four different people at his side in one week has twice as much
  for i = 1, 4 do ok((N.A(c, "Emil Ente"))); ok((N.W(c, "Z" .. N.word(i) .. " Zeuge", "Emil Ente"))); M.Advance(86400); keepWanted("Grimm Zorn") end
  eq(c.H.List("week")[1].name, "Emil Ente"); eq(c.H.List("week")[1].points, 8)
  -- his place sinks by at most ten served ones, never his tier
  ok(c.R.Tier(G) >= 1); ok(c.R.Get(G).served <= 10)
end)

test("a kill that never was: without a second person on nobody's board; with a lying one it stands (open)", function()
  one(); ok((N.A(c, A))); eq(#c.H.List("all"), 0); eq(c.R.Get(G).served, 0)
  ok((N.W(c, B, A))); eq(#c.H.List("all"), 1)
end)

test("a witness without the avenger's word: no entry, no served one, however many", function()
  one(); for i = 1, 30 do ok((N.W(c, "Z" .. N.word(i) .. " Zeuge", A))) end
  eq(#c.H.List("all"), 0); eq(c.R.Get(G).served, 0); eq(next(c.env.DeathNoteDB.realm.honor.av), nil)
  ok((N.A(c, A))); eq(c.H.Catches(A)[1].witnesses, 4, "four are kept"); eq(#c.env.DeathNoteDB.realm.honor.loose, 0)
end)

test("the same witness a hundred times: once; with a hundred kills twenty a day", function()
  one(); ok((N.A(c, A))); local n = 0
  for _ = 1, 100 do if N.W(c, B, A) then n = n + 1 end end
  eq(n, 1); eq(c.H.List()[1].points, 1)
  n = 0; for i = 1, 100 do if N.W(c, "Dora Dill", "S" .. N.word(i) .. " Schuetze") then n = n + 1 end end
  eq(n, 20); eq(c.H.Counters()["W-flood"], 160)
end)

test("revenge on somebody who was not wanted: nothing", function()
  one(); no((N.A(c, A, { name = "Rabe Schwarz" }))); no((N.W(c, B, A, { name = "Rabe Schwarz" }))); eq(#c.H.List("all"), 0)
  c.ns:Fire("REALM_CLAIM_SETTLED", { key = "Rabe-Schwarz", shooter = A, owner = B, t = time() - 60, confirmed = true })
  eq(#c.env.DeathNoteDB.realm.honor.loose, 0)
end)

test("an old message again: known, then too old; also after a restart", function()
  one(); local t = time() - 60
  ok((N.A(c, A, { t = t }))); ok((N.W(c, B, A, { t = t })))
  for _ = 1, 3 do no((N.A(c, A, { t = t }))); no((N.W(c, B, A, { t = t }))) end
  c.H.Init(c.env.DeathNoteDB, true); no((N.A(c, A, { t = t }))); no((N.W(c, B, A, { t = t })))
  eq(c.H.List()[1].points, 1); eq(c.H.List()[1].catches, 1); eq(#N.events(c, "REALM_HONOR_CATCH"), 1); eq(c.R.Get(G).served, 1)
  M.Advance(8 * 86400); keepWanted("Grimm Zorn"); local _, w = N.A(c, A, { t = t }); eq(w, "old"); eq(c.H.List("all")[1].catches, 1)
  -- somebody else's message under one's own name says something about oneself only
  one(); ok((N.A(c, "Emil Ente", { t = t }))); eq(#c.H.Catches(A), 0)
end)

test("clocks: a day ahead or a week behind is dropped; back within the week it needs its witness (open)", function()
  one(); no((N.A(c, A, { t = time() + 86400 }))); no((N.A(c, A, { t = time() - 8 * 86400 })))
  M.Advance(3 * 86400); ok((N.A(c, A, { t = time() - 2 * 86400 }))); eq(#c.H.List(), 0)
  ok((N.W(c, B, A, { t = time() - 2 * 86400 }))); eq(#c.H.List(), 1)
  -- a client whose own clock is an hour fast: his kills are "future" for the others
  local w2 = N.world(); local fast = w2.join("Anton", "Wurst", { time = function() return time() + 3600 end }); local d = w2.join("Cora", "Klee")
  N.toNoon(d); W = w2; w2.wanted("Grimm Zorn", nil, nil, nil, d); w2.wanted("Grimm Zorn", nil, nil, nil, fast)
  local g = w2.enemy("Grimm", "Zorn"); w2.kill(fast, g); w2.pass(); eq(d.H.Counters()["A-future"], 1)
end)

test("a flood of thanks: ten a day from one, twenty per kill, a hundred kept; nothing but a number", function()
  one(); local t = time() - 60
  c.ns:Fire("OWN_KILL", G, { t = t, name = "Grimm Zorn", f = "", mapID = 1 })
  local function T(who, to) return c.H.Hear("T", who, { to = c.full, name = "Grimm Zorn", t = to or t }, { level = 60 }) end
  for _ = 1, 200 do T(A) end
  eq(#c.H.Thanks(), 1); eq(c.H.Counters()["T-flood"], 190); eq(#N.events(c, "REALM_THANKS"), 1)
  for i = 1, 200 do T("D" .. N.word(i) .. " Dank") end
  eq(#c.H.Thanks(), 20); eq(c.H.Mine().thanks, 20); eq(c.H.List()[1], nil, "thanks are no points")
end)

test("invented avengers fill the store: the confirmed ones and my own stay", function()
  one(); c.ns:Fire("OWN_KILL", G, { t = time() - 60, name = "Grimm Zorn", f = "", mapID = 1 })
  for i = 1, 30 do local n = "E" .. N.word(i) .. " Echt"; ok((N.A(c, n))); ok((N.W(c, B == n and A or "Z" .. N.word(i) .. " Zeuge", n))) end
  for i = 1, 1000 do ok((N.A(c, "X" .. N.word(i) .. " Falsch"))) end
  local n = 0; for _ in pairs(c.env.DeathNoteDB.realm.honor.av) do n = n + 1 end
  ok(n <= c.H.C.MAX_AVENGERS, n); eq(#c.H.List(), 30); eq(c.H.Mine().open, 1)
  for i = 1, 40 do for j = 1, 20 do N.W(c, "Y" .. N.word(i) .. " Zeuge", "S" .. N.word(i * 50 + j) .. " Schuetze") end end
  eq(#c.env.DeathNoteDB.realm.honor.loose, c.H.C.MAX_LOOSE)
end)

test("one avenger, many kills: six a day", function()
  one(); local n = 0
  for i = 1, 8 do W.wanted("Ziel" .. N.word(i) .. " Boese", 5, 3, 2, nil, 1000 + i * 10) end; M.Advance(7200)
  for i = 1, 8 do if N.A(c, A, { name = "Ziel" .. N.word(i) .. " Boese" }) then n = n + 1 end end
  eq(n, 6)
end)

test("rubbish: every field, every kind; the sender is muted after five, never an error", function()
  one(); local bad = { false, {}, -1, 1.5, 0 / 0, 1 / 0, "", ("x"):rep(5000), "a|b c", "Grimm\nZorn", M.Secret("s"), M.Secret("n", "number"), M.SecretTable() }
  local n = 0
  for kind, fs in pairs({ A = { "name", "t", "map", "class", "rank", "path" }, W = { "name", "by", "t", "map" }, T = { "to", "name", "t" } }) do
    for _, f in ipairs(fs) do
      for _, v in ipairs(bad) do
        n = n + 1
        local d = { name = "Grimm Zorn", by = A, to = c.full, t = time() - 60, map = 1, rank = 1, class = "MAGE" }; d[f] = v
        local good, h = pcall(c.H.Hear, kind, "R" .. N.word(n) .. " Rest", d, { level = 60 }); ok(good, kind .. "." .. f .. ": " .. tostring(h))
        if kind ~= "A" or (f ~= "class" and f ~= "path") then no(h, kind .. "." .. f) end
      end
    end
  end
  no(M.ContainsSecret(c.env.DeathNoteDB))
  for _ = 1, 5 do c.H.Hear("A", "Rolf Rotz", { name = 5 }, { level = 60 }) end
  ok(c.R.Muted("Rolf Rotz")); local _, w = N.A(c, "Rolf Rotz"); eq(w, "muted")
  for _, d in ipairs(bad) do pcall(c.H.Hear, "A", "Egon Eck", d, { level = 60 }); pcall(c.H.Hear, "A", d, {}, { level = 60 }); pcall(c.H.Hear, "A", "Egon Eck", {}, d) end
  eq(#M.errors, 0)
end)

M.done("test_ehre200_angriff")
