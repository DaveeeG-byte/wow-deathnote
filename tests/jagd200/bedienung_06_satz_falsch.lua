-- hunt 200 bedienung 06: sentences that say something wrong.
--  (a) no gold, no bounty of mine: "Your gold is not enough for all your bounties together. Take one back or fetch gold."
--  (b) one bounty over all my gold, "Change bounty": the same sentence, though the gold covers it exactly
--  (c) German: "von du" (from you) on the poster and in the row of my own bounty
-- Run from the project root: luajit tests/jagd200/bedienung_06_satz_falsch.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 0 })
local L = W.L
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
W.press(L.REACHB_POST)
local R = W.ui.post
check("(a) setup: nothing of mine hangs, the sheet is blocked", #W.B.OwnList() == 0 and R.block:IsVisible())
check("(a) without a bounty of mine the sentence does not tell me to take one back", R.block._text ~= L.REACHB_ERR_MONEY, R.block._text)

W = B.world("notebook", "deDE", { gold = 100 })
L = W.L
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
W.press(L.REACHB_POST); W.click(W.ui.post.quick[3]); W.click(W.ui.post.go); W.settle()
check("(b) setup: 100g posted with 100g", W.B.OwnList()[1].g == 100)
local page = D.texts(W, W.RP())
check("(c) German: not 'von du'", not page:find("von du", 1, true), page:match("[^\n]*von du[^\n]*"))
W.press(L.POSTER_BOUNTY_CHANGE)
R = W.ui.post
check("(b) the sentence does not say the gold is not enough (it is, there is only none left to raise)", not (R.block:IsVisible() and R.block._text == L.REACHB_ERR_MONEY), R.block._text)
D.done("bedienung 06 satz falsch")
