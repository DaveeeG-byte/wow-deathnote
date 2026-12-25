-- 2.0.0 reach bounty: the whole way by clicks with three clients (each its own book and saved data, the messages of one
-- are heard by the others): Berta posts, Anton sees it and kills, claims by itself, Berta pays by letter (the book sees
-- it), Anton takes the gold (his book sees it), both get the stamp, Cora reads that Berta pays. And the clicks of the
-- acceptance: find a target, post, pay in at most three each, counted from the open book.
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local function has(l, kind) for _, m in ipairs(l) do if m.kind == kind then return m end end end

-- Berta: find (tab, then he lies open) and post
local W = B.world("notebook", "deDE", { me = "Berta Senf" })
local L, F = W.L, W.ns.F
W.ns:Fire("TOGGLE_UI"); W.tick()
W.click(W.tab("reach")); W.settle()
check("find: one click, his poster lies open", W.has("Taeter Lamm") and W.button(L.REACHB_POST) ~= nil)
check("without a click nothing was sent", #W.out() == 0)
W.press(L.REACHB_POST)
check("the promise stands there before the button", W.has(F(L.REACHB_PROMISE, { gold = "50g" })))
W.press("50")
W.press(F(L.BU_POST_GO_GOLD, { gold = "50g" }))
check("post: three clicks, the poster shows it", W.B.OwnList()[1].g == 50 and W.button(L.POSTER_BOUNTY_CHANGE) ~= nil and W.has("50 GOLD"), W.words())
local fromB = W.out()
check("one message went out", #fromB == 1 and fromB[1].kind == "B")
check("the client was asked for nothing", #W.calls == 0)
local dbB = W.save()

-- Anton: sees it, kills
W = B.world("notebook", "deDE", { me = "Anton Wurst" })
W.hear(fromB)
W.view()
local r = W.row("target")
check("Anton sees it with the price", r and r.price._text == "50g" and r.sub._text:find("Berta", 1, true), r and r.sub._text)
check("nobody has confirmed a payment: a quiet sign", r.moral:IsVisible() and r.sub._text:find(L.REACHB_M_NONE, 1, true) or r.sub._text:find("7", 1, true))
W.kill9(); W.settle()
local x = W.B.Earned()[1]
check("the kill is a claim by itself", x and x.state == "sent" and x.g == 50)
W.ns.UI.Refresh(); W.settle()
check("what I am looking at stays open", W.button(L.POSTER_BOUNTY_CHANGE) == nil and W.button(L.REACHB_POST) ~= nil)
W.click(W.row("earned")); W.settle()
check("Earned stands on top, open on the right", W.items()[2].kind == "earned" and W.has(F(L.EARNED_HEAD, { gold = "50g", name = "Berta" })), W.words())
local fromA = W.out()
check("the claim goes to Berta alone", has(fromA, "C") and has(fromA, "C").to == "Berta Senf")
local dbA = W.save()

-- Berta: the claim, paid at the mailbox
W = B.world("notebook", "deDE", { me = "Berta Senf", db = dbB })
W.hear(fromA)
local reach = W.view()
check("the number beside the word", W.ru.area.views[2].text._text:find("1", 1, true) ~= nil)
check("the claim lies open: who, for whom, no witness", W.has(F(L.CLAIM_HEAD, { gold = "50g", name = "Anton" })) and W.has("Taeter Lamm") and W.has(L.REACHB_EV_ALONE))
W.AM.FireEvent("MAIL_SHOW"); W.tick(1)
W.press(L.DEBT_PREPARE)
check("pay: three clicks, the letter is filled in", reach == 2 and W.field.SendMailNameEditBox == "Anton Wurst" and W.field.SendMailMoneyGold == "50")
check("nothing sent, no gold moved by the book", W.count("SendMail") + W.count("SendChatMessage") + W.count("SetSendMailMoney") + W.count("SetTradeMoney") == 0)
check("still open", W.B.Claims()[1].state == "open")
W.mailCopper = 50 * 10000                         -- the player sends the letter himself
W.ns.Debt.OnSendMail("Anton Wurst"); W.AM.FireEvent("MAIL_SEND_SUCCESS"); W.tick(1); W.settle()
check("the book saw the letter: reported as paid, no stamp yet", W.B.Claims()[1].state == "paid" and W.has(L.REACHB_REPORTED)
  and not W.ui.sheet.stamp:IsVisible(), W.words())
local paid = W.out()
dbB = W.save()

-- Anton: the gold out of the letter
W = B.world("notebook", "deDE", { me = "Anton Wurst", db = dbA })
W.hear(paid); W.view()
check("Anton: reported as paid, look into the mailbox", W.has(L.REACHB_REPORTED) and W.button(L.REACHB_GOT) ~= nil, W.words())
W.B.Incoming("Berta Senf", 50, "mail"); W.pass()
check("Anton: the stamp PAID", W.B.Earned()[1].state == "paid" and W.ui.sheet.stamp:IsVisible() and W.ui.sheet.stamp.label ~= nil and W.has(L.STAMP_PAID)
  and W.button(L.REACHB_GOT) == nil)
local got = W.out()

W = B.world("notebook", "deDE", { me = "Berta Senf", db = dbB })
W.hear(got); W.view()
local claim = W.row("claim"); W.click(claim); W.settle()
check("Berta: confirmed, the stamp PAID, nothing to open again", W.B.Claims()[1].conf ~= nil and W.ui.sheet.stamp:IsVisible() and W.has(L.STAMP_PAID)
  and W.button(L.ACT_REOPEN) == nil, W.words())

-- Cora hears it all, then a new bounty of Berta
W = B.world("notebook", "deDE", { me = "Cora Klee" })
W.hear(fromB); W.hear(paid); W.hear(got)
W.days(0.01); W.bounty("Berta Senf", 80)
W.view()
check("Cora: Berta pays reliably, on the poster and in the tooltip", W.has(L.REACHB_M_PAID)
  and table.concat(W.ui.RowsTip("x", W.B.Rows(B.KEY)), "\n"):find(L.REACHB_M_PAID, 1, true), W.words())
check("no error", W.errors() == 0, select(2, W.errors()))
B.done("reachb200 weg")
