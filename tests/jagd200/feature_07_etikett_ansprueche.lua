-- Hunt 200 (feature), finding 7 (low): the label "Who sees this?" (brief C1, point 7: only where it is surely true,
-- else leave it out). In the view Bounties the list holds the claims on my own bounty and what I earned: only the
-- shooter and I know of those. The foot of the page still says "Everybody in your reach sees this".
-- Run: luajit tests/jagd200/feature_07_etikett_ansprueche.lua   (from the repository root)
-- Red while the label stands under a list with private rows.
arg[0] = "tests/ui/x.lua"
package.path = "tests/?.lua;tests/ui/?.lua;" .. package.path
local B = dofile("tests/ui/_reachb200.lua")
local W = B.world("notebook", "deDE", { me = "Berta Senf" })
local L = W.L
local t0 = _G.time()
W.B.Post(B.KEY, 50)
W.AM.epoch = W.AM.epoch + 300
W.hear({ W.msg("Dora Lang", "C", { "Berta Senf", B.KEY, t0 + 200, t0, 1434 }, "Berta Senf") })
W.view()
local private = 0
for _, r in ipairs(W.brows()) do if r.item.kind == "claim" or r.item.kind == "earned" then private = private + 1 end end
local A = W.ru.area
local shown = A.sees:IsVisible() and A.sees.text._text == L.REACH_SEES
print("private rows in the list: " .. private .. ", label shown: " .. tostring(shown) .. " (" .. tostring(A.sees.text._text) .. ")")
if private > 0 and shown then print("FAIL: \"" .. L.REACH_SEES .. "\" stands under a list with a claim only the shooter and I know of"); os.exit(1) end
if private == 0 then print("FAIL: the test built no claim"); os.exit(2) end
print("ok"); os.exit(0)
