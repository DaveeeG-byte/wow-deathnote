-- after-hunt 200 a 40: the check box "join in" of the House Rules stops without the question the button asks. One stray
-- click takes every bounty of mine back for everybody (b goes out), ticking it again brings none of them back, and the
-- sentences about what stays open only stand in the tab (RU.left), not where the click was.
-- Run from the project root: luajit tests/jagd200/nach_a_40_haekchen.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 500 })
local L, ns = W.L, W.ns
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
W.press(L.REACHB_POST); W.type("50"); W.click(W.ui.post.go); W.settle()
check("setup: a bounty of 50g of mine stands", #W.B.OwnList() == 1)
W.out()
-- the button on the page Rules asks first
W.leave(true)
check("setup: the button asks before it stops", W.R.Joined() == true and #W.B.OwnList() == 1)
W.click(W.ru.rules.back); W.settle()
-- the row of the House Rules (GF.REACH_SHARE): its setter, as the check box calls it
local row = ns.UI.Kit.GF.REACH_SHARE[1]
check("setup: the check box is ticked", row.get() == true)
row.set(false); W.settle()
local sent = W.out()
local took = 0
for _, m in ipairs(sent) do if m.kind == "b" then took = took + 1 end end
check("one click on the check box does not take my bounty back without a question",
  #W.B.OwnList() == 1, "joined = " .. tostring(W.R.Joined()) .. ", own bounties = " .. #W.B.OwnList() .. ", b sent = " .. took)
-- added by the fixer: the click led to the question of the button, one more click answers it
check("the page Rules lies open with the question", W.ru.rules:IsVisible() and W.ru.rules.leave.text._text == L.REACH_LEAVE_SURE and W.ru.rules.ask._text ~= "")
row.set(true); W.settle()
check("ticked again at once: the bounty stands as before", W.R.Joined() == true and #W.B.OwnList() == 1,
  "own bounties = " .. #W.B.OwnList() .. ", hanging = " .. #W.B.Hanging())
row.set(false); W.settle(); W.tick(1); W.click(W.ru.rules.leave); W.settle()
check("the button there answers it: stopped", W.R.Joined() == false)
W.R.SetJoin(true); W.settle()
row.set(false); W.settle()
check("nothing open: the check box stops at once", W.R.Joined() == false)
D.done("nach a 40 haekchen")
