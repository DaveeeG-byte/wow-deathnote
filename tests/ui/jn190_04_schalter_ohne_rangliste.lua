-- jn04: update while the game runs: the new files Payday.lua, Ranking.lua and BountyUI.lua are not in the client's file
-- list until it restarts. The book works (no error, no view "Ranking"), but House Rules, sheet Register, still shows
-- the switch "Share my rank with guild and friends" (on), although nothing is shared without Ranking.lua.
-- usage: luajit jn04_schalter_ohne_rangliste.lua <project>   (exit 1 while the bug stands)
local WT = (arg[1] or "."):gsub("/+$", "")
local J = dofile(WT .. "/tests/ui/_mv164.lua"); J.WT = WT
local req = require
_G.require = function(name)
  local m = req(name)
  if name == "mock_wow" and type(m) == "table" and type(m.FILES) == "table" then
    for i = #m.FILES, 1, -1 do if m.FILES[i] == "Payday.lua" or m.FILES[i] == "Ranking.lua" then table.remove(m.FILES, i) end end
  end
  return m
end
local db = { version = 5, settings = { welcomed = true, firstRun = "done", lang = "deDE", news180 = true, news171 = true, news170 = true,
  news164 = true, news160 = true, news150 = true, news140 = true }, enemies = {}, deaths = {},
  ledger = { v = 1, victims = {}, log = {}, acc = { r = 0, e = 300, j = 0, s = 0 }, mood = { r = 0, e = 300, j = 0, s = 0 }, n = 50,
    counted = 50, tier = 7, path = "e" } }
local W = J.world("deDE", { db = db, skip = { ["BountyUI.lua"] = true } })
_G.require = req
local ns, L, BM = W.ns, W.ns.L, W.BM
J.check("Vorbedingung: Zwischenstand (kein Ranking, kein BountyUI)", ns.Ranking == nil and ns.BountyUI == nil)
W.tick(40)
ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
ns.UI.OpenPanel("settings"); W.tick(); W.settle()
local function visible(text)
  for _, f in ipairs(BM.frames) do
    if f.IsVisible and f:IsVisible() and f._text == text then return f end
  end
end
local tab = visible(L.SHEET_RECORD)
J.check("Vorbedingung: Hausordnung offen, Blatt Register da", tab ~= nil)
local b = tab
while b and not (b._scripts and b._scripts.OnClick) do b = b._parent end
if b then b._scripts.OnClick(b, "LeftButton"); W.tick(); W.settle() end
J.check("Vorbedingung: Blatt Register gezeigt", visible(L.OPT_LEDGER) ~= nil)
J.check("kein Schalter 'Meinen Rang teilen' ohne Rangliste", visible(L.OPT_SHARE_RANK) == nil, L.OPT_SHARE_RANK)
J.check("kein Fehler", #W.AM.errors == 0, W.AM.errors[1])
J.done()
