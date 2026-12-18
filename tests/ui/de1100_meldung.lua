-- 1.10.0 debts: the notice "Bounty due" (one, several at once, in combat it waits, switch off: the old slip), the
-- notice "Paid out" for the shooter, the slip "Debt settled", the book of debts (open first, oldest on top, the sum
-- under the head, the sentence on the sheet), the reminder once per session, the lines for the minimap and the own file.
-- Names made up. Usage: luajit tests/ui/de1100_meldung.lua <project>
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local W = X.world("deDE")
local ns, L, F, BM, AM = W.ns, W.L, W.F, W.BM, W.AM
-- N3: the sentence of the news line only once Debt.lua and DebtUI.lua are loaded (the state before a restart: none)
if not ns.Start then BM.Load(X.DIR .. "/DeathNote/Start.lua", ns) end
local before = ns.Start and ns.Start.NewsLine1100 and ns.Start.NewsLine1100() or ""
check("Neuigkeit ohne Debt.lua: kein Satz", not tostring(before):find(L.NEWS1100_DEBTS, 1, true), before)
for _, f in ipairs({ "Debt.lua", "DebtUI.lua" }) do BM.Load(X.DIR .. "/DeathNote/" .. f, ns) end
check("Neuigkeit mit Debt.lua: der Satz", tostring(ns.Start.NewsLine1100()):find(L.NEWS1100_DEBTS, 1, true) ~= nil)
local DU, D = ns.DebtUI, ns.Debt
check("Debt.lua und DebtUI.lua geladen", type(D) == "table" and type(DU) == "table")
local Gold = function(g) return ns.UI.Kit.GF.Gold(g) end
local me = ns.Util.PlayerFullName()
local banner = function() return rawget(BM.G, "DeathNoteBanner") end
local function shown() local b = banner(); return b and b:IsShown() and b.debt or nil end
local function close() local b = banner(); if b then b:Hide() end; W.tick(1) end
local nb = 0
local function claim(by, g, ago, key)
  nb = nb + 1   -- every claim on a bounty of its own (paying one declines the others on the same bounty)
  return ns.Feud.AddClaim(key or "Taeter-Lamm", "Taeter Lamm", by, time() - (ago or 60), g, me, time() - 30 * 86400 + nb)
end
local function nospace(s) return (tostring(s):gsub("%s", "")) end
local function combat(on)
  local fn = function() return on end
  _G.InCombatLockdown = fn
  rawset(W.G, "InCombatLockdown", fn)
end

-- (1) one claim: the notice "Bounty due"
close()
local c1 = claim("Anna Wurst", 50, 60)
W.tick(DU.DUE_DELAY + 0.5)
check("eine Meldung Kopfgeld faellig", shown() == "due", shown())
local b = banner()
check("Summe gross", b and b.name._text == Gold(50), b and b.name._text)
check("Satz: wer, wen, wie viel", b and b.line._text == F(L.DEBT_DUE_LINE, { name = "Anna", target = "Taeter Lamm", gold = Gold(50) }),
  b and b.line._text)
-- a long target name: the debt sentence alone (never cut in the middle of "You owe")
local spec = DU.DueSpec({ { state = "open", by = "Anna Wurst", g = 99999, key = "Taeter-Lamm",
  name = "Wilmwardwulf Mummelwammer der Allerlaengste", t = time() } })
check("langer Name: Kurzform da", type(spec.line) == "table" and spec.line[2] == F(L.DEBT_CHAT_TRADE, { name = "Anna", gold = Gold(99999) }))
check("Stempel KOPFGELD FAELLIG", b and b.stampText:IsShown() and b.stampText._text == L.STAMP_DUE, b and b.stampText._text)
check("Knopf Schulden ansehen", b and b.dnSay and b.dnSay:IsShown() and b.dnSay.text._text == L.DEBT_SHOW)
check("kein alter Zettel", not (b and nospace(b.kicker._text) == nospace(L.BANNER_CLAIM)))
W.click(b.dnSay); W.settle()
check("Klick: Kopfgeld > Ansprueche offen", ns.BountyUI.view == "claims")
close()

-- (2) a login wave: two claims at once, one notice with the sum
local c2 = claim("Bert Klee", 80, 3 * 86400, "Rabe-Schwarz")
local c3 = claim("Cora Dill", 20, 2 * 86400, "Rabe-Schwarz")
W.tick(DU.DUE_DELAY + 0.5)
b = banner()
check("eine Meldung fuer zwei", shown() == "due" and b.name._text == Gold(100), b and b.name._text)
check("Satz mit Zahl und Summe", b.line._text == F(L.DEBT_DUE_MANY, { count = 2, gold = Gold(100) }), b.line._text)
close()

-- (3) in combat it waits, after the fight it comes
combat(true)
local c4 = claim("Dora Lind", 30, 30, "Rabe-Schwarz")
W.tick(DU.DUE_DELAY + 0.5)
check("im Kampf: keine Meldung", shown() == nil, shown())
check("im Kampf: wartet", ns.Extras.DebtWaiting("due") ~= nil)
combat(false)
AM.FireEvent("PLAYER_REGEN_ENABLED"); W.tick(1.5)
check("nach dem Kampf: da", shown() == "due", shown())
close()

-- (3b) L11: in an instance it waits too, in the open world it comes
local inst = function() return true, "party" end
rawset(W.G, "IsInInstance", inst); _G.IsInInstance = inst
claim("Gerd Moos", 15, 30, "Rabe-Schwarz")
W.tick(DU.DUE_DELAY + 0.5)
check("in der Instanz: keine Meldung, wartet", shown() == nil and ns.Extras.DebtWaiting("due") ~= nil, shown())
local open = function() return false, "none" end
rawset(W.G, "IsInInstance", open); _G.IsInInstance = open
AM.FireEvent("ZONE_CHANGED_NEW_AREA"); W.tick(1.5)
check("draussen: da", shown() == "due", shown())
close()

-- (4) switch off: the old slip as in 1.9.0
ns.Store.Setting("debt.notice", false)
claim("Emil Eiche", 10, 30, "Rabe-Schwarz")
W.tick(DU.DUE_DELAY + 0.5)
b = banner()
check("Schalter aus: keine neue Meldung, der alte Zettel", shown() == nil and b:IsShown() and nospace(b.kicker._text) == nospace(L.BANNER_CLAIM),
  b and b.kicker._text)
ns.Store.Setting("debt.notice", true)
close()

-- (5) the book of debts: open first, oldest on top; the sum under the head
if not rawget(BM.G, "DeathNoteFrame"):IsShown() then W.open() end
W.tab("bounty"); ns.BountyUI.SetView("claims"); W.settle()
local data = ns.FeudUI.OpenData()
local firstClaim
for _, w in ipairs(data) do if w.fdItem == "claim" then firstClaim = w.c; break end end
check("aelteste offene Schuld oben", firstClaim == c2, firstClaim and firstClaim.by)
local list, sum, people = D.Owed()
check("Summe der offenen", #list == 6 and sum == 205, sum)
check("Kopf mit Summe", W.find(F(L.DEBT_HEAD_OWE, { people = people, gold = Gold(sum) })) ~= nil)
check("Zeile: Name des Schuetzen", W.find("Bert") ~= nil)
-- O7: a whole sentence with the plural forms of the book, never a bare number
check("Kopf: ein Satz, Einzahl", F(L.DEBT_HEAD_OWE, { people = 1, gold = "40g" }) == "Du schuldest 1 Spieler zusammen 40g")
check("Kopf: ein Satz, Mehrzahl", F(L.DEBT_HEAD_OWE, { people = 2, gold = "130g" }) == "Du schuldest 2 Spielern zusammen 130g")
check("Kopf Dir steht zu: Einzahl", F(L.DEBT_HEAD_OWED, { people = 1, gold = "40g" }) == "1 Spieler schuldet dir zusammen 40g")
ns.Claim.Pay(c2, "hand"); W.tick(0.5)
check("Zettel Schuld beglichen", banner():IsShown() and nospace(banner().kicker._text) == nospace(L.DEBT_SETTLED_KICKER),
  banner().kicker._text)
W.settle()
data = ns.FeudUI.OpenData()
local last
for _, w in ipairs(data) do if w.fdItem == "claim" then last = w.c end end
check("bezahlt wandert nach unten", last == c2, last and last.by)
check("Stempelwort beglichen an der Zeile", DU.SettledMark(c2) == L.DEBT_MARK_SETTLED)
close()

-- (6) the shooter: Paid out
local x = W.earned and nil
local rec = { key = "Grimm-Bart", name = "Grimm Bart", owner = "Berta Senf", char = me, t = time() - 600, g = 40,
  via = "guild", state = "open", at = time() }
table.insert(ns.Claim.Earned(), 1, rec)
rec.state = "paid"; rec.how = "mail"
ns:Fire("EARNED_CHANGED", rec, "open")
W.tick(DU.PAIDOUT_DELAY + 0.5)
b = banner()
check("Meldung Ausgezahlt", shown() == "paidout", shown())
check("Satz und Briefkasten", b.line._text == F(L.DEBT_PAIDOUT_LINE, { name = "Berta", gold = Gold(40), target = "Grimm Bart" })
  and b.dnPay._text == L.DEBT_PAIDOUT_MAIL, b.line._text)
close()
ns:Fire("EARNED_CHANGED", rec, "open")
W.tick(DU.PAIDOUT_DELAY + 0.5)
check("nur einmal", shown() == nil)

-- (7) the reminder: once per session
DU.reminded = false
AM.chat = {}
check("Erinnerung kommt", DU.Remind() == true and W.chatHas(F(L.DEBT_REMIND, { list = "Cora " .. Gold(20) })), AM.chat[#AM.chat])
check("nicht zweimal", DU.Remind() == false)

-- (8) lines for the minimap and the own file
check("Minimap-Zeile", DU.TipLine() == F(L.DEBT_TIP, { gold = Gold(select(2, D.Owed())), count = #D.Owed() }), DU.TipLine())
check("Akte: Ehrenschulden", DU.RecordLine() ~= nil and DU.RecordLine():find(Gold(80), 1, true) ~= nil, DU.RecordLine())
-- (9) the mailbox: the letter filled in (the fields as the client names them), never in combat
local got = {}
local function box(name) return { SetText = function(_, v) got[name] = v end } end
for _, nm in ipairs({ "SendMailNameEditBox", "SendMailSubjectEditBox", "SendMailMoneyGold" }) do
  local b = box(nm); rawset(W.G, nm, b); rawset(_G, nm, b)
end
local clicked = 0
local tab = { Click = function() clicked = clicked + 1 end }
rawset(W.G, "MailFrameTab2", tab); rawset(_G, "MailFrameTab2", tab)
local mf = function() return 0 end
rawset(W.G, "GetSendMailMoney", mf); rawset(_G, "GetSendMailMoney", mf)
combat(true)
check("im Kampf: kein Brief", DU.FillLetter(c3) == false and got.SendMailNameEditBox == nil)
combat(false)
check("Brief vorbereitet", DU.FillLetter(c3) == true and got.SendMailNameEditBox == "Cora Dill" and got.SendMailMoneyGold == "20"
  and got.SendMailSubjectEditBox == F(L.DEBT_MAIL_SUBJECT, { target = "Taeter Lamm" }) and clicked == 1 and D.mail.prep == c3,
  tostring(got.SendMailNameEditBox) .. " " .. tostring(got.SendMailMoneyGold))
-- (10) JN6: paid by mail, the one chat line also says that the own bounty is taken back; JN8: by hand the line of
-- FeudUI.lua says it (as in 1.9.0)
local function ownClaim(key, name, by, g)
  ns.Guild.SetBounty(key, g)
  local own = ns.Store.DB().bounty[key][me]
  return ns.Feud.AddClaim(key, name, by, time() - 60, g, me, math.floor(own.t0 or own.t))
end
local cm = ownClaim("Dieb-Grau", "Dieb Grau", "Hans Holz", 30)
W.tick(DU.DUE_DELAY + 0.5); close()
AM.chat = {}
D.Book("Hans Holz", 30, "mail"); W.tick(1)
check("Post: gebucht", cm.state == "paid" and cm.how == "mail")
check("Post: eine Zeile sagt, das eigene Kopfgeld ist zurueckgenommen", W.chatCount(F(L.CHAT_BOUNTY_OFF, { name = "Dieb Grau" })) == 1,
  AM.chat[#AM.chat])
check("Post: keine zweite Zeile aus FeudUI", W.chatCount(F(L.CHAT_CLAIM_SETTLED, { target = "Dieb Grau", gold = Gold(30), name = "Hans" })) == 0)
close()
local ch = ownClaim("Fuchs-Rot", "Fuchs Rot", "Ida Ilm", 20)
W.tick(DU.DUE_DELAY + 0.5); close()
AM.chat = {}
ns.Claim.Pay(ch, "hand"); W.tick(1)
check("von Hand: die Zeile aus FeudUI wie in 1.9.0", W.chatCount(F(L.CHAT_CLAIM_SETTLED, { target = "Fuchs Rot", gold = Gold(20), name = "Ida" })) == 1,
  AM.chat[#AM.chat])
close()
local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("de1100_meldung")
