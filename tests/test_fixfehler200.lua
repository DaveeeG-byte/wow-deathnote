-- 2.0.0, the fixes of the hunt "fehler": the edges beside its proofs (tests/jagd200/fehler_*.lua). All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local T = require("_kopf200")
local M, test, eq, ok, no, KEY = K.M, K.test, K.eq, K.ok, K.no, T.KEY
local G = "Grimm-Zorn"
local B, W1 = "Berta Senf", "Anton Wurst"

-- `n` invented killers, `each` liars per name (each liar 6 names a day, 14 days back: 84), from g guilds
local function flood(n, each, g)
  local i, group = 0, 0
  while i < n do
    group = group + 1
    for day = 0, 13 do
      for _ = 1, 6 do
        i = i + 1
        for q = 1, each do
          K.hear(K.victim(20000 + group * 10 + q), { name = "E" .. K.word(i) .. " Niemand", vg = "Bande " .. K.word(q % g), guild = "",
            t = time() - 300 - day * 86400 })
        end
      end
    end
  end
end

test("6: a real killer still gathers his victims when the store is full of names of 36 liars (OPEN: from 42 on he does not)", function()
  local _, R = K.load(); K.toNoon()
  flood(500, 6, 6)
  for i = 1, 5 do
    K.hear(K.victim(i), { name = "Grimm Zorn", vg = "Gilde " .. K.word(i % 3), t = time() - 60 - (i % 2) * 86400 })
    for j = 1, 25 do K.hear(K.victim(1000 + i * 100 + j), { name = "F" .. K.word(i * 100 + j) .. " Fremd", t = time() - 200 }) end
  end
  eq(R.Tier(G), 1)
end)

test("6: 450 invented WANTED players do not lock the store: a real one gets in, and one who is wanted stays", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Alter Zorn", 5, 3, 2); eq(R.Tier("Alter-Zorn"), 1)
  -- 55 liars, five per name, every name on two days: 42 names each (6 a day)
  local n = 0
  for group = 1, 11 do
    for pair = 0, 6 do
      for _ = 1, 6 do
        n = n + 1
        for q = 1, 5 do for d = 0, 1 do
          K.hear(K.victim(20000 + group * 10 + q), { name = "E" .. K.word(n) .. " Niemand", vg = "Bande " .. K.word(q % 3), guild = "",
            t = time() - 300 - (pair * 2 + d) * 86400 })
        end end
      end
    end
  end
  ok(select(1, R.Count()) > R.C.WANTED_KEEP, "the liars fill the list: " .. R.Count())
  for i = 1, 5 do
    K.hear(K.victim(i + 50), { name = "Grimm Zorn", vg = "Gilde " .. K.word(i % 3), t = time() - 60 - (i % 2) * 86400 })
    for j = 1, 45 do K.hear(K.victim(1000 + i * 100 + j), { name = "F" .. K.word(i * 100 + j) .. " Fremd", t = time() - 200 }) end
  end
  eq(R.Tier(G), 1); eq(R.Tier("Alter-Zorn"), 1)
end)

test("3: the guild: five victims of three guilds and more than half of those who name one, whatever the time; it survives a reload", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2, 0, { guild = "" }); eq(R.Get(G).guild, "")
  for i = 1, 2 do K.hear(K.victim(100 + i), { vg = "Bande " .. K.word(i), guild = "Text", t = time() + 500 }) end
  eq(R.Get(G).guild, "", "two of the two who name one")
  K.gank("Grimm Zorn", 10, 5, 2, 200); eq(R.Get(G).guild, "Nacht", "ten of the twelve who name one")
  R.Init(_G.DeathNoteDB, true); eq(R.Get(G).guild, "Nacht")
  local k = _G.DeathNoteDB.realm.killers[G]
  eq(k.guild, "Nacht"); eq(K.size(k.q.guild), 7)
  k.q = { guild = { [5] = 1, ["Weg-Da"] = "x" }, class = 7 }; R.Init(_G.DeathNoteDB, true); eq(k.q, nil)
  k.q = "kaputt"; R.Init(_G.DeathNoteDB, true); eq(k.q, nil); eq(R.Get(G).guild, "Nacht"); eq(#M.errors, 0)
end)

test("3: five liars of one guild write no text; what this client saw itself goes first", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2, 0, { guild = "" })
  for i = 1, 6 do K.hear(K.victim(100 + i), { vg = "Bande", guild = "Text" }) end
  eq(R.Get(G).guild, "")
  K.die({ guild = "Morgenrot" }); eq(R.Get(G).guild, "Morgenrot")
end)

test("3: a time ahead of the clock is no later than now", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2); K.hear("Aa Bb", { t = time() + 500, level = 1 })
  eq(R.Get(G).last, time()); M.Advance(5); K.hear("Ab Bb", { t = time(), level = 60 }); eq(R.Get(G).level, 60)
end)

test("4: who has a confirmed payment keeps his place, the same gold pushes nobody out", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  T.falsch(B, "B", { KEY, 5, t }); T.falsch(B, "Q", { W1, "Ganz-Anders", t, t, 1, 5 })
  T.falsch(B, "B", { "Rabe-Schwarz", 5, t }); T.falsch(B, "Q", { W1, "Rabe-Schwarz", t, t, 1, 5 }); T.falsch(W1, "R", { B, "Rabe-Schwarz", t, t, 5, "h" })
  eq(c.B.Morale(B), "paid")
  for i = 1, 9 do T.falsch("F" .. T.word(i) .. " Flut", "B", { KEY, 10, t }) end
  T.falsch("Gleich Viel", "B", { KEY, 5, t }); eq(T.gruende(c, "B.full"), 1)
  for i = 11, 19 do T.falsch("F" .. T.word(i) .. " Flut", "B", { KEY, 99999, t }) end
  local rows = c.B.Rows(KEY)
  eq(#rows, 10); eq(rows[10].by, B, "nine richer ones took the places of the others")
end)

test("5, 8: the shooter asks again by the clock, once an hour at most while the poster is silent, and ends after 14 days", function()
  local b, a, _, net = T.drei(50)
  b.n.online = false
  T.toetet(a); T.lauf()
  local function day()
    local n = #net.of("C")
    for _ = 1, 24 do a.B.Round(); T.lauf(3600) end
    return #net.of("C") - n
  end
  ok(day() >= 1); local n = day(); ok(n >= 20 and n <= 24, "a day: " .. n)
  T.tage(12); eq(day(), 0)
  no(a.B.Round())
end)

test("8: 'paid' taken back while the shooter is away: he learns it", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf()
  ok(b.B.Pay(b.B.Claims()[1], "hand")); T.lauf(); eq(a.B.Earned()[1].state, "reported")
  a.n.online = false; ok(b.B.Decide(b.B.Claims()[1], "open")); T.lauf(); eq(a.B.Earned()[1].state, "reported")
  a.n.online = true; T.tage(1.1); M.Advance(600); a.B.Round(); T.lauf(); eq(a.B.Earned()[1].state, "open")
end)

test("8: gold for a record of 'somebody was first': only the exact sum, and nobody is told", function()
  local b, a, _, net = T.drei(50)
  b.n.online = false
  T.toetet(a); local x = a.B.Earned()[1]
  T.falsch(B, "Q", { W1, KEY, x.t, x.b, 3, 50 }); eq(x.state, "gone")
  eq(a.B.Incoming(B, 49, "mail"), 0); eq(a.B.Incoming(B, 51, "mail"), 0); eq(x.state, "gone")
  eq(a.B.Incoming(B, 50, "mail"), 1); eq(x.state, "paid"); eq(#net.of("R"), 0)
  T.falsch(B, "Q", { W1, KEY, x.t, x.b, 1, 50 }); eq(#net.of("R"), 1, "the poster named it")
end)

test("9: 'received' heard before the poster's word counts from his word on; a flood of others does not push it out", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  T.falsch(B, "B", { KEY, 50, t })
  T.falsch(W1, "R", { B, KEY, t, t, 50, "h" }); eq(c.B.Morale(B), "none")
  T.falsch(B, "Q", { W1, KEY, t, t, 1, 50 }); eq(c.B.Morale(B), "paid"); eq(T.zahl(c, "REALM_CLAIM_SETTLED"), 1)
  M.Advance(30)
  for i = 1, 20 do T.falsch("F" .. T.word(i) .. " Flut", "R", { B, KEY, t + 5, t, 50, "h" }) end
  local mo, n = c.B.Morale(B); eq(mo, "paid"); eq(n, 1)
  eq(c.B.Confirmed(KEY, W1, t), B)
  T.falsch(B, "B", { "Rabe-Schwarz", 5, t }); T.falsch(W1, "R", { B, "Rabe-Schwarz", t, t, 5, "h" })
  eq(c.B.Morale(B), "paid", "a word without proof does not replace a proven one of the same shooter")
end)

test("1: invented claims about a real bounty: at most six answers an hour in all", function()
  local b, _, _, net = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  local n = #net.of("Q", B)
  for r = 1, 20 do
    for i = 1, 20 do T.falsch("F" .. T.word(i) .. " Flut", "C", { B, KEY, time(), t0 + r, 0 }) end
    M.Advance(100)
  end
  local q = #net.of("Q", B) - n
  ok(q >= 1 and q <= 6, q)
end)

M.done("test_fixfehler200")
