-- 2.0.0 reach bounty: claims on my bounty (evidence, first and later, the three ways to the shooter, decline, open again)
-- and what I earned ("Received", "Not received" only from day 7 on), the stamps, in all four covers. Nothing sends chat,
-- invites or moves gold but the click that says so.
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
for _, theme in ipairs(B.THEMES) do
  local T = theme .. ": "
  local W = B.world(theme, "deDE", { me = "Berta Senf" })
  local ns, L, F, ui = W.ns, W.L, W.ns.F, W.ui
  local t0 = _G.time()
  W.B.Post(B.KEY, 50)
  local function claim(who, dt) W.hear({ W.msg(who, "C", { "Berta Senf", B.KEY, t0 + dt, t0, 1434 }, "Berta Senf") }) end
  local w0 = ns.RealmHonor.Witnesses
  ns.RealmHonor.Witnesses = function(_, by) return by == "Anton Wurst" and { { key = "Cora-Klee", name = "Cora Klee" } } or {} end
  W.AM.epoch = W.AM.epoch + 300
  claim("Dora Lang", 200)
  W.view()
  check(T .. "one claim: open, no witness", W.has(L.REACHB_EV_ALONE) and W.has(F(L.REACHB_EV_WHO, { name = "Dora Lang", level = 60 })) and W.has("Zone 1434"))
  claim("Anton Wurst", 100)
  local rows = {}
  for _, r in ipairs(W.brows()) do if r.item.kind == "claim" then rows[#rows + 1] = r end end
  check(T .. "the earlier kill stands first with the price, the other one waits", #rows == 2 and rows[1].name._text == "Anton Wurst" and rows[1].price:IsVisible()
    and rows[2].mark._text == L.REACHB_LATER and not rows[2].price:IsVisible())
  check(T .. "one open claim beside the word", W.ui.Count() == 1)
  check(T .. "the later one says who was first", W.has(F(L.REACHB_LATER_NOTE, { name = "Anton" })) and W.button(L.ACT_PAID) == nil)
  W.click(rows[1]); W.settle()
  check(T .. "witness and rivals", W.has(F(L.REACHB_EV_WITNESS, { names = "Cora" })) or W.has("Cora"), W.words())
  check(T .. "the rival is named", W.has(F(L.REACHB_EV_RIVALS, { count = 1 })))
  -- the ways
  W.press(L.REACHB_TELL)
  check(T .. "whisper: his chat line is opened, nothing is sent", #W.calls == 1 and W.calls[1][1] == "tell" and W.calls[1][2] == "Anton Wurst")
  check(T .. "no invitation before the click", W.count("invite") == 0)
  W.press(L.REACHB_INVITE)
  check(T .. "invite: one invitation, and it says so", W.count("invite") == 1 and W.calls[2][2] == "Anton Wurst" and W.has(F(L.REACHB_INVITED, { name = "Anton Wurst" })))
  local U, P = W.G.ChatFrameUtil, W.G.C_PartyInfo
  W.put("ChatFrameUtil", nil); W.put("C_PartyInfo", nil)
  W.press(L.REACHB_TELL)
  check(T .. "a client without the function: a sentence", W.has(F(L.REACHB_CANT, { name = "Anton Wurst" })))
  W.press(L.REACHB_INVITE); check(T .. "the same for the group", W.has(F(L.REACHB_CANT, { name = "Anton Wurst" })))
  W.put("ChatFrameUtil", U); W.put("C_PartyInfo", P)
  W.press(L.DEBT_PREPARE)
  check(T .. "letter away from the mailbox: where to go", W.has(L.REACHB_TO_MAIL) and W.field.SendMailNameEditBox == nil)
  W.AM.FireEvent("MAIL_SHOW"); W.tick(1)
  check(T .. "at the mailbox it is filled in", W.field.SendMailNameEditBox == "Anton Wurst" and W.field.SendMailMoneyGold == "50")
  W.AM.FireEvent("MAIL_CLOSED"); W.field.SendMailNameEditBox = nil; W.AM.FireEvent("MAIL_SHOW"); W.tick(1)
  check(T .. "only once", W.field.SendMailNameEditBox == nil)
  W.AM.FireEvent("MAIL_CLOSED")
  check(T .. "not a line of chat, no gold", W.count("SendChatMessage") + W.count("SendMail") + W.count("SetSendMailMoney") + W.count("SetTradeMoney") + W.count("AcceptTrade") == 0)
  -- decline: the stamp, the other one moves up; a second click on the same place does nothing
  local b = W.button(L.ACT_DECLINE)
  W.out(); W.click(b); W.click(ui.sheet.acts[1])
  local c1, c2
  for _, c in ipairs(W.B.Claims()) do if c.by == "Anton Wurst" then c1 = c else c2 = c end end
  check(T .. "declined, the later one is open now", c1.state == "declined" and c2.state == "open", c1.state .. " " .. c2.state)
  W.tick(1); W.settle()
  check(T .. "the stamp lies beside the button", B.Q.H.over(W, ui.sheet.stamp, ui.sheet.acts[1]) == false)
  check(T .. "the stamp DECLINED", ui.sheet.stamp:IsVisible() and W.has(L.STAMP_DECLINED) and not ui.sheet.how:IsVisible())
  W.press(L.ACT_REOPEN); W.settle()
  check(T .. "open again", c1.state == "open" and c2.state == "later" and not ui.sheet.stamp:IsVisible())
  W.press(L.ACT_PAID); W.settle()
  check(T .. "by hand: reported as paid, not paid", c1.state == "paid" and W.has(L.REACHB_REPORTED) and W.has(F(L.REACHB_PAID_NOTE, { name = "Anton" })) and not W.has(L.STAMP_PAID))
  W.hear({ W.msg("Anton Wurst", "R", { "Berta Senf", B.KEY, t0 + 100, t0, 50, "h" }) })
  check(T .. "he confirms: the stamp PAID", W.has(L.STAMP_PAID) and W.has(F(L.REACHB_DONE_NOTE, { name = "Anton" })) and W.button(L.ACT_REOPEN) == nil)
  ns.RealmHonor.Witnesses = w0

  -- the shooter
  W = B.world(theme, "deDE", { me = "Anton Wurst" })
  ns, ui = W.ns, W.ui
  W.bounty("Berta Senf", 50)
  W.kill9(); W.settle(); W.view()
  local x = W.B.Earned()[1]
  W.out()
  check(T .. "earned: Received, the other button rests with its day", W.button(L.REACHB_GOT) ~= nil and W.button(L.REACHB_NOT)._alpha == 0.5
    and W.has(F(L.REACHB_NOT_EARLY, { button = L.REACHB_NOT, time = ns.Look.When(x.t + 7 * B.DAY), days = 7 })), W.words())
  W.press(L.REACHB_NOT)
  check(T .. "too early: nothing is told", x.un == nil and #W.out() == 0)
  W.days(7.1); W.gank("Taeter Lamm", 10, 5, 3); W.pass(); W.out()
  ns.UI.Refresh(); W.settle()
  check(T .. "day 7: the button stands", W.button(L.REACHB_NOT)._alpha == 1)
  W.press(L.REACHB_NOT); W.settle()
  local n; for _, m in ipairs(W.out()) do if m.kind == "N" then n = m end end
  check(T .. "told, once, with what it means", x.un ~= nil and n ~= nil and W.button(L.REACHB_NOT) == nil
    and W.has(F(L.REACHB_NOT_SAID, { count = 3, button = L.REACHB_GOT })), W.words())
  local asks, was, t1 = F(L.REACHB_GONE_ASKS, { days = 14 }), x.state, x.t
  x.state = "gone"; ns.UI.Refresh(); W.settle()
  local young = W.has(asks)
  x.t = t1 - 8 * B.DAY; ui.sel = ui.EarnedKey(x); ui.dirty = true; ns.UI.Refresh(); W.settle()
  check(T .. "no bounty: the book asks again until day 14, then no more", young and W.has(F(L.EARNED_NOTE_GONE, { name = "Berta" })) and not W.has(asks), W.words())
  x.state, x.t = was, t1; ui.sel = ui.EarnedKey(x); ui.dirty = true; ns.UI.Refresh(); W.settle()
  local notes = 0
  ns.Extras.Debt = function() notes = notes + 1 end
  W.press(L.REACHB_GOT); W.settle()
  check(T .. "the gold came after all: the stamp PAID", x.state == "paid" and x.un == nil and W.has(L.STAMP_PAID) and W.button(L.REACHB_GOT) == nil)
  W.tick(3)
  check(T .. "his own click brings no notice", notes == 0, notes)
  check(T .. "nothing asked of the client", #W.calls == 0)
  check(T .. "no error", W.errors() == 0, select(2, W.errors()))
end
B.done("reachb200 anspruch")
