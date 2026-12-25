-- hunt 200 bedienung 05: the sheet "Bounty on X" shows "50" in the field and "You promise 50g ..." above the button, but
-- the button does nothing but answer "Enter whole gold": the 50 is only a hint. So the way book > target > bounty takes
-- four clicks from the open book (tab, "Bounty for all", an amount, the button) where three would do.
-- Run from the project root: luajit tests/jagd200/bedienung_05_ausloben_leer.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 500 })
local L, ns = W.L, W.ns
local clicks = 0
local function click(f) clicks = clicks + 1; W.click(f); W.settle() end
W.ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
click(W.tab("reach"))
click(W.button(L.REACHB_POST))
local R = W.ui.post
local words = D.texts(W, W.RP())
check("setup: the field shows 50, the sentence promises 50g", R.hint:IsVisible() and R.hint._text == "50" and words:find(ns.F(L.REACHB_PROMISE, { gold = "50g" }), 1, true) ~= nil)
click(R.go)
check("the button takes the amount the page shows (or the page shows none)", #W.B.OwnList() == 1, "own bounties: " .. #W.B.OwnList() .. ", answer: " .. tostring(R.msg._text))
local straight = clicks
if #W.B.OwnList() == 0 then clicks = clicks - 1; click(R.quick[2]); click(R.go); straight = clicks end
check("posted in at most three clicks from the open book", #W.B.OwnList() == 1 and straight <= 3, straight .. " clicks on the straight way")
D.done("bedienung 05 ausloben leer")
