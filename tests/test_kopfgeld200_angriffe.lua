-- Most Wanted, bounty: attacks. Each test says what holds and what stays open.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local T = require("_kopf200")
local M, test, eq, ok, no, KEY = T.M, T.test, T.eq, T.ok, T.no, T.KEY
local B, W1 = "Berta Senf", "Anton Wurst"

-- OPEN on purpose: a real kill by a real character. Held: one payment per bounty, and the poster sees "again".
test("the wanted player lets his own second char kill him: paid once, the second time the poster sees it", function()
  local b = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  T.falsch("Zweit Char", "C", { B, KEY, time(), t0, 0 }, 5)
  local c = b.B.Claims()[1]
  eq(c.state, "open"); no(b.B.Evidence(c).again); eq(b.B.Evidence(c).level, 5); eq(#b.B.Evidence(c).witnesses, 0)
  ok(b.D.Pay(c, "hand"))
  T.falsch("Zweit Char", "C", { B, KEY, time() + 100, t0, 0 }, 5); eq(#b.B.Claims(), 1, "the bounty is over")
  M.Advance(300); ok(b.B.Post(KEY, 50)); M.Advance(100)
  T.falsch("Zweit Char", "C", { B, KEY, time(), b.B.OwnList()[1].t, 0 }, 5)
  eq(#b.B.Claims(), 2); ok(b.B.Evidence(b.B.Claims()[1]).again)
end)

test("a poster who never pays: his word alone is never 'paid', three shooters mark him, he cannot post on", function()
  local b, a, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  T.toetet(a); T.lauf()
  ok(b.B.Pay(b.B.Claims()[1], "hand")); T.lauf(); eq(c.B.Morale(B), "reported")
  T.tage(7.1)
  ok(a.B.ReportUnpaid(a.B.Earned()[1]), "also when he says he paid"); T.lauf()
  eq(c.B.Morale(B), "reported")
  -- (his word "paid" to two others whom he did not pay either)
  T.falsch(B, "Q", { "Emil Rot", KEY, t0 + 10, t0, 1, 50 }); T.falsch(B, "Q", { "Frida Blau", KEY, t0 + 20, t0, 1, 50 })
  T.falsch("Emil Rot", "N", { B, KEY, t0 + 10, t0 }); T.falsch("Frida Blau", "N", { B, KEY, t0 + 20, t0 })
  eq(c.B.Morale(B), "unpaid")
  -- his next bounty is seen with the mark and does not count in the sum
  T.wanted(c, KEY, 12); T.falsch(B, "B", { KEY, 500, time() })
  eq(c.B.Rows(KEY)[1].morale, "unpaid"); eq((c.B.Total(KEY)), 0)
end)

test("a claimed kill that never was: a claim, never a payment; the poster sees no witness and declines", function()
  local b, _, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  b.ns.RealmHonor = { Witnesses = function(k, s, t) if s == W1 then return { { key = "Cora-Klee", name = "Cora Klee" } } end return {} end }
  T.falsch("Luegen Baron", "C", { B, KEY, t0 + 1, t0, 0 }); M.Advance(50)
  T.falsch(W1, "C", { B, KEY, time(), t0, 1434 })
  local w, l = b.B.Claims()[1], b.B.Claims()[2]
  eq(l.state, "open", "the liar names the earlier time"); eq(#b.B.Evidence(l).witnesses, 0); eq(b.B.Evidence(w).witnesses[1], "Cora Klee")
  eq(l.how, nil); eq(T.zahl(b, "DEBT_PAID"), 0)
  -- he says himself that he was paid: still no payment, the bounty stands
  T.falsch("Luegen Baron", "R", { B, KEY, t0 + 1, t0, 50, "h" }); eq(l.state, "open"); ok(b.B.Has(KEY))
  ok(b.B.Decide(l, "declined")); eq(w.state, "open"); eq((select(2, b.D.Owed())), 50)
  -- his own word "received" makes no confirmed payment for the others
  T.falsch("Luegen Baron", "R", { B, KEY, t0 + 1, t0, 50, "h" })
  eq(c.B.Confirmed(KEY, "Luegen Baron", t0 + 1), nil); eq(T.zahl(c, "REALM_CLAIM_SETTLED"), 0)
end)

test("one envious player: no mark, however often he says it", function()
  local b, _, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  T.tage(7.2)
  for i = 1, 20 do T.falsch("Emil Rot", "N", { B, KEY, t0 + 70 * i, t0 }) end
  eq(c.B.Morale(B), "none"); local _, n = c.B.Morale(B); eq(n, 0, "not even a hint")
end)

-- OPEN on purpose: three characters who agree are believed when the poster said "paid" to each of them. Held: nobody the
-- poster never named (hunt fehler 09), only about a bounty that stood, from day 7 on, gone once the sum of voices sinks.
test("three shooters in league blacken a poster: only when he himself said that he paid each of them", function()
  local b, _, c = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  T.tage(7.2)
  for i, n in ipairs({ "Emil Rot", "Frida Blau", "Gerd Gelb" }) do
    T.falsch(n, "N", { B, KEY, t0 + i, t0 }, 10)
    T.falsch(n, "N", { "Hans Grau", KEY, t0 + i, t0 }, 10)
  end
  eq(T.gruende(c, "N.level"), 3); eq(c.B.Morale(B), "none"); eq(c.B.Morale("Hans Grau"), "none")
  T.falsch("Emil Rot", "N", { B, KEY, t0 + 1, t0 }); eq(T.gruende(c, "N.level"), 4); eq(c.R.Muted("Emil Rot"), "level", "50 levels in a moment")
  for i, n in ipairs({ "Hilde Grau", "Ida Braun", "Jan Weiss" }) do T.falsch(n, "N", { B, KEY, t0 + i, t0 }) end
  eq(T.gruende(c, "N.unproven"), 3); eq(c.B.Morale(B), "none")
  for i, n in ipairs({ "Hilde Grau", "Ida Braun", "Jan Weiss" }) do
    T.falsch(B, "Q", { n, KEY, t0 + i, t0, 0, 50 }); T.falsch(n, "N", { B, KEY, t0 + i, t0 })
  end
  eq(c.B.Morale(B), "none", "the receipt his client sends by itself is no proof")
  for i, n in ipairs({ "Hilde Grau", "Ida Braun", "Jan Weiss" }) do
    T.falsch(B, "Q", { n, KEY, t0 + i, t0, 1, 50 }); T.falsch(n, "N", { B, KEY, t0 + i, t0 })
  end
  eq(c.B.Morale(B), "unpaid")
  T.tage(31); eq(c.B.Morale(B), "none", "runs out")
end)

test("a bounty on somebody who is not most wanted: never shown, never counted", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  T.falsch(B, "B", { "Ganz-Unschuldig", 99999, time() })
  no(c.B.Has("Ganz-Unschuldig")); eq(#c.B.Rows("Ganz-Unschuldig"), 0); eq(#c.R.List({ bounty = true }), 0)
end)

test("giant sums and broken fields are nothing", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  for _, f in ipairs({ { KEY, "1e9", t }, { KEY, 1000000, t }, { KEY, -5, t }, { KEY, "0x10", t }, { KEY, 5.5, t }, { KEY, "inf", t },
    { KEY, "nan", t }, { KEY, 50, ("9"):rep(40) }, { KEY, 50 }, { KEY, 50, t, 1 }, { "", 50, t }, { "Taeter", 50, t },
    { "|cffff0000Taeter-Lamm", 50, t }, { "Taeter-Lamm-Forever", 50, t }, { ("X"):rep(200) .. "-Y", 50, t }, { "taeter-lamm", 50, t } }) do
    T.falsch(B, "B", f)
  end
  T.falsch(B, "Q", { W1, KEY, t, t, 4, 50 }); T.falsch(B, "R", { W1, KEY, t, t, 50, "x" }); T.falsch(B, "C", { "Berta", KEY, t, t, 0 })
  eq(next(c.env.DeathNoteDB.realm.bounty.heard), nil); eq(next(c.env.DeathNoteDB.realm.bounty.morale), nil)
end)

test("old messages again: a bounty, a claim, a receipt, a confirmation change nothing", function()
  local b, a, c, net = T.drei(50)
  T.toetet(a); T.lauf(); T.brief(b, a, 50); T.lauf(); T.nimmt(a); T.lauf()
  local alt = {}
  for _, m in ipairs(net.sent) do alt[#alt + 1] = m end
  M.Advance(1000)
  for _, m in ipairs(alt) do net.put(m) end
  net.deliver()
  for _, x in ipairs({ a, b, c }) do no(x.B.Has(KEY)); eq(T.zahl(x, "REALM_CLAIM_SETTLED"), 1) end
  eq(#b.B.Claims(), 1); eq(b.B.Claims()[1].state, "paid"); eq(a.B.Earned()[1].state, "paid"); eq(T.zahl(b, "DEBT_PAID"), 1)
  eq((select(2, c.B.Morale(B))), 1)
end)

test("a flood of claims at one poster: capped per bounty, one debt, the stock's claims untouched", function()
  local b = T.drei(50)
  local t0 = b.B.OwnList()[1].t
  local alt = { key = KEY, by = "Frida Blau", t = time(), g = 10, state = "open", char = B }
  table.insert(b.ns.Feud.Claims(), alt)
  M.Advance(300)
  for i = 1, 200 do T.falsch("F" .. T.word(i) .. " Flut", "C", { B, KEY, time(), t0, 0 }) end
  for i = 1, 50 do T.falsch("Emil Rot", "C", { B, KEY, t0 + i, t0, 0 }) end
  eq(#b.B.Claims(), b.B.C.CLAIMS_PER_BOUNTY); eq(T.zahl(b, "REALM_CLAIM_NEW"), b.B.C.CLAIMS_PER_BOUNTY)
  eq(#b.D.Owed(), 2); eq(#b.ns.Feud.Claims(), 1); eq(b.ns.Feud.Claims()[1], alt)
  -- one shooter sends the same claim for ever: one claim, answers with a brake
  local n = #T.net.of("Q", B)
  for _ = 1, 30 do T.falsch("Faab Flut", "C", { B, KEY, time(), t0, 0 }) end
  ok(#T.net.of("Q", B) - n <= 1)
end)

test("a flood of posters: per target and in all capped, the lowest gives way to more gold, never for the same or less", function()
  local W = T.welt(); local c = W.neu("Cora", "Klee")
  local t = time()
  T.falsch(B, "B", { KEY, 50, t })
  for i = 1, 40 do T.falsch("F" .. T.word(i) .. " Flut", "B", { KEY, 99999, t }) end
  eq(#c.B.Rows(KEY), c.B.C.PER_TARGET)
  for i = 1, 10 do eq(c.B.Rows(KEY)[i].by, "F" .. T.word(i) .. " Flut", "who came first stays") end
  for i = 1, 500 do T.falsch("G" .. T.word(i) .. " Flut", "B", { "Ziel-Z" .. T.word(i), 5, t }) end
  local n = 0
  for _, l in pairs(c.env.DeathNoteDB.realm.bounty.heard) do for _ in pairs(l) do n = n + 1 end end
  ok(n <= c.B.C.HEARD_MAX, n); eq(#c.B.Rows(KEY), c.B.C.PER_TARGET)
end)

M.done("test_kopfgeld200_angriffe")
