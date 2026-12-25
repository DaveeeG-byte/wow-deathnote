-- hunt 200 bedienung 03: words on buttons of the main ways are cut with ordinary names: "Hide for me" on every poster of
-- the tab (80 units for a word that needs 117 in German), "Prepare letter" on the claim (the way to pay).
-- Run from the project root: luajit tests/jagd200/bedienung_03_wort_gekuerzt.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local hideCut, letterCut = {}, {}
for _, lang in ipairs(B.LANGS) do
  local W = B.world("notebook", lang, { gold = 500 })
  local L, ns = W.L, W.ns
  W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
  local b = W.P().enemy.reachHide
  if b:IsVisible() and b.text:IsTruncated() then hideCut[#hideCut + 1] = lang end
  W.press(L.REACHB_POST); W.type("50"); W.click(W.ui.post.go); W.settle()
  local t0 = W.B.OwnList()[1].t
  W.AM.epoch = W.AM.epoch + 300
  W.hear({ W.msg("Anton Wurst", "C", { "Berta Senf", B.KEY, t0 + 100, t0, 1434 }, "Berta Senf") }); W.settle()
  W.ui.OpenClaim(W.B.Claims()[1]); W.settle()
  for _, w in ipairs(W.ui.sheet.ways) do
    if w:IsVisible() and w.text:IsTruncated() then letterCut[#letterCut + 1] = lang .. " " .. w.text._text end
  end
end
check("'Hide for me' on the poster is whole in every language", #hideCut == 0, #hideCut .. " of " .. #B.LANGS .. ": " .. table.concat(hideCut, " "))
check("the three ways to pay are whole in every language", #letterCut == 0, table.concat(letterCut, ", "))
D.done("bedienung 03 wort gekuerzt")
