-- 2.0.0 reach, after the hunt "bedienung": the digit on the tab, the word "Hidden (n)" at the foot, the label only where it is
-- true, the photo with his race in the view Bounties, the amount offered on the sheet.  luajit tests/ui/reach200_bedienung.lua .
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local W = B.world("notebook", "deDE", { me = "Berta Senf" })
local ns, L, F, ru = W.ns, W.L, W.ns.F, W.ru
local function tab() return (W.tab("reach").text._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
W.open()
check("nothing waits: the tab without a number", tab() == L.TAB_REACH, tab())
ns.UI.SetFilter("wanted"); W.settle()
local t0 = _G.time()
W.B.Post(B.KEY, 50)
W.AM.epoch = W.AM.epoch + 300
W.hear({ W.msg("Anton Wurst", "C", { "Berta Senf", B.KEY, t0 + 100, t0, 1434 }, "Berta Senf") }); W.settle()
check("a claim, another tab open: the digit comes by itself", tab() == L.TAB_REACH .. " 1", tab())
W.view()
check("the word of the view names the same number", ru.area.views[2].text._text:find("1", 1, true) ~= nil)
check("no label 'seen by all' over claims", not ru.area.sees:IsVisible())
W.press(L.ACT_PAID); W.settle()
check("paid: the digit goes", tab() == L.TAB_REACH, tab())
ru.SetView("wanted"); W.settle()
check("the label stands over the wanted", ru.area.sees:IsVisible() and not ru.area.hidden:IsVisible())

-- hiding and back: tab, word, "Show again"
W.press(L.REACH_HIDE); W.settle()
check("hidden: the word at the foot names one", ru.area.hidden:IsVisible() and ru.area.hidden.text._text == L.REACH_F_HIDDEN .. " (1)", ru.area.hidden.text._text)
W.click(ru.area.hidden); W.settle()
check("one click: he lies open, the label is away", #W.rows() == 1 and W.button(L.REACH_UNHIDE) ~= nil and not ru.area.sees:IsVisible())
check("the word leads back to all", ru.area.hidden.text._text == L.SORT_ALL_ROWS)
W.click(ru.area.hidden); W.settle(); check("back to all", ru.what == "all")
W.click(ru.area.hidden); W.settle(); W.press(L.REACH_UNHIDE); W.settle()
check("shown again: the word goes", ru.what == "all" and #W.rows() == 1 and not ru.area.hidden:IsVisible())

-- the photo in the view Bounties: race and sex of somebody the book does not know
W.B.Post(B.KEY, 60)
local race = ru.RaceSex
ru.RaceSex = function() return "Orc", 2 end
W.view(); W.settle()
local r = W.row("target")
check("Bounties: the face of his race, not the class picture", r and r.item.who.race == "Orc" and r.item.who.sex == 2)
ru.RaceSex = race

-- the amount offered: 50; with a bounty of mine the next pick above it; at most what is free
check("offer", W.ui.Offer(nil, 500) == 50 and W.ui.Offer(nil, 20) == 20 and W.ui.Offer(50, 500) == 100 and W.ui.Offer(100, 300) == 300 and W.ui.Offer(700, 900) == 701)
-- stopped with a debt: the book of debts keeps it (RealmBounty.Claims, here a stand-in) and settles it there
local claim = { key = B.KEY, name = "Taeter Lamm", by = "Anton Wurst", t = _G.time() - 60, g = 50, char = "Berta Senf", b = 1, state = "open", via = "realm" }
W.R.SetJoin(false)
W.B.Claims = function() return { claim } end
W.B.Decide = function(c, how) c.state = how; return true end
ns.FeudUI.ShowClaims(); W.tick(1); W.settle()
check("stopped: the debt can be settled in Bounties > Claims, no button into the closed tab", W.button(L.ACT_PAID) ~= nil and W.button(L.ACT_DECLINE) ~= nil and W.button(L.REACHB_OPEN) == nil, W.words())
W.press(L.ACT_PAID); W.settle()
check("paid there", claim.state == "paid" and W.button(L.ACT_REOPEN) ~= nil, W.words())
check("no error", W.errors() == 0, select(2, W.errors()))
B.done("reach200 bedienung")
