-- Most Wanted, bounty: the switch, the saved data (repair, caps, expiry, reload), up from 1.10.0 and back, secret values.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local T = require("_kopf200")
local M, H, test, eq, ok, no, KEY = T.M, T.H, T.test, T.eq, T.ok, T.no, T.KEY
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")
local copy = H.tiefe_kopie

test("off as shipped: nothing registered, nothing stored, the stock's debts as before", function()
  local W = T.welt()
  local ev, bus, kinds = {}, {}, 0
  local c = W.neu("Berta", "Senf", { off = true, prep = function(c)
    local on, reg = c.ns.On, c.ns.RegisterEvent
    c.ns.On = function(s, e, f) bus[#bus + 1] = e; return on(s, e, f) end
    c.ns.RegisterEvent = function(s, e, f) ev[#ev + 1] = e; return reg(s, e, f) end
    c.ns.RealmNet.Register = function(kind) if ("BbCQRN"):find(kind, 1, true) then kinds = kinds + 1 end end   -- (not the board's)
  end })
  T.lauf(2000)
  eq(#ev, 0, table.concat(ev, ",")); eq(#bus, 0, table.concat(bus, ",")); eq(kinds, 0); eq(c.env.DeathNoteDB.realm, nil)
  no(c.B.Has(KEY)); eq(#c.B.Rows(KEY), 0); eq((c.B.Total(KEY)), 0); eq(#c.B.OwnList(), 0); eq(#c.B.Claims(), 0); eq(#c.B.Earned(), 0)
  eq(c.B.Morale("Berta Senf"), "none"); no((c.B.CanPost(KEY, 5))); no((c.B.Post(KEY, 5))); no((c.B.Withdraw(KEY))); no(c.B.Round())
  no((c.B.Receive("B", "Anna Apfel", { key = KEY, g = 5, t = time() }, { level = 60 }))); eq(c.B.Confirmed(KEY, "Anna Apfel", 1), nil)
  eq(#c.D.Owed(), 0)
  -- switched on in the running game: once
  c.R.SetBeta(true); eq(kinds, 0, "the first question is open"); c.R.SetJoin(true); eq(kinds, 6)
  local n = #ev
  ok(n >= 5); c.R.SetJoin(false); eq(#c.B.Claims(), 0); no(c.B.Round()); c.R.SetJoin(true); eq(#ev, n); eq(kinds, 6)
end)

test("switched off in the middle: silent; on again: everything is there", function()
  local b, a, _, net = T.drei(50)
  T.toetet(a); T.lauf()
  b.R.SetJoin(false)
  eq(#b.D.Owed(), 1, "a debt stays a debt"); no(b.B.Has(KEY))
  local n = #net.of("B", b.full); T.lauf(5000); eq(#net.of("B", b.full), n)
  b.R.SetJoin(true); eq(#b.D.Owed(), 1)
end)

test("reload: bounty, claim, record, habit stay", function()
  local b, a, c, _, W = T.drei(50)
  T.toetet(a); T.lauf(); ok(b.B.Pay(b.B.Claims()[1], "hand")); T.lauf(); ok(a.B.ConfirmReceived(a.B.Earned()[1])); T.lauf()
  for _, x in ipairs({ a, b, c }) do x.n.online = false end
  local b2 = W.neu("Berta", "Senf", { db = copy(b.env.DeathNoteDB), plain = true })
  local a2 = W.neu("Anton", "Wurst", { db = copy(a.env.DeathNoteDB), plain = true })
  local c2 = W.neu("Cora", "Klee", { db = copy(c.env.DeathNoteDB), plain = true })
  M.Advance(1)
  eq(b2.B.Claims()[1].state, "paid"); ok(b2.B.Claims()[1].conf); eq(a2.B.Earned()[1].state, "paid")
  eq(c2.B.Morale("Berta Senf"), "paid"); no(c2.B.Has(KEY)); eq(c2.B.Confirmed(KEY, "Anton Wurst", a2.B.Earned()[1].t), "Berta Senf")
end)

test("repair: broken, old and too many entries go, good ones stay", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  local function cl(o) local x = { key = KEY, by = "Anton Wurst", char = "Cora Klee", t = t, g = 5, b = t, state = "open" }
    for k, v in pairs(o or {}) do x[k] = v end return x end
  local x = { v = 9, junk = {}, own = { ["Cora Klee"] = { [KEY] = { g = 5, t = t }, ["Taeter"] = { g = 5, t = t }, ["Rabe-Schwarz"] = { g = 0, t = t } },
      Cora = {}, [7] = 1 },
    ended = { { key = KEY, char = "Cora Klee", t = t - 5, g = 5, e = t }, { key = KEY }, 5 },
    claims = { cl(), cl({ state = "x" }), cl({ by = "Anton" }), cl({ t = t - 40 * T.DAY }), cl({ g = 1e9 }), cl({ t = 0 / 0 }), cl({ how = {}, un = "x", via = 3 }), "y" },
    earned = { cl({ owner = "Berta Senf", char = "Anton Wurst" }), cl({ owner = "Berta" }) },
    heard = { [KEY] = { ["Berta-Senf"] = { by = "Berta Senf", g = 5, t = t, was = 5 }, ["Emil-Rot"] = { by = "Berta Senf", g = 5, t = t } }, x = 1, [3] = {} },
    morale = { ["Berta-Senf"] = { by = "Berta Senf", at = t, open = { ["Emil-Rot"] = { t = t, k = KEY }, y = {} }, paid = 3 }, ["Emil-Rot"] = { by = "Emil Rot", at = t } } }
  local r = c.B.Sanitize(x, t)
  eq(r.junk, nil); eq(r.v, nil); eq(r.own["Cora Klee"][KEY].g, 5); eq(r.own["Cora Klee"]["Rabe-Schwarz"], nil); eq(r.own.Cora, nil); eq(r.own[7], nil)
  eq(#r.ended, 1); eq(#r.claims, 2); eq(#r.earned, 1)
  for _, y in ipairs(r.claims) do eq(y.via, "realm"); eq(y.how, nil); eq(y.un, nil) end
  ok(r.heard[KEY]["Berta-Senf"]); eq(r.heard[KEY]["Emil-Rot"], nil); eq(r.heard.x, nil)
  ok(r.morale["Berta-Senf"].open["Emil-Rot"]); eq(r.morale["Berta-Senf"].open.y, nil); eq(r.morale["Emil-Rot"], nil)
  -- caps
  local many = { claims = {}, earned = {}, heard = {}, morale = {}, ended = {} }
  for i = 1, 400 do
    many.claims[i] = cl({ t = t - i, by = "V" .. T.word(i) .. " Opfer", state = i > 390 and "open" or "paid" })
    many.earned[i] = cl({ t = t - i, owner = "V" .. T.word(i) .. " Opfer", state = "paid" })
    many.heard["Ziel-Z" .. T.word(i)] = { ["Berta-Senf"] = { by = "Berta Senf", g = 5, t = t } }
    many.ended[i] = { key = KEY, char = "Cora Klee", t = t - i, g = 5, e = t }
  end
  c.B.Sanitize(many, t)
  eq(#many.claims, c.B.C.CLAIMS_MAX); eq(#many.earned, c.B.C.EARNED_MAX); eq(#many.ended, c.B.C.ENDED_MAX)
  local open, n = 0, 0
  for _, y in ipairs(many.claims) do if y.state == "open" then open = open + 1 end end
  for _ in pairs(many.heard) do n = n + 1 end
  eq(open, 10, "a debt never gives way to what is settled"); eq(n, c.B.C.HEARD_MAX)
  for _, v in ipairs({ 5, "x", false }) do eq(type(c.B.Sanitize(v, t)), "table") end
end)

test("up from 1.10.0, back to it and up again: realm.bounty stays, the old book stays", function()
  local OLD, why = GitBase.Archive(H.DIR, "v1.10.0", "Debt.lua")
  if not OLD then print("  (skipped: " .. tostring(why) .. ")"); return end
  local OLDFILES = {}
  for _, f in ipairs(M.Files()) do OLDFILES[#OLDFILES + 1] = f end
  OLDFILES[#OLDFILES + 1] = "Debt.lua"
  local W = T.welt()
  local o = W.neu("Berta", "Senf", { db = {}, dir = OLD, files = OLDFILES })
  table.insert(o.ns.Feud.Claims(), { key = KEY, by = "Frida Blau", t = time(), g = 10, state = "open", char = "Berta Senf" })
  o.fire("PLAYER_LOGOUT")
  local db = copy(o.env.DeathNoteDB)
  db.realm = { v = 1, beta = true, join = true }
  local b, a = W.neu("Berta", "Senf", { db = db }), W.neu("Anton", "Wurst")
  eq(#b.D.Owed(), 1)
  ok(b.B.Post(KEY, 50)); T.lauf(); T.toetet(a); T.lauf(); eq(#b.D.Owed(), 2)
  b.fire("PLAYER_LOGOUT"); b.n.online = false
  local before = copy(b.env.DeathNoteDB.realm.bounty)
  local z = W.neu("Berta", "Senf", { db = copy(b.env.DeathNoteDB), dir = OLD, files = OLDFILES })
  T.lauf(200)
  eq(#z.D.Owed(), 1, "1.10.0 knows only its own debts"); z.fire("PLAYER_LOGOUT")
  local rb = z.env.DeathNoteDB.realm.bounty
  eq(#rb.claims, #before.claims); eq(rb.claims[1].t, before.claims[1].t); eq(rb.own["Berta Senf"][KEY].g, 50)
  local n = W.neu("Berta", "Senf", { db = copy(z.env.DeathNoteDB) })
  eq(#n.D.Owed(), 2); eq(n.B.OwnList()[1].g, 50); ok(n.D.Pay(n.B.Claims()[1], "hand"))
end)
GitBase.Clean()

test("letters: one letter books guild and realm debts, the oldest first", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf()
  table.insert(b.ns.Feud.Claims(), { key = "Rabe-Schwarz", by = "Anton Wurst", t = time() - 5000, g = 30, state = "open", char = "Berta Senf" })
  T.brief(b, a, 60)
  eq(b.ns.Feud.Claims()[1].state, "paid"); eq(b.B.Claims()[1].state, "open", "30g left are too little")
  T.brief(b, a, 50); eq(b.B.Claims()[1].state, "paid")
end)

test("in one guild: a realm payment sends no P to the guild, neither at once nor in the answer to a hello", function()
  local G = T.D.G
  local b, a, _, _, W = T.drei(50, { b = { guild = G }, a = { guild = G } })
  W.run(90); T.toetet(a); T.lauf()
  local g = { key = "Rabe-Schwarz", by = "Anton Wurst", t = time() - 5000, g = 30, state = "open", char = "Berta Senf" }
  table.insert(b.ns.Feud.Claims(), g)
  ok(b.D.Pay(b.B.Claims()[1], "hand")); ok(b.D.Pay(g, "hand")); W.run(30)
  local p = T.D.msgs(W, "P", b); eq(#p, 1, "the guild debt alone"); ok(p[1].text:find("Rabe", 1, true))
  local out = {}
  b.ns.Guild.DebtExt.answer({}, function(text) out[#out + 1] = text; return true end)
  eq(#out, 1); ok(out[1]:find("Rabe", 1, true))
end)

test("secret values: from the channel, in the events, as arguments: nothing breaks, nothing is stored", function()
  local b, a, c = T.drei(50)
  local S = M.Secret
  local t = time()
  for _, k in ipairs({ "B", "b", "C", "Q", "R", "N" }) do
    eq(a.B.Decode(k, S("f", "table")), nil)
    local f = {}
    for i = 1, #a.B.FIELDS[k] do f[i] = S("x") end
    eq(a.B.Decode(k, f), nil)
    no((a.B.Receive(k, S("name"), {}, {})))
  end
  no((a.B.Has(S("k")))); eq(#a.B.Rows(S("k")), 0); no((a.B.CanPost(S("k"), 5))); no((a.B.CanPost(KEY, S("n", "number"))))
  eq(a.B.Morale(S("n")), "none"); eq(a.B.Incoming(S("n"), 50, "mail"), 0); eq(a.B.Incoming("Berta Senf", S("g", "number"), "mail"), 0)
  eq(a.B.Confirmed(KEY, S("n"), t), nil); eq(a.B.Confirmed(KEY, "Anton Wurst", S("t")), nil)
  a.fire("PARTY_KILL", S("a"), S("b")); a.fire("PARTY_KILL", a.env.UnitGUID("player"), S("b"))
  T.toetet(a); T.lauf()
  a.tradeName, a.tradeSurname, a.theirCopper = S("n"), S("s"), S("g", "number")
  a.fire("TRADE_SHOW"); a.fire("TRADE_ACCEPT_UPDATE", 1, 1); a.fire("UI_INFO_MESSAGE", 1, "Trade complete.")
  a.tradeName, a.tradeSurname = "Berta", "Senf"
  a.fire("TRADE_SHOW"); a.fire("TRADE_ACCEPT_UPDATE", S("x", "number"), S("y", "number")); a.fire("UI_INFO_MESSAGE", 1, S("m"))
  a.fire("UI_INFO_MESSAGE", S("t", "number"), "Trade complete.")
  a.inbox = { { from = S("n"), copper = 500000 }, { from = "Berta Senf", copper = S("g", "number") } }
  T.nimmt(a, 1); T.nimmt(a, 2); a.env.TakeInboxMoney(S("i", "number"))
  b.env.GetMoney = function() return S("m", "number") end; ok(b.B.CanPost(KEY, 60))
  eq(a.B.Earned()[1].state, "open")
  no(M.ContainsSecret(a.env.DeathNoteDB)); no(M.ContainsSecret(b.env.DeathNoteDB))
end)

M.done("test_kopfgeld200_daten")
