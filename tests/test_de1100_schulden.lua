-- 1.10.0 debts: booking a payment (by hand, mail, trade), the receipt P to the shooter, the guild and friends, forged
-- receipts refused, the reminder once a day, the answer to a hello, paying habits. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_de1100")
local H, M, KEY = D.H, D.M, D.KEY

H.lauf("(1) Draht: P hin und zurueck, kaputte Felder fallen", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", D.G)
  a.login()
  local P = a.ns.Guild.Proto
  local t = time()
  local s = P.EncodePaid(KEY, "Berta Senf", t, "Anton Wurst", 50, "mail")
  H.erwartet("P gebaut", type(s) == "string" and s:find("^1\tP\t") ~= nil, s)
  local m = P.Decode(s, t, {})
  H.erwartet("P gelesen", m and m.kind == "P" and m.key == KEY and m.by == "Berta Senf" and m.shooter == "Anton Wurst"
    and m.g == 50 and m.how == "mail" and m.t == t)
  H.erwartet("Betrag 0 oder zu gross: nicht gebaut", P.EncodePaid(KEY, "B", t, "A", 0, "hand") == nil
    and P.EncodePaid(KEY, "B", t, "A", 100000, "hand") == nil and P.EncodePaid(KEY, "B", t, "A", 5, "luft") == nil)
  local bad = { "1\tP\t" .. KEY .. "\tB\t" .. t .. "\tA\t0\th", "1\tP\t" .. KEY .. "\tB\t" .. t .. "\tA\t5\tx",
    "1\tP\t" .. KEY .. "\tB\t" .. (t + 9999) .. "\tA\t5\th", "1\tP\t" .. KEY .. "\tB\t" .. t .. "\tA\t5" }
  local n = 0
  for _, b in ipairs(bad) do if P.Decode(b, t, {}) == nil then n = n + 1 end end
  H.erwartet("vier kaputte P verworfen", n == 4, n)
end)

H.lauf("(2) Von Hand: eine Funktion, DEBT_PAID, P an die Gilde, Schuetze bucht bezahlt mit Weg", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  local cl = D.claims(b)[1]
  H.erwartet("Vorbedingung: Anspruch offen", cl and cl.state == "open")
  H.erwartet("Schulden: eine, 50g, ein Gläubiger", (function() local l, s, p = b.ns.Debt.Owed(); return #l == 1 and s == 50 and p == 1 end)())
  H.erwartet("Pay von Hand", b.ns.Claim.Pay(cl, "hand") == true)
  W.run(10)
  H.erwartet("Anspruch bezahlt, Weg und Zeit", cl.state == "paid" and cl.how == "hand" and type(cl.pa) == "number")
  H.erwartet("DEBT_PAID einmal mit Weg", D.count(b, "DEBT_PAID") == 1 and b.events[#b.events][1] ~= nil)
  H.erwartet("ein P von Berta", #D.msgs(W, "P", b) == 1, #D.msgs(W, "P", b))
  local x = D.earned(a)[1] or {}
  H.erwartet("Anton: bezahlt, Weg hand", x.state == "paid" and x.how == "hand", tostring(x.state) .. " " .. tostring(x.how))
  H.erwartet("Anton: DEBT_RECEIVED einmal", D.count(a, "DEBT_RECEIVED") == 1, D.count(a, "DEBT_RECEIVED"))
  H.erwartet("Cora: Quittung gehoert, DEBT_HEARD", #D.heard(c) == 1 and D.count(c, "DEBT_HEARD") == 1
    and D.heard(c)[1].by == "Berta Senf" and D.heard(c)[1].to == "Anton Wurst" and D.heard(c)[1].g == 50, #D.heard(c))
  local mo = c.ns.Debt.Morale("Berta Senf")
  H.erwartet("Cora: Zahlungsmoral Berta 1 ausgezahlt, 50g, nichts offen", mo.n == 1 and mo.g == 50 and mo.open == 0)
  local hist = c.ns.Payday.History()
  H.erwartet("Cora: Kassiert zeigt bezahlt", hist[1] and hist[1].paid ~= nil and hist[1].parts[1].state == "paid")
  local own = b.ns.Debt.OwnTally()
  H.erwartet("Berta: eigene Bilanz 1 ausgezahlt, 50g", own.n == 1 and own.g == 50 and own.open == 0)
  -- N5: the chronicle line "cashed" of this kill says paid; no second line
  local ring = c.env.DeathNoteDB.glog and c.env.DeathNoteDB.glog.ring
  local gl = c.ns.GuildLog
  local cashed = {}
  for _, e in ipairs(type(ring) == "table" and ring or {}) do if e.k == "cashed" then cashed[#cashed + 1] = e end end
  if #cashed == 0 and gl and gl.DB then
    for _, e in ipairs(gl.DB().ring or {}) do if e.k == "cashed" then cashed[#cashed + 1] = e end end
  end
  H.erwartet("Chronik: eine Zeile kassiert, bezahlt", #cashed == 1 and cashed[1].paid == true, #cashed)
  H.erwartet("Chronik-Satz sagt bezahlt", cashed[1] and gl.Sentence(cashed[1]):find(c.ns.L.CLAIM_PAID, 1, true) ~= nil,
    cashed[1] and gl.Sentence(cashed[1]))
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(3) Rueckgaengig: Wieder offen loescht Weg und Zeit, erneut bezahlt geht", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local cl = D.claims(b)[1]
  b.ns.Claim.Pay(cl, "mail"); W.run(10)
  H.erwartet("bezahlt per Post", cl.how == "mail")
  H.erwartet("wieder offen", b.ns.Feud.SetClaim(cl, "open") == true and cl.how == nil and cl.pa == nil)
  W.run(10)
  H.erwartet("Anton: wieder offen, Weg weg", (D.earned(a)[1] or {}).state == "open" and D.earned(a)[1].how == nil)
  H.erwartet("erneut von Hand", b.ns.Claim.Pay(cl, "hand") == true and cl.how == "hand")
  W.run(10)
  H.erwartet("Anton: wieder bezahlt mit Weg hand", (D.earned(a)[1] or {}).how == "hand")
end)

H.lauf("(4) Faelschung: P eines anderen als des Ausrufers, P im fremden Namen, P zu unbekanntem Kill", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  local t = (D.claims(b)[1] or {}).t or time()
  local P = c.ns.Guild.Proto
  local d0a, d0c = D.drops(a), D.drops(c)
  -- Dora (no poster) says she paid Anton
  H.gilde(a, P.EncodePaid(KEY, "Dora Dill", t, "Anton Wurst", 50, "hand"), "Dora Dill-Forever")
  H.gilde(c, P.EncodePaid(KEY, "Dora Dill", t, "Anton Wurst", 50, "hand"), "Dora Dill-Forever")
  H.erwartet("Anton: nicht bezahlt", (D.earned(a)[1] or {}).state == "open")
  H.erwartet("Cora: keine Quittung", #D.heard(c) == 0)
  -- Dora sends in Berta's name
  H.gilde(a, P.EncodePaid(KEY, "Berta Senf", t, "Anton Wurst", 50, "hand"), "Dora Dill-Forever")
  H.gilde(c, P.EncodePaid(KEY, "Berta Senf", t, "Anton Wurst", 50, "hand"), "Dora Dill-Forever")
  H.erwartet("im fremden Namen: verworfen", (D.earned(a)[1] or {}).state == "open" and #D.heard(c) == 0
    and D.drops(a) > d0a and D.drops(c) > d0c)
  -- Berta for a kill nobody heard of
  H.gilde(c, P.EncodePaid(D.KEY2, "Berta Senf", t, "Anton Wurst", 50, "hand"), "Berta Senf-Forever")
  H.erwartet("unbekannter Kill: verworfen", #D.heard(c) == 0)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(5) Post: vorbereitet, selbst geschrieben, zu wenig, zu viel, mehrere, Fehlschlag, zwei Briefe, halber Name", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local cl = D.claims(b)[1]
  local Dt = b.ns.Debt
  -- failure: nothing
  b.mailCopper = 50 * 10000
  Dt.OnSendMail("Anton Wurst"); b.fire("MAIL_FAILED")
  b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("Fehlschlag: nichts gebucht", cl.state == "open")
  -- too little
  b.mailCopper = 30 * 10000
  Dt.OnSendMail("Anton Wurst"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("zu wenig: nichts gebucht, gefragt", cl.state == "open" and D.count(b, "DEBT_MAIL") == 1)
  -- half a name
  b.mailCopper = 50 * 10000
  Dt.OnSendMail("Anton"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("halber Name: nichts gebucht", cl.state == "open")
  Dt.OnSendMail("Anton Wurst-Andersrealm"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("anderer Realm: nichts gebucht", cl.state == "open")
  -- prepared, more than enough
  Dt.Prepared(cl)
  b.mailCopper = 70 * 10000
  Dt.OnSendMail("anton wurst"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("vorbereitet und zu viel: gebucht per Post", cl.state == "paid" and cl.how == "mail")
  W.run(10)
  H.erwartet("Anton: Weg Post", (D.earned(a)[1] or {}).how == "mail")
  -- a second letter books nothing more
  local n = D.count(b, "DEBT_PAID")
  Dt.OnSendMail("Anton Wurst"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("zweiter Brief: nichts doppelt", D.count(b, "DEBT_PAID") == n)
  H.erwartet("ohne Erfolgsmeldung keine Buchung", Dt.OnMailSent() == nil)
end)

H.lauf("(6) Post: zwei Schulden bei einem Schuetzen, die aeltere zuerst", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  M.Advance(30)
  b.ns.Guild.SetBounty(D.KEY2, 40); W.run(10)
  D.K.toetet(a, D.K.GUID2); W.run(10)
  local cs = D.claims(b)
  H.erwartet("Vorbedingung: zwei offene", #cs == 2)
  local Dt = b.ns.Debt
  local list = Dt.Owed()
  H.erwartet("aelteste oben", list[1] and list[2] and list[1].t <= list[2].t and list[1].key == KEY)
  b.mailCopper = 60 * 10000
  Dt.OnSendMail("Anton Wurst"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("60g: nur die aeltere (50g) gebucht", list[1].state == "paid" and list[2].state == "open")
  b.mailCopper = 90 * 10000
  Dt.OnSendMail("Anton Wurst"); b.fire("MAIL_SEND_SUCCESS")
  H.erwartet("dann die zweite", list[2].state == "paid" and list[2].how == "mail")
end)

H.lauf("(7) Handel: zustande gekommen, abgebrochen, zu wenig", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local cl = D.claims(b)[1]
  b.tradeName, b.tradeSurname = "Anton", "Wurst"
  b.fire("TRADE_SHOW")
  H.erwartet("Hinweis beim Oeffnen", D.count(b, "DEBT_TRADE") == 1)
  b.tradeCopper = 50 * 10000; b.fire("TRADE_MONEY_CHANGED")
  b.fire("TRADE_CLOSED")
  M.Advance(5); W.run(5)
  b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
  H.erwartet("abgebrochen (keine Meldung): nichts", cl.state == "open")
  b.fire("TRADE_SHOW"); b.tradeCopper = 20 * 10000; b.fire("TRADE_ACCEPT_UPDATE", 1, 1)
  b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
  H.erwartet("zu wenig: nichts", cl.state == "open")
  b.fire("TRADE_SHOW"); b.tradeCopper = 50 * 10000; b.fire("TRADE_MONEY_CHANGED")
  b.fire("TRADE_CLOSED")
  b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
  H.erwartet("zustande gekommen: gebucht im Handel", cl.state == "paid" and cl.how == "trade")
  W.run(10)
  H.erwartet("Anton: Weg Handel", (D.earned(a)[1] or {}).how == "trade")
end)

H.lauf("(8) Erinnerung: ab einem Tag, einmal je Tag", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  local Dt = b.ns.Debt
  H.erwartet("frisch: keine", #Dt.Remind() == 0)
  H.tage(1); M.Advance(60)
  H.erwartet("nach einem Tag: eine", #Dt.Remind() == 1)
  H.erwartet("am selben Tag: keine mehr", #Dt.Remind() == 0)
  H.tage(1)
  H.erwartet("naechster Tag: wieder", #Dt.Remind() == 1)
  b.ns.Claim.Pay(D.claims(b)[1], "hand")
  H.tage(1)
  H.erwartet("bezahlt: keine", #Dt.Remind() == 0)
end)

H.lauf("(9) Abgleich: P in der Antwort, Wiederholung still", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  b.ns.Claim.Pay(D.claims(b)[1], "hand"); W.run(10)
  H.erwartet("Vorbedingung: Cora hat es", #D.heard(c) == 1)
  local c2 = D.K.weg(W, c)
  M.Advance(400)
  c2.login(); W.run(120)
  H.erwartet("P in Bertas Antwort", #D.msgs(W, "P", b) >= 2, #D.msgs(W, "P", b))
  H.erwartet("Cora: weiter eine Quittung, kein zweites DEBT_HEARD", #D.heard(c2) == 1 and D.count(c2, "DEBT_HEARD") == 0)
  H.erwartet("Anton: kein zweites DEBT_RECEIVED", D.count(a, "DEBT_RECEIVED") == 1)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(10) Zahlungsmoral: ueber andere nur Gutes, nie offen (N2)", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  local mo = c.ns.Debt.Morale("Berta Senf")
  H.erwartet("Cora: ueber Berta nichts Offenes", mo.open == 0 and mo.n == 0 and mo.oldest == nil, mo.open)
  H.tage(10)
  H.erwartet("auch nach 10 Tagen nicht", c.ns.Debt.Morale("Berta Senf").open == 0)
  local own = b.ns.Debt.Morale("Berta Senf")
  H.erwartet("Berta selbst: ihre offene Schuld zaehlt", own.open == 1, own.open)
  H.erwartet("ohne Geschichte: nichts", c.ns.Debt.Morale("Dora Dill").open == 0 and c.ns.Debt.Morale("Dora Dill").n == 0)
end)

H.lauf("(11) Laden: kaputte Felder fallen, ein Buch von 1.9.0 wird gelesen", function()
  local W = D.welt()
  local db = { debts = { heard = { { key = KEY, by = "B", to = "A", t = time(), g = 5, how = "luft" },
    { key = KEY, by = "Berta Senf", to = "Anton Wurst", t = time(), g = 50, how = "mail" }, "kaputt" }, fremd = 1 },
    claims = { { key = KEY, by = "Anton Wurst", t = time(), g = 50, state = "open", how = "mail", pa = 5, rd = -3 } } }
  local b = W.client("Berta", "Senf", D.G, { db = db })
  b.login(); W.run(5)
  local d = b.env.DeathNoteDB
  H.erwartet("eine gute Quittung bleibt", #d.debts.heard == 1 and d.debts.fremd == nil)
  H.erwartet("offener Anspruch ohne Weg, rd kaputt weg", d.claims[1].how == nil and d.claims[1].pa == nil and d.claims[1].rd == nil)
  local W2 = D.welt()
  local b2 = W2.client("Berta", "Senf", D.G, { db = { claims = { { key = KEY, by = "Anton Wurst", t = time(), g = 50, state = "paid" } } } })
  b2.login(); W2.run(5)
  H.erwartet("1.9.0-Buch: bezahlt ohne Weg, Bilanz zaehlt", b2.ns.Debt.OwnTally().n == 1 and #M.errors == 0, M.errors[1])
end)

H.lauf("(12) L9: zwei Auslober, beide zahlen: dann erst gilt die Zeile bei Dritten als bezahlt", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", D.G)
  local b = W.client("Berta", "Senf", D.G)
  local c = W.client("Cora", "Klee", D.G)
  local d = W.client("Dora", "Lind", D.G)
  a.login(); b.login(); c.login(); d.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  d.ns.Guild.SetBounty(KEY, 30); W.run(10)
  D.K.toetet(a); W.run(200)
  local function row() for _, x in ipairs(c.ns.Payday.History()) do if x.key == KEY then return x end end end
  b.ns.Claim.Pay(D.claims(b)[1], "hand"); W.run(60)
  H.erwartet("einer zahlt: Zeile nicht bezahlt, Teil Bertas bezahlt", row() and row().paid == nil and #row().parts == 2
    and row().parts[2].state == "paid" and row().parts[2].g == 50)
  local e0
  for _, e in ipairs(c.env.DeathNoteDB.glog.ring) do if e.k == "cashed" then e0 = e end end
  H.erwartet("einer zahlt: Chronik noch nicht bezahlt", e0 and e0.paid == nil)
  d.ns.Claim.Pay(D.claims(d)[1], "hand"); W.run(60)
  local function chron() for _, e in ipairs(c.env.DeathNoteDB.glog.ring) do if e.k == "cashed" then return e end end end
  H.erwartet("beide zahlen: Zeile bezahlt", row() and row().paid ~= nil and row().parts[1].state == "paid")
  H.erwartet("Chronik: erst jetzt bezahlt", chron() and chron().paid == true)
end)

H.fertig()
