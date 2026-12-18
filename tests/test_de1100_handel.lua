-- 1.10.0 debts, fix N1 (P1): the gold of a trade is held from the acceptance on; after TRADE_CLOSED the client may say 0
-- and nothing is read any more. Both orders (the client's "complete" before and after TRADE_CLOSED), TRADE_CLOSED twice,
-- and gold taken out before the acceptance (then nothing is booked). All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_de1100")
local H, M = D.H, D.M

local function handel(b, gold, opts)
  b.tradeName, b.tradeSurname = "Anton", "Wurst"
  b.fire("TRADE_SHOW")
  b.tradeCopper = gold * 10000; b.fire("TRADE_MONEY_CHANGED")
  if opts.raus then b.tradeCopper = 0; b.fire("TRADE_MONEY_CHANGED") end
  b.fire("TRADE_ACCEPT_UPDATE", 1, 1)
  if opts.vorher then b.fire("UI_INFO_MESSAGE", 0, "Trade complete.") end
  b.tradeCopper = 0          -- the window is gone: the client says 0
  b.fire("TRADE_CLOSED")
  if opts.zweimal then b.fire("TRADE_CLOSED") end
  if not opts.vorher then b.fire("UI_INFO_MESSAGE", 0, "Trade complete.") end
end

for _, f in ipairs({ { "Meldung nach TRADE_CLOSED", {} }, { "Meldung vor TRADE_CLOSED", { vorher = true } },
  { "TRADE_CLOSED zweimal", { zweimal = true } }, { "Meldung vor, TRADE_CLOSED zweimal", { vorher = true, zweimal = true } } }) do
  H.lauf("(1) " .. f[1] .. ": gebucht im Handel, einmal", function()
    local W = D.welt()
    local a, b = D.drei(W, 50)
    local cl = D.claims(b)[1]
    handel(b, 50, f[2])
    H.erwartet("gebucht", cl.state == "paid" and cl.how == "trade", cl.state)
    H.erwartet("einmal", D.count(b, "DEBT_PAID") == 1, D.count(b, "DEBT_PAID"))
  end)
end

H.lauf("(2) Gold vor dem Annehmen wieder herausgenommen: nichts gebucht", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local cl = D.claims(b)[1]
  handel(b, 50, { raus = true })
  H.erwartet("offen", cl.state == "open", cl.state)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(3) N4: /dn probe schreibt probe.debt (gebucht im Handel, Teile des Clients)", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  handel(b, 50, {})
  b.ns.Probe.Run(false)
  local p = b.env.DeathNoteDB.probe and b.env.DeathNoteDB.probe.debt
  H.erwartet("probe.debt da", type(p) == "table", type(p))
  H.erwartet("Buchung im Handel gezaehlt", p and (p["book.trade"] or 0) >= 1 and (p["trade.done"] or 0) >= 1, p and p["book.trade"])
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(4) N6 (P3): Post an den Namen mit doppelten Leerzeichen oder dem eigenen Realm: gebucht; fremder Realm nicht", function()
  for _, to in ipairs({ "  Anton   Wurst ", "Anton Wurst-Forever" }) do
    local W = D.welt()
    local a, b = D.drei(W, 50)
    local cl = D.claims(b)[1]
    b.mailCopper = 50 * 10000
    b.ns.Debt.OnSendMail(to); b.fire("MAIL_SEND_SUCCESS")
    H.erwartet("gebucht: '" .. to .. "'", cl.state == "paid" and cl.how == "mail", cl.state)
  end
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local cl = D.claims(b)[1]
  b.mailCopper = 50 * 10000
  b.ns.Debt.OnSendMail("Anton Wurst-Fremdrealm"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("fremder Realm: nichts", cl.state == "open")
end)

H.lauf("(5) N6 (P4): ein vorbereiteter Brief gilt nur fuer den naechsten Brief", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local Dt = b.ns.Debt
  Dt.Prepared(D.claims(b)[1])
  b.mailCopper = 10 * 10000
  Dt.OnSendMail("Dora Dill"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("nach einem Brief an jemand anderen: nichts mehr vorbereitet", Dt.mail.prep == nil)
end)

H.lauf("(6) L11: Flut-Deckel fuer P (IN_MAX je Absender und Minute)", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  local t = D.claims(b)[1].t
  local text = c.ns.Guild.Proto.EncodePaid(D.KEY, "Berta Senf", t, "Anton Wurst", 50, "hand")
  for _ = 1, c.ns.Debt.IN_MAX + 2 do H.gilde(c, text, "Berta Senf-Forever") end
  local s = c.ns.Debt.Session()
  H.erwartet("ueber dem Deckel verworfen", (s["drop.flood"] or 0) == 2, s["drop.flood"])
  H.erwartet("eine Quittung", #D.heard(c) == 1)
end)

H.lauf("(7) L11: Deckel der gehoerten Quittungen beim Laden (HEARD_MAX)", function()
  local W = D.welt()
  local heard = {}
  for i = 1, 110 do
    heard[i] = { key = D.KEY, by = "Berta Senf", to = "Anton Wurst", t = time() - i * 60, g = 5, how = "hand" }
  end
  local c = W.client("Cora", "Klee", D.G, { db = { debts = { heard = heard } } })
  c.login(); W.run(5)
  H.erwartet("hoechstens HEARD_MAX, die neuesten", #c.env.DeathNoteDB.debts.heard == c.ns.Debt.HEARD_MAX
    and c.env.DeathNoteDB.debts.heard[1].t == heard[1].t, #c.env.DeathNoteDB.debts.heard)
end)

H.lauf("(8) L11: Antwort auf ein Hallo: eigene Zahlungen nur ANSWER_DAYS Tage, hoechstens ANSWER_MAX", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G)
  b.login(); W.run(30)
  local me = "Berta Senf"
  local cs = b.env.DeathNoteDB.claims or {}
  b.env.DeathNoteDB.claims = cs
  for i = 1, 8 do
    cs[#cs + 1] = { key = D.KEY, by = "Anton Wurst", t = time() - i * 3600, g = 10, char = me, state = "paid",
      how = "hand", pa = time() - (i == 1 and 8 * 86400 or i * 60) }
  end
  local sent = {}
  b.ns.Guild.DebtExt.answer({}, function(text) sent[#sent + 1] = text; return true end)
  H.erwartet("hoechstens ANSWER_MAX", #sent == b.ns.Debt.ANSWER_MAX, #sent)
  local old = false
  for _, x in ipairs(sent) do if x:find("\t" .. tostring(cs[1].t) .. "\t", 1, true) then old = true end end
  H.erwartet("die Zahlung von vor 8 Tagen nicht", not old)
end)

H.lauf("(9) L11: Deckel der Auslober je gehoertem Kill beim Laden (OW_MAX)", function()
  local W = D.welt()
  local ow = {}
  for i = 1, 12 do ow[i] = "Name" .. i .. " Wurst" end
  local db = { payday = { heard = { { key = D.KEY, by = "Anton Wurst", t = time() - 60, g = 50, owner = ow[1], n = 12, ow = ow } } } }
  local c = W.client("Cora", "Klee", D.G, { db = db })
  c.login(); W.run(5)
  local e = c.env.DeathNoteDB.payday.heard[1]
  H.erwartet("hoechstens OW_MAX", e and #e.ow == c.ns.Payday.OW_MAX, e and #e.ow)
end)

H.lauf("(10) JN1/JN8: annehmen, zuruecknehmen, aendern, wieder annehmen", function()
  local function weg(steps)
    local W = D.welt()
    local a, b = D.drei(W, 50)
    local cl = D.claims(b)[1]
    b.tradeName, b.tradeSurname = "Anton", "Wurst"
    b.fire("TRADE_SHOW")
    b.tradeCopper = 50 * 10000; b.fire("TRADE_MONEY_CHANGED")
    b.fire("TRADE_ACCEPT_UPDATE", 1, 1)
    steps(b)
    b.tradeCopper = 0; b.fire("TRADE_MONEY_CHANGED")
    b.fire("TRADE_CLOSED")
    b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
    return cl
  end
  local cl = weg(function(b) b.fire("TRADE_ACCEPT_UPDATE", 0, 0) end)
  H.erwartet("zurueckgenommen, Gold unveraendert, Fenster geraeumt: gebucht", cl.state == "paid", cl.state)
  cl = weg(function(b) b.fire("TRADE_ACCEPT_UPDATE", 1, 0); b.tradeCopper = 20 * 10000; b.fire("TRADE_MONEY_CHANGED") end)
  H.erwartet("zurueckgenommen, auf 20g geaendert, nicht wieder angenommen: nichts", cl.state == "open", cl.state)
  cl = weg(function(b) b.fire("TRADE_ACCEPT_UPDATE", 0, 1); b.tradeCopper = 60 * 10000; b.fire("TRADE_MONEY_CHANGED")
    b.fire("TRADE_ACCEPT_UPDATE", 1, 1) end)
  H.erwartet("auf 60g geaendert und wieder angenommen: gebucht", cl.state == "paid", cl.state)
  cl = weg(function(b) b.fire("TRADE_ACCEPT_UPDATE", 1, 0); b.tradeCopper = 20 * 10000; b.fire("TRADE_MONEY_CHANGED")
    b.fire("TRADE_ACCEPT_UPDATE", 1, 1) end)
  H.erwartet("auf 20g geaendert und wieder angenommen: zu wenig, nichts", cl.state == "open", cl.state)
  cl = weg(function(b) b.fire("TRADE_MONEY_CHANGED") end)
  H.erwartet("nach beiden Annahmen Gold-Ereignis ohne Aenderung: gebucht", cl.state == "paid", cl.state)
end)

H.fertig()
