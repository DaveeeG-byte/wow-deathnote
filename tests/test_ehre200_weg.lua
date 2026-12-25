-- Most Wanted, board of the avengers: the whole way with simulated clients (avenger, witness, onlooker, newcomer).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_net200_ehre")
local M, test, eq, ok, no, G = N.M, N.test, N.eq, N.ok, N.no, N.G

local W, a, b, c
local function three(o)
  W = N.world()
  a, b, c = W.join("Anton", "Wurst", o), W.join("Berta", "Senf"), W.join("Cora", "Klee")
  N.toNoon(a); W.wanted("Grimm Zorn")
  return W.enemy("Grimm", "Zorn")
end

test("a kill, a witness: on everybody's board, his place on the list sinks, the event comes once", function()
  local g = three()
  local before = c.R.Get(G).score
  W.kill(a, g, b)
  eq(#c.H.List("week"), 0, "nothing heard yet")
  eq(#a.H.List("week"), 0, "his own word alone puts nobody on the board"); eq(a.H.Mine("week").open, 1)
  local kinds = {}
  for _, m in ipairs(W.said) do
    kinds[#kinds + 1] = m.from.name .. m.kind; eq(m.prio, "new"); ok(m.delay >= 5 and m.delay <= 60)
  end
  table.sort(kinds); eq(table.concat(kinds, " "), "AntonA BertaW")
  W.pass()
  for _, x in ipairs({ a, b, c }) do
    local l = x.H.List("week")
    eq(#l, 1, x.name); eq(l[1].key, a.key); eq(l[1].name, "Anton Wurst"); eq(l[1].points, 1); eq(l[1].catches, 1); eq(l[1].place, 1)
    eq(l[1].class, "WARRIOR"); ok(l[1].firstOfWeek); eq(table.concat(l[1].badges, " "), "first_of_week"); eq(l[1].me, x == a)
    eq(#x.H.List("all"), 1); eq(x.H.FirstOfWeek().avenger, a.key)
    local e = N.events(x, "REALM_HONOR_CATCH"); eq(#e, 1); eq(e[1][2].avenger, a.key); eq(e[1][2].key, G); ok(e[1][2].fresh); eq(e[1][2].mine, x == a)
    ok(#N.events(x, "REALM_HONOR_CHANGED") >= 1); eq(x.R.Get(G).served, 1)
  end
  ok(c.R.Get(G).score < before)
  eq(a.H.Mine("week").open, 0); eq(a.H.Mine("all").place, 1); eq(c.H.Mine("week").place, nil); eq(c.H.Mine("week").points, 0)
  local x = c.H.Catches("Anton Wurst"); eq(#x, 1); eq(x[1].name, "Grimm Zorn"); eq(x[1].witnesses, 1); eq(x[1].tier, 1); no(x[1].thanked); eq(x[1].map, 1434)
  local w = c.H.Witnesses(G, a.full, x[1].t); eq(#w, 1); eq(w[1].key, b.key); eq(#c.H.Witnesses(G, b.key, x[1].t), 0)
  eq(#M.errors, 0)
end)

test("without a witness: only in his own book, never on a board", function()
  local g = three()
  W.kill(a, g); W.pass()
  for _, x in ipairs({ a, b, c }) do eq(#x.H.List("week"), 0); eq(#x.H.List("all"), 0); eq(x.R.Get(G).served, 0) end
  eq(a.H.Mine("week").open, 1); eq(#a.H.Catches(a.key), 1); ok(a.H.Catches(a.key)[1].open)
  eq(#c.H.Catches(a.key), 0, "others see no open kill"); eq(c.H.FirstOfWeek(), nil)
end)

test("the witness's word first, the avenger's later: the same", function()
  local g = three(); W.kill(a, g, b)
  local t, w
  for _, m in ipairs(W.said) do if m.kind == "W" then w = m else t = m end end
  t.at = M.now + 100; w.at = M.now + 1
  W.pass(20); eq(#c.H.List("week"), 0, "a witness without the avenger's own word is no entry")
  eq(#c.H.Witnesses(G, a.full, time()), 1, "but the bounty can ask for it")
  W.pass(200); eq(#c.H.List("week"), 1); eq(#c.env.DeathNoteDB.realm.honor.loose, 0)
end)

test("nobody wanted: nothing is said", function()
  three(); local g = W.enemy("Rabe", "Schwarz")
  W.kill(a, g, b); eq(#W.said, 0); eq(a.H.Counters()["own-tier"], 1); eq(b.H.Counters()["saw-tier"], 1); eq(a.H.Mine("week").open, 0)
end)

test("a mate's kill or the honour line's guess is no own kill; a namesake key neither", function()
  three()
  local row = { t = time(), name = "Grimm Zorn", f = "go", mapID = 1 }
  a.ns:Fire("OWN_KILL", G, row); row.f = "m"; a.ns:Fire("OWN_KILL", G, row); eq(a.H.Counters()["own-unsure"], 2)
  row.f = "p"; a.ns:Fire("OWN_KILL", "Grimm-Zorn#12", row); row.name = "Grimm"; a.ns:Fire("OWN_KILL", G, row); eq(a.H.Counters()["own-name"], 2)
  eq(#W.said, 0)
  row.name = "Grimm Zorn"; a.ns:Fire("OWN_KILL", G, row); eq(#W.said, 1, "my pet's blow is mine")
end)

test("a witness needs the shooter's name under the GUID that shot", function()
  three()
  local info = { name = "Grimm", surname = "Zorn" }
  M.units.party1 = { exists = true, isPlayer = true, name = "Anton", surname = "Wurst", guid = "Player-1-AA", faction = "Horde" }
  b.ns:Fire("GROUP_KILL", info, "Player-1-BB", "party1", time()); eq(b.H.Counters()["saw-name"], 1)
  M.units.party3 = { exists = true, isPlayer = true, name = "Dora", surname = "Dill", guid = "Player-1-BB", faction = "Horde" }
  b.ns:Fire("GROUP_KILL", info, "Player-1-BB", "party1", time()); eq(#W.said, 1); eq(W.said[1].text:match("^[^\t]+\t([^\t]+)"), "Dora Dill")
  b.ns:Fire("GROUP_KILL", { name = "Grimm" }, "Player-1-BB", "party3", time()); eq(b.H.Counters()["saw-name"], 2, "no surname, nobody")
end)

test("rank and path go along as the ranking shares them; the switch there holds here", function()
  local g = three()
  local card = { tier = 6, path = "j", total = 200, notch = 0 }
  a.ns.Ledger.RankCard = function() return card end
  W.kill(a, g, b); W.pass()
  local l = c.H.List("week"); eq(l[1].rankTier, 6); eq(l[1].rankPath, "j"); eq(a.H.List("week")[1].rankTier, 6)
  g = three(); a.ns.Ledger.RankCard = function() return card end
  a.ns.Store.Setting("ledger.shareRank", false)
  W.kill(a, g, b); W.pass(); eq(c.H.List("week")[1].rankTier, nil); eq(a.H.List("week")[1].rankTier, 6, "I see my own")
end)

test("a paid bounty stands behind a kill too, when both sides said so; an old one still counts within 14 days", function()
  local g = three()
  W.kill(a, g); W.pass()
  local t = c.env.DeathNoteDB.realm.honor.av[a.key].c[1].t
  local x = { key = G, shooter = a.full, owner = "Dora Dill", t = t }
  c.ns:Fire("REALM_CLAIM_SETTLED", x); eq(#c.H.List("week"), 0, "not confirmed")
  x.confirmed = true; x.owner = a.full; c.ns:Fire("REALM_CLAIM_SETTLED", x); eq(#c.H.List("week"), 0, "he paid himself")
  x.owner = "Dora Dill"; M.Advance(8 * 86400)
  c.ns:Fire("REALM_CLAIM_SETTLED", x)
  eq(#c.H.List("week"), 0); local l = c.H.List("all"); eq(#l, 1); eq(table.concat(l[1].badges, " "), "paid")
  ok(c.H.Catches(a.key)[1].paid); eq(#c.H.Witnesses(G, a.full, t), 0, "a poster is no witness")
  c.ns:Fire("REALM_CLAIM_SETTLED", x); eq(c.H.Counters()["paid-known"], 1)
end)

test("my own killer: the interface for other addons hears it once, source realm", function()
  local g = three()
  c.ns.Store.ApplyKill({ name = "Grimm", surname = "Zorn", guid = g }, { t = time() - 999, me = c.full, source = "recap" }, true)
  local got = {}
  c.env.RevengeBookAPI.RegisterCallback("t", "AVENGED", function(_, i) got[#got + 1] = i end)
  W.kill(a, g, b); W.pass()
  eq(#got, 1); eq(got[1].source, "realm"); eq(got[1].avenger, a.full); eq(got[1].target, "Grimm Zorn"); eq(got[1].confidence, "reported")
  eq(#N.events(b, "AVENGED_HEARD"), 0, "not b's killer")
  c.ns:Fire("AVENGED_HEARD", G, a.full, got[1].time + 30, "guild"); eq(#got, 1, "the guild says the same kill: one event")
end)

test("who was offline: the newest own statements once more after the login, not within six hours, only this char's", function()
  local g = three(); c.online = false
  W.kill(a, g, b); W.pass(); eq(#c.H.List("week"), 0)
  c.online = true
  local function again(x)
    local db = x.env.DeathNoteDB
    x.online = false; W.clients[x == a and 1 or 2] = nil
    local n = {}
    for _, y in pairs(W.clients) do n[#n + 1] = y end
    W.clients = n
    return W.join(x.name, x.surname, { db = db })
  end
  local said = #W.said
  local a2 = again(a); M.Advance(5); eq(#W.said, said, "said a moment ago")
  eq(#a2.H.List("week"), 1, "the board is saved")
  M.Advance(7 * 3600); W.clients = { b, c }
  local a3 = W.join("Anton", "Wurst", { db = a2.env.DeathNoteDB, nolive = true }); M.Advance(5)
  eq(#W.said, said, "the channel is not up"); a3.net.state = "alone"; a3.ns:Fire("REALM_STATE", "alone"); a3.ns:Fire("REALM_STATE", "live")
  eq(#W.said, said + 1); eq(W.said[#W.said].prio, "repeat"); W.pass(300)
  eq(#c.H.List("week"), 0); eq(c.H.Mine("week").open, 0)
  W.clients = { a3, c }
  W.join("Berta", "Senf", { db = b.env.DeathNoteDB }); W.pass(300)
  eq(#c.H.List("week"), 1); no(N.events(c, "REALM_HONOR_CATCH")[1][2].fresh)
  -- another char on the same account says nothing of it
  local other = W.join("Emil", "Ente", { db = a3.env.DeathNoteDB }); eq(#other.H.OwnStatements(), 0); eq(#a3.H.OwnStatements(), 1)
end)

test("the channel refuses: kept unsent, said after the next login", function()
  local g = three(); a.net.refuse = "full"
  W.kill(a, g, b); eq(a.H.OwnStatements()[1].sent, nil); eq(b.H.OwnStatements()[1].kind, "W")
  W.clients = { b, c }; W.air = {}
  W.join("Anton", "Wurst", { db = a.env.DeathNoteDB }); eq(#W.air, 1)
end)

test("thanks: one click, a whisper to the avenger, once per kill", function()
  local g = three(); W.kill(a, g, b); W.pass()
  local x = c.H.Catches(a.key)[1]
  ok(c.H.CanThank(a.key, x.key, x.t)); ok(c.H.Thank(a.key, x.key, x.t))
  local m = W.said[#W.said]; eq(m.kind, "T"); eq(m.to, a.full); W.pass()
  local e = N.events(a, "REALM_THANKS"); eq(#e, 1); eq(e[1][2].from, c.key); eq(e[1][2].key, G)
  eq(#a.H.Thanks(), 1); eq(a.H.Thanks()[1].name, c.full); eq(a.H.Mine("week").thanks, 1); eq(#N.events(b, "REALM_THANKS"), 0)
  eq(c.H.Thanks("said")[1].key, a.key); ok(c.H.Catches(a.key)[1].thanked)
  local h, why = c.H.Thank(a.key, x.key, x.t); no(h); eq(why, "known")
  h, why = a.H.Thank(a.key, x.key, x.t); no(h); eq(why, "self")
  h, why = c.H.Thank(b.key, x.key, x.t); no(h); eq(why, "claim")
  b.net.refuse = "full"; h, why = b.H.Thank(a.key, x.key, x.t); no(h); eq(why, "full"); eq(#b.H.Thanks("said"), 0)
end)

test("in combat: heard, but told and drawn after the fight", function()
  local g = three(); c.combat = true
  W.kill(a, g, b); W.pass(); local n = #N.events(c, "REALM_HONOR_CHANGED"); eq(n, 0)
  c.combat = false; c.fire("PLAYER_REGEN_ENABLED"); M.Advance(6); eq(#N.events(c, "REALM_HONOR_CHANGED"), 1); eq(#c.H.List("week"), 1)
  -- a built board stays as it is during a fight
  c.combat = true; local t = time(); N.A(c, "Dora Dill", { t = t }); N.W(c, b.full, "Dora Dill", { t = t }); eq(#c.H.List("week"), 1)
  c.combat = false; eq(#c.H.List("week"), 2)
end)

test("the letter: only what this char said, tried once a session", function()
  local g = three(); a.net.refuse = "full"; W.kill(a, g, b); W.clients = { b, c }
  local said = #W.said
  W.join("Emil", "Ente", { db = a.env.DeathNoteDB }); eq(#W.said, said, "another char of the account")
  local x = W.join("Anton", "Wurst", { db = a.env.DeathNoteDB, nolive = true }); local n, send = 0, x.net.Send
  x.net.Send = function() n = n + 1; return false, "full" end; x.net.state = "live"
  for _ = 1, 5 do x.ns:Fire("REALM_STATE", "live") end; eq(n, 1); x.net.Send = send
end)

test("ten thanks a day", function()
  three(); M.Advance(120); local t = time() - 60; local n, why = 0
  for i = 1, 12 do
    local who = "R" .. N.word(i) .. " Echt"; ok((N.A(c, who, { t = t }))); ok((N.W(c, b.full, who, { t = t })))
    local h, w = c.H.Thank(who, G, t); if h then n = n + 1 else why = w end
  end
  eq(n, 10); eq(why, "flood"); M.Advance(86400); ok(c.H.Thank("R" .. N.word(12) .. " Echt", G, t))
end)

test("somebody in my book who never killed me is not my killer", function()
  local g = three()
  c.ns.Store.ApplyKill({ name = "Grimm", surname = "Zorn", guid = g }, { t = time() - 999, me = c.full, source = "suspect" }, false)
  ok(c.ns.Store.Get(G)); W.kill(a, g, b); W.pass(); eq(#c.H.List(), 1); eq(#N.events(c, "AVENGED_HEARD"), 0)
end)

M.done("test_ehre200_weg")
