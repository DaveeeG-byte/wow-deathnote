-- after-hunt 200 a 41: the button of the sheet "Bounty on X" says "30g ausloben" (all the gold that is free). Gold comes
-- in while the sheet lies open (a letter, a sale); nothing refreshes the sheet. The click on "30g ausloben" promises 50g:
-- DoPost works the offer out again and posts the new one in the same click.
-- Run from the project root: luajit tests/jagd200/nach_a_41_betrag_anders.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 30 })
local L, ns = W.L, W.ns
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
W.press(L.REACHB_POST); W.settle()
local R = W.ui.post
local shown = R.go.text._text
check("setup: the button names 30g, the sentence promises 30g", shown == ns.F(L.BU_POST_GO_GOLD, { gold = "30g" })
  and R.promise._text:find("30g", 1, true) ~= nil, shown)
W.gold = 500
W.AM.FireEvent("PLAYER_MONEY"); W.tick(1); W.settle()      -- (as the client tells it)
local now = R.go.text._text
W.click(R.go); W.settle()
local own = W.B.OwnList()[1]
check("the click posts the amount the button showed, or none", own == nil or ns.F(L.BU_POST_GO_GOLD, { gold = own.g .. "g" }) == now,
  "button said '" .. now .. "', posted " .. tostring(own and own.g) .. "g")
-- added by the fixer: gold comes without the event (nothing has refreshed the sheet): the first click only shows the new amount
W.B.Withdraw(B.KEY); W.gold = 30; W.settle()
W.click(W.tab("reach")); W.settle(); W.ui.OpenPost(B.KEY); W.settle()
now = R.go.text._text
W.gold = 500
W.click(R.go); W.settle()
check("without the event: nothing is posted, the button says the new amount", #W.B.OwnList() == 0 and R:IsShown() and R.go.text._text ~= now, R.go.text._text)
now = R.go.text._text
W.click(R.go); W.settle()
own = W.B.OwnList()[1]
check("the next click posts what stands there", own ~= nil and ns.F(L.BU_POST_GO_GOLD, { gold = own.g .. "g" }) == now, now)
-- a typed amount stays what was typed, or is refused when the gold is gone
W.B.Withdraw(B.KEY); W.settle(); W.ui.OpenPost(B.KEY); W.type("70"); W.gold = 60
W.click(R.go); W.settle()
check("typed 70, only 60 left: nothing is posted", #W.B.OwnList() == 0, W.B.OwnList()[1] and W.B.OwnList()[1].g)
W.gold = 500; W.AM.FireEvent("PLAYER_MONEY"); W.settle()
W.click(R.go); W.settle()
check("typed 70, enough again: 70", W.B.OwnList()[1] and W.B.OwnList()[1].g == 70)
D.done("nach a 41 betrag anders")
