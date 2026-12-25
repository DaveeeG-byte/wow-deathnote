-- Most Wanted, board of the avengers: every rule on receipt, points, week and all, order.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_net200_ehre")
local M, test, eq, ok, no, G = N.M, N.test, N.eq, N.ok, N.no, N.G

local W, c
local function wanted(...) W.wanted(...); M.Advance(7200) end   -- a kill counts from then on
local function one(name) W = N.world(); c = W.join("Cora", "Klee"); N.toNoon(c); if name ~= false then wanted(name or "Grimm Zorn") end return c end
local function why(ok1, reason) no(ok1); return reason end
local A = "Anton Wurst"
local function caught(who, by, over) assert(N.A(c, who, over)); local g, r = N.W(c, by, who, over); if not g then error(r, 2) end end

test("A: name, self, time, wanted then, level, sender", function()
  one()
  eq(why(N.A(c, A, { name = "Grimm" })), "name"); eq(why(N.A(c, A, { name = "Grimm Zorn-Realm" })), "name")
  eq(why(N.A(c, "Berta Senf", { name = "Berta Senf" })), "self")
  eq(why(N.A(c, A, { t = time() + 601 })), "future"); eq(why(N.A(c, A, { t = time() - 7 * 86400 })), "old")
  eq(why(N.A(c, A, { t = 1.5 })), "broken")
  eq(why(N.A(c, "Dora Dill", { map = -1 })), "broken"); eq(why(N.A(c, "Dora Dill", { rank = 11 })), "broken")
  eq(why(N.A(c, "Dora Dill", { path = "x" })), "broken"); eq(why(N.A(c, "Dora Dill", { class = "KOCH" })), "broken")
  eq(why(N.A(c, "Emil Ente", { name = "Rabe Schwarz" })), "tier")
  eq(why(N.A(c, "Emil Ente", nil, {})), "level"); eq(why(N.A(c, "Emil Ente", nil, { level = 101 })), "level")
  eq(why(N.A(c, "Emil")), "sender"); eq(why(N.A(c, c.full)), "echo"); eq(why(N.A(c, A, nil, { own = true })), "sender")
  eq(next(c.env.DeathNoteDB.realm.honor.av), nil, "nothing kept")
  ok((N.A(c, "Emil Ente-Forever")))
  eq(why(c.H.Hear("X", A, {}, { level = 1 })), "off")
end)

test("not wanted at the time of the kill: does not count, also when he is wanted now", function()
  one(false); M.Advance(3600); W.wanted("Grimm Zorn")
  eq(why(N.A(c, A, { t = time() - 1800 })), "tier"); eq(why(N.W(c, "Berta Senf", A, { t = time() - 1800 })), "tier")
  ok((N.A(c, A, { t = time() })))
end)

test("W: the avenger is no witness of his own, nor the killed one; names", function()
  one()
  eq(why(N.W(c, A, A)), "self"); eq(why(N.W(c, "Grimm Zorn", A)), "self"); eq(why(N.W(c, "Berta Senf", "Grimm Zorn")), "self")
  eq(why(N.W(c, "Berta Senf", "Anton")), "name"); eq(why(N.W(c, "Berta Senf", A, { map = "x" })), "broken")
  eq(why(N.W(c, "Berta Senf", A, { t = time() + 700 })), "future"); eq(why(N.W(c, "Berta Senf", A, { t = time() - 7 * 86400 })), "old")
  ok((N.W(c, "Berta Senf", A))); eq(why(N.W(c, "Berta Senf", A)), "known"); eq(#c.env.DeathNoteDB.realm.honor.loose, 1)
  ok((N.A(c, A))); eq(#c.H.List(), 1); eq(why(N.W(c, "Berta Senf", A)), "known"); ok((N.W(c, "Dora Dill", A)))
  eq(c.H.Catches(A)[1].witnesses, 2); eq(#c.H.Witnesses(G, A, time() - 60), 2)
end)

test("witness and avenger must mean the same kill (two minutes)", function()
  one(); local t = time() - 1000
  ok((N.A(c, A, { t = t }))); ok((N.W(c, "Berta Senf", A, { t = t + 121 }))); eq(#c.H.List(), 0)
  ok((N.W(c, "Dora Dill", A, { t = t + 120 }))); eq(#c.H.List(), 1)
end)

test("the same target once a day; the first confirmed one counts; the next day again", function()
  one(); local t = time() - 3600
  caught(A, "Berta Senf", { t = t }); ok((N.A(c, A, { t = t + 600 }))); ok((N.W(c, "Dora Dill", A, { t = t + 600 })))
  eq(c.H.List()[1].catches, 1); eq(c.H.List()[1].points, 1); eq(c.R.Get(G).served, 1)
  ok((N.A(c, A, { t = t + 1200 }))); eq(why(N.A(c, A, { t = t + 1800 })), "day"); eq(why(N.A(c, A, { t = t + 1210 })), "known")
  M.Advance(86400); caught(A, "Dora Dill"); eq(c.H.List()[1].catches, 2); eq(c.H.List()[1].points, 2); eq(c.R.Get(G).served, 2)
end)

test("an unconfirmed kill does not take the day from a later one", function()
  one(); local t = time() - 3600
  ok((N.A(c, A, { t = t }))); caught(A, "Berta Senf", { t = t + 600 }); eq(c.H.List()[1].catches, 1); eq(#c.H.Catches(A), 1)
  ok((N.W(c, "Dora Dill", A, { t = t }))); eq(c.H.List()[1].catches, 1, "late, but the same day"); eq(c.R.Get(G).served, 1)
  eq(#N.events(c, "REALM_HONOR_CATCH"), 1)
end)

test("points: most wanted two; the same person half as much each time, a new one the full point", function()
  one(); wanted("Rabe Schwarz", 10, 5, 3); wanted("Aal Glatt"); wanted("Wolf Grau")
  eq(c.R.Tier("Rabe-Schwarz"), 2)
  local t = time() - 3600
  caught(A, "Berta Senf", { name = "Rabe Schwarz", t = t }); eq(c.H.List()[1].points, 2)
  caught(A, "Berta Senf", { t = t + 200 }); eq(c.H.List()[1].points, 2.5)
  caught(A, "Berta Senf", { name = "Aal Glatt", t = t + 400 }); eq(c.H.List()[1].points, 2.75)
  caught(A, "Dora Dill", { name = "Wolf Grau", t = t + 600 }); eq(c.H.List()[1].points, 3.75)
  eq(table.concat(c.H.List()[1].badges, " "), "first_of_week most_wanted three_targets")
  -- the same witness for another avenger starts fresh; a week later too
  caught("Emil Ente", "Berta Senf", { t = t + 800 }); eq(c.H.List()[2].points, 1)
end)

test("week and all: after seven days only in all; after half a year without a kill gone", function()
  one(); caught(A, "Berta Senf"); caught("Emil Ente", "Berta Senf", { t = time() - 50 })
  M.Advance(6 * 86400); wanted("Rabe Schwarz"); caught("Emil Ente", "Berta Senf", { name = "Rabe Schwarz" })
  local l = c.H.List("week"); eq(#l, 2); eq(l[1].name, "Emil Ente"); eq(l[1].points, 1.5); eq(l[1].place, 1); eq(l[2].place, 2)
  M.Advance(86400 + 100)
  l = c.H.List("week"); eq(#l, 1); eq(l[1].points, 0.5); eq(#c.H.List("all"), 2)
  for _, d in ipairs({ 14, 21, 60, 150 }) do
    M.Advance(d * 86400 - (time() - (c.t0 or time()))); c.t0 = c.t0 or time()
    eq(#c.H.List("week"), 0); l = c.H.List("all"); eq(#l, 2); eq(l[1].points, 1.5, d .. " days"); eq(l[1].catches, 2); eq(l[2].points, 1)
  end
  M.Advance(200 * 86400); eq(#c.H.List("all"), 0); eq(next(c.env.DeathNoteDB.realm.honor.av), nil)
end)

test("open kills are thrown away after two weeks, settled ones leave only their points", function()
  one(); ok((N.A(c, A))); caught("Emil Ente", "Berta Senf"); M.Advance(15 * 86400); c.H.List("all")
  local av = c.env.DeathNoteDB.realm.honor.av
  eq(av["Anton-Wurst"], nil); eq(av["Emil-Ente"].op, 1); eq(#av["Emil-Ente"].c, 1); M.Advance(7 * 86400); c.H.List("all"); eq(#av["Emil-Ente"].c, 0)
end)

test("first of the week: the earliest confirmed kill since Monday, one only, new every week", function()
  one()
  while (c.R.DayOf(time()) + 3) % 7 ~= 2 do M.Advance(86400) end   -- Wednesday
  wanted("Rabe Schwarz")
  caught(A, "Berta Senf", { t = time() - 100, name = "Rabe Schwarz" }); eq(c.H.FirstOfWeek().by, A)
  caught("Emil Ente", "Berta Senf", { t = time() - 400, name = "Rabe Schwarz" }); eq(c.H.FirstOfWeek().by, "Emil Ente")
  local n = 0; for _, r in ipairs(c.H.List("week")) do if r.firstOfWeek then n = n + 1 end end; eq(n, 1)
  M.Advance(5 * 86400); eq(c.H.FirstOfWeek(), nil, "Monday"); eq(#c.H.List("week"), 2, "still within seven days")
  wanted("Aal Glatt"); caught(A, "Dora Dill", { name = "Aal Glatt" }); eq(c.H.FirstOfWeek().by, A)
end)

test("a target that fell off the list stands nowhere with his name", function()
  one(); caught(A, "Berta Senf"); eq(c.H.Catches(A)[1].name, "Grimm Zorn")
  M.Advance(13.5 * 86400); eq(c.R.Tier(G), 0); eq(#c.H.Catches(A), 1); eq(c.H.Catches(A)[1].name, nil)
end)

test("T: only to me, only for a kill of mine, once per person", function()
  W = N.world(); c = W.join("Cora", "Klee"); N.toNoon(c); wanted("Grimm Zorn")
  local t = time() - 60
  c.ns:Fire("OWN_KILL", G, { t = t, name = "Grimm Zorn", f = "", mapID = 1 })
  local function T(who, over) local d = { to = c.full, name = "Grimm Zorn", t = t }; for k, v in pairs(over or {}) do d[k] = v end return c.H.Hear("T", who, d, { level = 60 }) end
  eq(why(T(A, { to = "Emil Ente" })), "notme"); eq(why(T(A, { name = "Rabe Schwarz" })), "claim"); eq(why(T(A, { t = t - 500 })), "claim")
  eq(why(T(A, { t = time() + 700 })), "future"); eq(why(T(c.full)), "echo"); eq(why(T(A, { to = "x" })), "name")
  ok((T(A))); eq(why(T(A)), "known"); ok((T("Berta Senf"))); eq(#c.H.Thanks(), 2); eq(c.H.Mine().thanks, 2)
  M.Advance(15 * 86400); c.H.Init(c.env.DeathNoteDB, true); eq(#c.H.Thanks(), 0)
end)

test("the wire: there and back, longest names, broken fields are nothing", function()
  one()
  local E, D = c.H.Encode, c.H.Decode
  local long = ("\195\164"):rep(24) .. " " .. ("\195\164"):rep(24)
  local a = { name = long, t = 1700000000, map = 99999, class = "DEMONHUNTER", rank = 10, path = "s" }
  local f = E.A(a); ok(#table.concat(f, "\t") + 8 <= 255); for k, v in pairs(D.A(f)) do eq(v, a[k], k) end
  local w = { name = long, by = long, t = 1700000000, map = 99999 }
  f = E.W(w); ok(#table.concat(f, "\t") + 8 <= 255, #table.concat(f, "\t")); for k, v in pairs(D.W(f)) do eq(v, w[k], k) end
  local t = { to = long, name = long, t = 1700000000 }; f = E.T(t); for k, v in pairs(D.T(f)) do eq(v, t[k], k) end
  local n = D.A(E.A({ name = "A B", t = 1, map = 0, rank = 0 })); eq(n.class, nil); eq(n.path, nil)
  eq(E.A({ name = "A B", t = 0 / 0, map = 0, rank = 0 }), nil); eq(E.W({ name = "A B", t = 1, map = 0 }), nil)
  local x = D.A({ "A B", "0x10", " 5", "", "1e1", "-" }); eq(x.t, nil); eq(x.map, nil); eq(x.rank, nil); eq(x.class, nil)
  D.A({}); D.W({}); D.T({})
  eq(why(c.H.Hear("A", A, D.A({}), { level = 60 })), "name")
end)

test("eight days later the same witness counts in full again", function()
  one(); caught(A, "Berta Senf"); M.Advance(8 * 86400); caught(A, "Berta Senf"); eq(c.H.List("all")[1].points, 2); eq(c.H.List("week")[1].points, 1)
end)

test("four persons per kill, also when they come after the avenger's word", function()
  one(); ok((N.A(c, A))); for i = 1, 4 do ok((N.W(c, "Z" .. N.word(i) .. " Zeuge", A))) end
  eq(why(N.W(c, "Emil Ente", A)), "full"); eq(c.H.Catches(A)[1].witnesses, 4)
end)

test("a very busy avenger: 48 kills are kept, the oldest gives way with its points, nobody can send it again", function()
  one(); local first
  for d = 1, 9 do
    for i = 1, 6 do
      local n = "Ziel" .. N.word(d * 6 + i) .. " Boese"
      W.wanted(n, 5, 3, 1, nil, 1000 + (d * 6 + i) * 10); M.Advance(1)
      c.R.Hear("Vx" .. N.word(d * 6 + i) .. " Opfer", { name = n, level = 60, guild = "", t = time() - 86400, map = 1, vl = 40, vg = "", vk = 9, fe = 0, cr = 0 }, { level = 60 })
      M.Advance(1); first = first or time(); caught(A, "Z" .. N.word(d * 6 + i) .. " Zeuge", { name = n, t = time() })
    end
    M.Advance(86400 - 12)
  end
  local l = c.H.List("all")[1]; eq(l.catches, 54); eq(l.points, 54); eq(#c.env.DeathNoteDB.realm.honor.av["Anton-Wurst"].c, 48)
  eq(why(N.A(c, A, { name = "Ziel" .. N.word(7) .. " Boese", t = first })), "old")
end)

M.done("test_ehre200_regeln")
