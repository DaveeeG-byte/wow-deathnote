-- hunt 200 bedienung 02: "Stop joining in" is one click without a word, also while a bounty of mine hangs and somebody
-- has earned it. Afterwards no page of the book mentions the debt ("No claims."), the page says "nothing arrives".
-- Run from the project root: luajit tests/jagd200/bedienung_02_aufhoeren_schuld.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 500 })
local L, ns = W.L, W.ns
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
W.press(L.REACHB_POST); W.type("50"); W.click(W.ui.post.go); W.settle()
local t0 = W.B.OwnList()[1].t
W.AM.epoch = W.AM.epoch + 300
W.hear({ W.msg("Anton Wurst", "C", { "Berta Senf", B.KEY, t0 + 100, t0, 1434 }, "Berta Senf") }); W.settle()
check("setup: I owe Anton 50g", #W.B.Claims() == 1 and W.B.Claims()[1].state == "open")
ns.RealmUI.SetView("wanted"); W.settle()
local F = W.frame("DeathNoteFrame")
W.click(W.ru.area.leave); W.settle()
local out = W.R.Joined() == false
local page = D.texts(W, F)
check("one click on 'stop' with an open debt: still in, or a sentence about the debt",
  not out or page:find("Anton", 1, true) ~= nil or page:find("50", 1, true) ~= nil, "joined = " .. tostring(W.R.Joined()))
ns.FeudUI.ShowClaims(); W.tick(); W.settle()
local claims = D.texts(W, F)
check("Bounties > Claims still shows what I owe", claims:find("Anton", 1, true) ~= nil, (claims:match("[^\n]*" .. L.EMPTY_FCLAIMS_HEAD .. "[^\n]*") or "?"))
D.done("bedienung 02 aufhoeren schuld")
