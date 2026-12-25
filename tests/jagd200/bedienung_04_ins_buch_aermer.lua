-- hunt 200 bedienung 04: "Into my own book" on a poster of the tab makes the poster poorer: class, level, guild, the
-- number of victims and the zones are gone (the entry is made by hand without what the list knows), the photo loses his
-- class, and the tab offers neither "Undo" nor "Strike".
-- Run from the project root: luajit tests/jagd200/bedienung_04_ins_buch_aermer.lua
-- (changed by the fixer: Undo stands for 8 seconds as in the whole book, W.settle() is longer: it is looked for before that)
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 500 })
local L, ns = W.L, W.ns
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
local RP = W.RP()
local before = D.texts(W, RP)
check("setup: the poster shows level, class, guild, victims, zone", before:find("Stufe 60", 1, true) and before:find("Schurke", 1, true)
  and before:find("Nacht", 1, true) and before:find("10 Opfer", 1, true) and W.button("Zone 1434") ~= nil)
local photo = W.P().enemy.current
W.press(L.ACT_TO_OWN_BOOK); W.tick(1)
check("a way back on this page (undo or strike)", W.button(L.ACT_UNDO) ~= nil or W.button(L.ACT_STRIKE) ~= nil)
W.settle()
check("Undo leaves after its seconds, as everywhere", W.button(L.ACT_UNDO) == nil and W.button(L.ACT_REVENGE) ~= nil)
local after = D.texts(W, RP)
local e = ns.Store.Get(B.KEY)
check("setup: he is in my book now, the tab is still open", e ~= nil and ns.UI.Kit.state.filter == "reach")
check("the entry knows his class and level", e.class == "ROGUE" and e.level == 60, tostring(e.class) .. " / " .. tostring(e.level))
check("the poster still shows level and class", after:find("Stufe 60", 1, true) ~= nil and after:find("Schurke", 1, true) ~= nil)
check("the poster still shows his guild", after:find("Nacht", 1, true) ~= nil)
check("the poster still shows where he strikes", W.button("Zone 1434") ~= nil, "now: " .. tostring(W.button(L.FILE_EMPTY or "Keine Taten vermerkt.") and "Keine Taten vermerkt." or "?"))
W.click(W.rows()[1], "RightButton")
check("later on the menu strikes him", W.pick(L.ACT_STRIKE))
D.done("bedienung 04 ins buch aermer")
