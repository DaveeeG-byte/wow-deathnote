-- Hunt 200 funktion 03 (mittel): clicks. Book open, tab "In Reichweite", the poster of a most wanted player lies open:
--   1. "Kopfgeld fuer alle" (the sheet "Kopfgeld auf Taeter Lamm" opens on the right page)
--   2. "Nicht mehr mitmachen" (the foot of the left page, still visible and clickable)
-- Now the player takes part no longer, but the sheet stays on the right page with its field, the quick amounts and the
-- button "Ausloben"; pressing it does nothing and says nothing. The same after "/dn realm beta off": the tab is gone,
-- the book stands on "Gesucht", the sheet of the part that is off still lies over the right page.
-- (UI.lua hides RP.reachPost only in its own clearing of the right page; RealmUI.lua does not call it on REALM_STATE.)
-- luajit tests/jagd200/funktion_03_blatt_bleibt.lua
-- (changed by the fixer: the button moved to the page Rules; the case itself is reached by SetJoin from outside)
local root = (arg[0]:match("^(.*)/tests/jagd200/") or ".")
arg[0], arg[1] = root .. "/tests/ui/funktion_03_blatt_bleibt.lua", root
local B = dofile(root .. "/tests/ui/_reachb200.lua")
local check = B.check
local function leave(W)
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "Button" and f:IsVisible() and f.text and f.text._text == W.L.REACH_LEAVE then return f end
  end
end
local function opened()
  local W = B.world("notebook", "deDE", { me = "Berta Senf" })
  W.ns:Fire("TOGGLE_UI"); W.tick()
  W.click(W.tab("reach")); W.settle()
  W.press(W.L.REACHB_POST)
  check("Vorbedingung: das Blatt liegt offen", W.ui.post:IsVisible())
  return W
end

local W = opened()
check("der Knopf liegt nicht mehr neben dem offenen Blatt (Seite Regeln)", leave(W) == nil)
W.click(W.ru.area.rules); W.settle()
check("Regeln: das Blatt geht zu", not W.ui.post:IsVisible())
W.click(leave(W)); W.tick(1); W.settle()
check("Vorbedingung: macht nicht mehr mit", W.R.Joined() == false)
W = opened()
W.R.SetJoin(false); W.tick(1); W.settle()      -- (from outside, while the sheet lies open)
check("Vorbedingung: macht nicht mehr mit", W.R.Joined() == false)
check("nach 'Nicht mehr mitmachen' liegt kein Blatt 'Kopfgeld auf X' mehr offen", not W.ui.post:IsVisible(), (W.words():gsub("\n", " | ")):sub(1, 120))

W = opened()
W.ns.HandleSlash("realm beta off"); W.tick(1); W.settle()
check("Vorbedingung: Schalter aus, Reiter weg, Buch auf Gesucht", not W.R.Available() and not W.tab("reach"):IsVisible() and W.ns.UI.Kit.state.filter == "wanted")
check("nach '/dn realm beta off' liegt kein Blatt des Realm-Teils mehr offen", not W.ui.post:IsVisible(), (W.words():gsub("\n", " | ")):sub(1, 120))
B.done("funktion_03_blatt_bleibt")
