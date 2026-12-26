-- 2.0.0 reach bounty: everything outside the view. The debts in Bounties > Claims (sum and list agree), the notices of the
-- debts, the bundled notice after the login, the reminder of day 1 and 3, the alarm, how a poster pays, the switch off.
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local function banner(W) local b = W.frame("DeathNoteBanner"); return b and b:IsShown() and b or nil end

-- debts
do
  local W = B.world("notebook", "deDE", { me = "Berta Senf" })
  local ns, L, F = W.ns, W.L, W.ns.F
  local t0 = _G.time()
  W.B.Post(B.KEY, 50)
  W.AM.epoch = W.AM.epoch + 300
  W.net.inject("Anton Wurst", "C", { "Berta Senf", B.KEY, tostring(t0 + 100), tostring(t0), "1434" }, 60, "Berta Senf"); W.net.deliver(); W.tick(4)
  local b = banner(W)
  check("a claim: the notice of the debts", b and b.debt == "due" and b.name._text == "50g", b and b.name._text)
  if b then W.click(b.dnSay); W.settle() end
  check("its button opens the claim in reach", W.ru.view == "bounty" and W.has(F(L.CLAIM_HEAD, { gold = "50g", name = "Anton" })))
  ns.FeudUI.ShowClaims(); W.tick(); W.settle()
  local data = ns.UI.Kit.Data()
  local listed, sum = 0, 0
  for _, w in ipairs(data) do if w.c and w.c.state == "open" then listed = listed + 1; sum = sum + w.c.g end end
  local owed, osum = ns.Debt.Owed()
  check("Bounties > Claims: sum and list agree", listed == 1 and #owed == 1 and sum == osum and data[1].n == 1)
  local row
  for _, f in ipairs(W.BM.frames) do if f._kind == "Button" and f.item == data[2] and f.sub and f:IsVisible() then row = f end end
  check("the row carries its label", row and row.sub._text:find(L.REACHB_TAG, 1, true), row and row.sub._text)
  check("one button there, it leads to the claim", W.has(L.REACHB_TAG) and W.button(L.ACT_PAID) == nil)
  W.press(L.REACHB_OPEN); W.settle()
  check("opened in reach", W.ru.view == "bounty" and W.button(L.DEBT_PREPARE) ~= nil)
  -- reminder: day 1 and 3, a line for me alone
  local line = F(L.DEBT_REMIND, { list = "Anton 50g" })
  W.days(1.1); W.B.Round(); W.tick()
  check("day 1: one quiet line", W.said(line) == 1)
  W.B.Round(); check("not twice", W.said(line) == 1)
  W.days(2); W.combat(true); W.B.Round(); W.tick()
  check("day 3 in combat: nothing yet", W.said(line) == 1)
  W.combat(false); W.tick(1)
  check("after it: the line", W.said(line) == 2)
  check("no chat to anybody", #W.calls == 0)
  W.B.Decide(W.B.Claims()[1], "paid", "hand"); W.settle()
  local n = 0
  ns.FeudUI.ShowClaims(); W.tick(); W.settle()
  for _, w in ipairs(ns.UI.Kit.Data()) do if w.c and w.c.state == "open" then n = n + 1 end end
  check("paid: sum and list still agree", n == 0 and #ns.Debt.Owed() == 0)
  check("no error", W.errors() == 0, select(2, W.errors()))
end

-- the notice after the login: once, bundled, never again for the same ones; nothing for what comes later
do
  local W = B.world("notebook", "deDE", {})
  W.gank("Zweiter Mann", 10, 5, 3); W.pass()
  W.bounty("Anna Apfel", 100); W.bounty("Anna Apfel", 40, "Zweiter-Mann"); W.bounty("Cora Klee", 20)
  W.tick(60); W.settle()
  check("mid-session: strangers' bounties pop up nothing", banner(W) == nil or banner(W).board ~= true)
  local shown
  local function login(db, prep)
    local w = B.world("notebook", "deDE", { db = db })
    shown = {}
    local real = w.ns.Extras.Board
    w.ns.Extras.Board = function(s) shown[#shown + 1] = s; return real(s) end
    if prep then prep(w) end
    w.tick(20); local early = #shown
    w.tick(30); w.tick(5)
    return w, early
  end
  local db = W.save()
  local w, early = login(db)
  local s = shown[1]
  check("login: one notice for all, not in the first seconds", early == 0 and #shown == 1 and s.big == "160g"
    and s.line == w.ns.F(w.L.REACHB_NEWS, { count = 2, gold = "160g" }), #shown)
  local early2 = 0
  login(db, function(x) x.ns.Notice.Once(function() early2 = early2 + 1 end); x.tick(10); check("the quiet after the login holds for it too", early2 == 0) end)
  w, early = login(db)
  s = shown[1]
  if s then s.open(); w.settle(); check("a click leads to the highest", w.ru.view == "bounty" and w.ui.sel == "t\0" .. B.KEY) end
  w.ui.Open("t\0Zweiter-Mann"); w.settle()
  check("the way in with another one: that one", w.ui.sel == "t\0Zweiter-Mann" and w.has("Zweiter Mann"))
  db = w.save()
  login(db); check("next login, nothing new: silence", #shown == 0)
  db = w.save()
  w = login(db, function(x) x.combat(true); x.bounty("Dora Lang", 10) end)
  check("in combat it waits", #shown == 0)
  w.combat(false); w.tick(4); w.tick(4)
  check("then it comes", #shown == 1, #shown)
  db = w.save()
  login(db, function(x) x.bounty("Emil Rot", 10); x.ns.Store.Setting("alert.board", false) end)
  check("switch off: no notice", #shown == 0)
end

-- in sight: the alarm says it; how a poster pays
do
  local W = B.world("notebook", "deDE", {})
  local ns, L, F = W.ns, W.L, W.ns.F
  check("no bounty: the tracker is not asked", ns.Tracker.bountyHook == nil)
  W.bounty("Anna Apfel", 70); W.tick(3)
  check("a bounty in reach: the tracker looks for him", ns.Tracker.bountyHook ~= nil)
  local w = ns.Look.Wanted(B.KEY, "bounty")
  check("alarm: head and line name it", w and ns.Look.WantedTitle(w) == F(L.AN_ALERT_TITLE_BOUNTY, { gold = "70g" })
    and ns.Look.WantedLine(w) == F(L.AN_ALERT_ONE, { name = "Anna", gold = "70g" }), w and ns.Look.WantedLine(w))
  W.AM.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = "Player-9-Taeter" })
  W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.tick(1)
  check("he comes in sight: the alarm", W.shown("DeathNoteAlert"))
  -- three shooters without gold: the sentence, no sum, no alarm for him
  local r = W.B.Rows(B.KEY)[1]
  local t = r.t + 5
  W.view()
  check("nothing confirmed: neutral", W.has(L.REACHB_M_NONE))
  W.days(7.1); W.bounty("Anna Apfel", 70)
  for i, n in ipairs({ "Eins Schuetze", "Zwei Schuetze", "Drei Schuetze" }) do
    -- (a word "not received" counts only after the poster said "paid" to him: hunt fehler 09)
    W.hear({ W.msg("Anna Apfel", "Q", { n, B.KEY, t, r.t, 1, 70 }) }); W.hear({ W.msg(n, "N", { "Anna Apfel", B.KEY, t, r.t }) })
    ns.UI.Refresh(); W.settle()
    if i == 2 then check("two complaints: still neutral", W.has(L.REACHB_M_NONE) and not W.has(L.REACHB_M_UNPAID), W.words()) end
  end
  check("three: several payments open, and no price", W.has(L.REACHB_M_UNPAID) and not W.row("target").price:IsVisible(), W.words())
  check("and he counts in no alarm", ns.Look.OthersBounty(B.KEY) == 0)
  check("no error", W.errors() == 0, select(2, W.errors()))
end

-- empty, and the switch off
do
  local W = B.world("notebook", "deDE", {})
  W.view()
  check("no bounty: the empty page and the way to the wanted", W.has(W.L.EMPTY_REACHB_HEAD) and W.RP().empty.step:IsVisible())
  W.click(W.RP().empty.step); W.settle()
  check("one click further stands the button", W.button(W.L.REACHB_POST) ~= nil)
  local Q = B.Q
  local off = Q.world("notebook", "deDE", { off = true })
  local n = #off.BM.frames
  off.ns:Fire("TOGGLE_UI"); off.tick(60); off.settle()
  check("switch off: no view, no hook, no sheet, nothing heard", off.ns.RealmBountyUI.sheet == nil and off.ns.RealmBountyUI.post == nil
    and off.ns.Tracker.bountyHook == nil and off.ns.RealmBountyUI.On() == false and off.ns.RealmBountyUI.Count() == 0)
  check("switch off: the ways in do nothing", off.ns.RealmBountyUI.Open("x") == false and off.ns.Look.ReachBounty(B.KEY) == false)
end
B.done("reachb200 rand")
