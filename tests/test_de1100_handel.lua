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

H.fertig()
