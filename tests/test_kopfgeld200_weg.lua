-- Most Wanted, bounty: the whole way with three clients: poster, shooter, onlooker.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local T = require("_kopf200")
local M, test, eq, ok, no, KEY = T.M, T.test, T.eq, T.ok, T.no, T.KEY

test("post, see, kill, claim, receipt, letter, gold taken, confirmed", function()
  local b, a, c = T.drei(50)
  for _, x in ipairs({ a, b, c }) do
    ok(x.B.Has(KEY)); eq((x.B.Total(KEY)), 50); eq(x.B.Rows(KEY)[1].by, "Berta Senf"); eq(x.B.Rows(KEY)[1].morale, "none")
  end
  ok(b.B.Rows(KEY)[1].mine); no(a.B.Rows(KEY)[1].own)
  local left = c.B.Rows(KEY)[1].left
  ok(left > 7 * T.DAY - 10 and left <= 7 * T.DAY)
  eq(#c.R.List({ bounty = true }), 1, "the list's filter asks Has")

  T.toetet(a)
  eq(a.B.Earned()[1].state, "sent"); eq(T.letztes(a, "REALM_EARNED_CHANGED")[3], nil)
  T.lauf()
  eq(a.B.Earned()[1].state, "open")
  eq(#b.B.Claims(), 1); eq(T.zahl(b, "REALM_CLAIM_NEW"), 1); eq(T.zahl(b, "CLAIM_NEW"), 0, "no notice of the stock")
  local cl = b.B.Claims()[1]
  eq(cl.by, "Anton Wurst"); eq(cl.g, 50); eq(cl.state, "open"); eq(cl.via, "realm"); eq(cl.map, 1434)
  local list, sum, people = b.D.Owed()
  eq(#list, 1); eq(sum, 50); eq(people, 1); eq(b.D.OwedTo("Anton Wurst")[1], cl)
  eq(#c.B.Claims(), 0, "the claim is nobody else's business")
  eq(b.B.Morale("Berta Senf"), "open"); eq(a.B.Morale("Berta Senf"), "open"); eq(c.B.Morale("Berta Senf"), "none")

  T.brief(b, a, 50); T.lauf()
  eq(cl.state, "paid"); eq(cl.how, "mail"); eq(cl.conf, nil); eq(#b.D.Owed(), 0)
  eq(T.zahl(b, "DEBT_PAID"), 1); eq(T.zahl(b, "DEBT_MAIL"), 1)
  eq(a.B.Earned()[1].state, "reported", "the poster's word alone")
  eq(a.B.Morale("Berta Senf"), "reported"); eq(b.B.Morale("Berta Senf"), "reported"); eq(c.B.Morale("Berta Senf"), "reported")
  no(c.B.Has(KEY), "over for everybody"); no(a.B.Has(KEY)); no(b.B.Has(KEY)); eq(#b.B.OwnList(), 0)
  eq(T.zahl(c, "REALM_CLAIM_SETTLED"), 0); eq(c.B.Confirmed(KEY, "Anton Wurst", cl.t), nil)

  T.nimmt(a); T.lauf()
  local x = a.B.Earned()[1]
  eq(x.state, "paid"); eq(x.how, "mail"); ok(cl.conf)
  for _, y in ipairs({ a, b, c }) do
    eq(T.zahl(y, "REALM_CLAIM_SETTLED"), 1, y.full)
    local i = T.letztes(y, "REALM_CLAIM_SETTLED")[2]
    eq(i.key, KEY); eq(i.shooter, "Anton Wurst"); eq(i.owner, "Berta Senf"); eq(i.confirmed, true); eq(i.t, cl.t)
    eq(y.B.Confirmed(KEY, "Anton Wurst", cl.t), "Berta Senf"); eq(y.B.Confirmed(KEY, "Anton Wurst", cl.t + 500), nil)
    local mo, n = y.B.Morale("Berta Senf"); eq(mo, "paid"); eq(n, 1)
  end
  eq(T.zahl(a, "DEBT_RECEIVED"), 1)
  T.nimmt(a); T.lauf(20); T.nimmt(a)
  eq(T.zahl(a, "DEBT_RECEIVED"), 1, "never twice")
end)

test("a trade: booked by the poster, recognised by the shooter", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf()
  b.tradeName, b.tradeSurname, a.tradeName, a.tradeSurname = "Anton", "Wurst", "Berta", "Senf"
  b.tradeCopper, a.theirCopper = 500000, 500000
  for _, x in ipairs({ b, a }) do
    x.fire("TRADE_SHOW"); x.fire("TRADE_MONEY_CHANGED"); x.fire("TRADE_ACCEPT_UPDATE", 1, 0); x.fire("TRADE_ACCEPT_UPDATE", 1, 1)
  end
  a.theirCopper = 0; a.fire("TRADE_MONEY_CHANGED")   -- the window is emptied before it closes
  b.fire("UI_INFO_MESSAGE", 1, "Trade complete."); a.fire("UI_INFO_MESSAGE", 1, "Trade complete.")
  T.lauf()
  eq(b.B.Claims()[1].state, "paid"); eq(b.B.Claims()[1].how, "trade"); ok(b.B.Claims()[1].conf)
  eq(a.B.Earned()[1].state, "paid"); eq(a.B.Earned()[1].how, "trade")
  eq(T.zahl(a, "REALM_CLAIM_SETTLED"), 1); eq(T.zahl(b, "REALM_CLAIM_SETTLED"), 1)
end)

test("the shooter's word alone proves nothing, not even in his own book", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf(); ok(a.B.ConfirmReceived(a.B.Earned()[1])); T.lauf()
  eq(T.zahl(a, "REALM_CLAIM_SETTLED"), 0); eq(a.B.Confirmed(KEY, "Anton Wurst", a.B.Earned()[1].t), nil)
  ok(b.B.Pay(b.B.Claims()[1], "hand")); T.lauf(); eq(T.zahl(a, "REALM_CLAIM_SETTLED"), 1)
end)

test("a cancelled trade, too little gold and gold of somebody else confirm nothing", function()
  local _, a = T.drei(50)
  T.toetet(a); T.lauf()
  a.tradeName, a.tradeSurname, a.theirCopper = "Berta", "Senf", 500000
  a.fire("TRADE_SHOW"); a.fire("TRADE_ACCEPT_UPDATE", 1, 0); a.fire("UI_INFO_MESSAGE", 1, "Trade complete.")
  a.theirCopper = 490000
  a.fire("TRADE_SHOW"); a.fire("TRADE_ACCEPT_UPDATE", 1, 1); a.fire("UI_INFO_MESSAGE", 1, "Trade complete.")
  a.tradeName, a.theirCopper = "Bertina", 500000
  a.fire("TRADE_SHOW"); a.fire("TRADE_ACCEPT_UPDATE", 1, 1); a.fire("UI_INFO_MESSAGE", 1, "Trade complete.")
  a.inbox = { { from = "Berta", copper = 500000 }, { from = "Berta Senf", copper = 499999 } }
  T.nimmt(a, 1); T.nimmt(a, 2); T.nimmt(a, 3)
  eq(a.B.Earned()[1].state, "open")
end)

test("not paid: from day 7 on, a note only from three shooters on, gone after the payment", function()
  local b, a, c, net, W = T.drei(50)
  local e, f = W.neu("Emil", "Rot"), W.neu("Frida", "Blau")
  b.B.Round(); T.lauf()
  local shooters = { a, e, f }
  for _, x in ipairs(shooters) do T.toetet(x); T.lauf(70) end
  eq(#b.B.Claims(), 3)
  local x = a.B.Earned()[1]
  local r, why = a.B.ReportUnpaid(x); no(r); eq(why, "early")
  T.tage(6.9); r, why = a.B.ReportUnpaid(x); eq(why, "early")
  T.tage(0.2)
  -- the later ones were told "somebody was first": they have nothing to report
  r, why = e.B.ReportUnpaid(e.B.Earned()[1]); no(r); eq(why, "state")
  -- (the others count it only after the poster said "paid" to him: hunt fehler 09)
  ok(b.B.Pay(b.B.Claims()[3], "hand")); T.lauf(); ok(a.B.ReportUnpaid(x)); T.lauf()
  r, why = a.B.ReportUnpaid(x); eq(why, "said")
  eq(c.B.Morale("Berta Senf"), "reported", "one complaint is heard but not shown"); ok(b.B.Claims()[3].un)
  -- the first one is declined, the next moves up, and so on: three shooters without gold
  ok(b.B.Decide(b.B.Claims()[3], "declined")); T.lauf(); eq(e.B.Earned()[1].state, "open")
  ok(b.B.Pay(b.B.Claims()[2], "hand")); T.lauf(); ok(e.B.ReportUnpaid(e.B.Earned()[1])); T.lauf(); eq(c.B.Morale("Berta Senf"), "reported")
  ok(b.B.Decide(b.B.Claims()[2], "declined")); T.lauf(); eq(f.B.Earned()[1].state, "open")
  ok(b.B.Pay(b.B.Claims()[1], "hand")); T.lauf(); ok(f.B.ReportUnpaid(f.B.Earned()[1])); T.lauf()
  local mo, n = c.B.Morale("Berta Senf"); eq(mo, "unpaid"); eq(n, 3)
  -- paid after all: this shooter's word is gone, the note with it
  ok(f.B.ConfirmReceived(f.B.Earned()[1])); T.lauf()
  eq(c.B.Morale("Berta Senf"), "paid")
end)

test("the poster's reminders: day 1 and day 3, once each, only an event", function()
  local b, a = T.drei(50)
  T.toetet(a); T.lauf()
  b.B.Round(); eq(T.zahl(b, "REALM_REMIND"), 0)
  T.tage(1); b.B.Round(); b.B.Round(); eq(T.zahl(b, "REALM_REMIND"), 1); eq(T.letztes(b, "REALM_REMIND")[3], 1)
  T.tage(1); b.B.Round(); eq(T.zahl(b, "REALM_REMIND"), 1)
  T.tage(1); b.B.Round(); b.B.Round(); eq(T.zahl(b, "REALM_REMIND"), 2); eq(T.letztes(b, "REALM_REMIND")[3], 3)
  T.tage(1); b.B.Round(); eq(T.zahl(b, "REALM_REMIND"), 2); eq(T.zahl(a, "REALM_REMIND"), 0)
  eq(#b.D.Remind(), 0, "the daily line of the stock leaves realm debts out")
end)

test("poster offline at the kill: the claim goes again when he is heard; a refused whisper takes the channel", function()
  local b, a, _, net = T.drei(50)
  b.n.online = false
  T.toetet(a); T.lauf()
  eq(a.B.Earned()[1].state, "sent")
  b.n.online = true; a.n.refuse = true
  T.lauf(700); b.B.Round(); T.lauf()
  eq(#b.B.Claims(), 1); eq(a.B.Earned()[1].state, "open")
  local l = net.of("C"); eq(#l, 2); eq(l[1].to, "Berta Senf"); eq(l[2].to, nil)
end)

test("posted on one char, paid on another: the receipt waits for the first", function()
  local b, a, _, net, W = T.drei(50)
  T.toetet(a); T.lauf()
  b.fire("PLAYER_LOGOUT"); b.n.online = false
  local db = b.env.DeathNoteDB
  local b2 = W.neu("Bertine", "Senf", { db = db })
  local n = #net.of("Q")
  ok(b2.D.Pay(b2.B.Claims()[1], "hand")); T.lauf()
  eq(#net.of("Q"), n); eq(a.B.Earned()[1].state, "open")
  b2.n.online = false
  local b3 = W.neu("Berta", "Senf", { db = b2.env.DeathNoteDB })
  b3.B.Round(); T.lauf()
  eq(a.B.Earned()[1].state, "reported")
end)

test("the public interface: BOUNTY_PAID once on each side, source realm", function()
  local b, a, c = T.drei(50)
  local got = {}
  for _, x in ipairs({ b, a, c }) do
    x.env.RevengeBookAPI.RegisterCallback("Test", "BOUNTY_PAID", function(_, i) got[#got + 1] = { x, i } end)
  end
  T.toetet(a); T.lauf(); T.brief(b, a, 50); T.lauf(); T.nimmt(a); T.lauf()
  eq(#got, 2)
  eq(got[1][1], b); eq(got[1][2].source, "realm"); eq(got[1][2].avenger, "Anton Wurst"); eq(got[1][2].payer, "Berta Senf")
  eq(got[2][1], a); eq(got[2][2].source, "realm"); eq(got[2][2].gold, 50); eq(got[2][2].way, "mail")
end)

M.done("test_kopfgeld200_weg")
