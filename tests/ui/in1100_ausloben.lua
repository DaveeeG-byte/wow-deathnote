-- 1.10.0 input (I2): one way to post a bounty, the same everywhere. The button under the poster's photo ("Post a
-- bounty", with an own one "Change bounty"), the click on the value, the bounty line, the row menu and the right click
-- on the poster all open the sheet of BountyUI.lua with the name set and the focus in the gold; the poster's own small
-- field stays hidden. The sheet: the target in the head, a framed gold field with a pale "50" while empty, digits only,
-- quick picks 10 · 50 · 100 · 500, the button says what happens ("Post 50g", "Change to 50g"), "Take yours back" with
-- an own bounty. Enter posts: the chat line and the view Posted with the target. /dn bounty <name> opens the sheet,
-- /dn bounty <name> <gold> still posts at once. Without BountyUI.lua the poster's field is the way (with I1's fix).
-- Names made up. Usage: luajit tests/ui/in1100_ausloben.lua <project>
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check

local function ohneWelt(code)
  local open = io.open
  io.open = function(p, ...)
    if type(p) == "string" and p:find("BountyUI.lua", 1, true) then return nil end
    return open(p, ...)
  end
  local ok, W = pcall(X.world, code)
  io.open = open
  assert(ok, W)
  return W
end

local function menuItem(W, label)
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "Button" and f.text and f.text._text == label and f:IsVisible() and f._scripts.OnClick then return f end
  end
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, L, BM = W.ns, W.L, W.BM
  BM.measure = true
  local F = ns.F
  local key = W.kill("Grimm", "Bart")
  W.open()
  local _, LP, RP, P = W.kit().Frames()
  local E = P.enemy
  ns.UI.ShowEnemy(key); W.tick()
  local B = E.postBounty
  check(code .. " Plakat: Knopf unter dem Foto sichtbar", B ~= nil and B:IsVisible(), B and tostring(B:IsShown()))
  check(code .. " Plakat: Knopf sagt Kopfgeld ausloben", B and B.text:GetText() == L.ACT_BOUNTY, B and B.text:GetText())
  -- the button stands in the column of the details, after the last one, above the word over the value
  local bl, bb, br, bt = BM.RectUI(B)
  local il = BM.RectUI(E.info[1])
  local _, _, _, lt = BM.RectUI(E.bountyLabel)
  local lowest
  for i = 1, 4 do
    if E.info[i]:IsShown() and (E.info[i]:GetText() or "") ~= "" then local _, b0 = BM.RectUI(E.info[i]); lowest = b0 end
  end
  check(code .. " Plakat: Knopf unter den Angaben, ueber dem Wort des Werts", bl and il and math.abs(bl - il) < 0.5
    and (not lowest or bt <= lowest) and lt and bb >= lt - 0.5,
    ("knopf %s..%s letzte Zeile unten %s wort oben %s"):format(tostring(bb), tostring(bt), tostring(lowest), tostring(lt)))
  -- the button opens the sheet: name in the head, focus in the gold, the poster's field stays hidden
  W.click(B)
  local R = RP.bountyPost
  check(code .. " Knopf oeffnet das Blatt", R ~= nil and R:IsShown() and ns.UI.Kit.state.panel == "bounty")
  check(code .. " Blatt: Ziel im Kopf", R and R.head:GetText() == F(L.BU_POST_HEAD_ON, { name = "Grimm Bart" }), R and R.head:GetText())
  check(code .. " Blatt: Name vorbelegt", R and R.name:GetText() == "Grimm Bart", R and R.name:GetText())
  check(code .. " Blatt: Fokus im Goldfeld", BM.focus == R.gold)
  check(code .. " Plakat-Feld bleibt zu", not E.bountyEdit:IsShown())
  check(code .. " Goldfeld: Rahmen (Flaeche)", R.goldFrame and R.goldFrame._bd ~= nil and R.goldFrame:IsVisible())
  check(code .. " Goldfeld: blasser Platzhalter 50 bei leerem Feld", R.hint:IsVisible() and R.hint:GetText() == "50")
  check(code .. " Knopf ohne Betrag: Ausloben", R.go.text:GetText() == L.BU_POST_GO, R.go.text:GetText())
  check(code .. " kein Zuruecknehmen ohne eigenes", not R.take:IsShown())
  -- digits only
  BM.Type(R.gold, "5a0")
  check(code .. " Goldfeld nimmt nur Ziffern", R.gold:GetText() == "50", R.gold:GetText())
  check(code .. " Platzhalter weg beim Tippen", not R.hint:IsShown())
  check(code .. " Knopf folgt dem Feld: 50g ausloben", R.go.text:GetText() == F(L.BU_POST_GO_GOLD, { gold = F(L.MONEY_GOLD, { count = 50 }) }),
    R.go.text:GetText())
  -- quick picks
  check(code .. " Schnellwahl 10 50 100 500", #R.quick == 4 and R.quick[1].gold == 10 and R.quick[4].gold == 500 and R.quick[3]:IsVisible())
  W.click(R.quick[3])
  check(code .. " Schnellwahl fuellt das Feld, Fokus bleibt", R.gold:GetText() == "100" and BM.focus == R.gold, R.gold:GetText())
  -- Enter posts: chat line, view Posted with the target marked
  local chat0 = #W.AM.chat
  R.gold._scripts.OnEnterPressed(R.gold); W.tick()
  check(code .. " Enter setzt", ns.Guild.OwnBounty(key) == 100, ns.Guild.OwnBounty(key))
  check(code .. " Bestaetigung als Chatzeile", #W.AM.chat > chat0)
  check(code .. " danach Ausgelobt mit dem Ziel", ns.UI.Kit.state.filter == "bounty" and ns.BountyUI.view == "posted"
    and ns.BountyUI.sel == key and not R:IsShown())
  check(code .. " nach Enter kein Fokus", BM.focus == nil)

  -- with an own bounty: "Change bounty", "Change to 100g", "Take yours back"
  ns.UI.ShowEnemy(key); W.tick()
  check(code .. " Plakat: Knopf sagt Kopfgeld aendern", B.text:GetText() == L.POSTER_BOUNTY_CHANGE, B.text:GetText())
  W.click(B)
  check(code .. " Blatt: eigener Betrag im Feld", R.gold:GetText() == "100", R.gold:GetText())
  check(code .. " Knopf: Auf 100g aendern", R.go.text:GetText() == F(L.BU_POST_CHANGE_GOLD, { gold = F(L.MONEY_GOLD, { count = 100 }) }),
    R.go.text:GetText())
  check(code .. " Zuruecknehmen als eigener Knopf", R.take:IsVisible() and R.take.text:GetText() == L.BU_TAKEBACK)
  local gl, _, gr = BM.RectUI(R.go)
  local tl, _, tr = BM.RectUI(R.take)
  local kl, _, kr = BM.RectUI(R.back)
  check(code .. " drei Knoepfe ohne Ueberlappung", gr <= tl and tr <= kl, ("%s %s %s %s %s %s"):format(gl, gr, tl, tr, kl, kr))
  W.click(R.take)
  check(code .. " Zuruecknehmen nimmt es zurueck", ns.Guild.OwnBounty(key) == nil)
  -- 0 still takes back (the old way stays)
  ns.Guild.SetBounty(key, 40); W.tick()
  ns.BountyUI.OpenPost(key); W.tick()
  R.gold:SetText("0"); R.gold._scripts.OnEnterPressed(R.gold); W.tick()
  check(code .. " 0 nimmt weiter zurueck", ns.Guild.OwnBounty(key) == nil)

  -- every other way opens the same sheet
  local function way(name, fn)
    ns.UI.SetFilter("wanted"); W.tick()
    ns.UI.ShowEnemy(key); W.tick()
    fn()
    W.tick()
    check(code .. " " .. name .. " oeffnet das Blatt mit Fokus im Gold", R:IsShown() and BM.focus == R.gold
      and R.name:GetText() == "Grimm Bart" and not E.bountyEdit:IsShown())
    if BM.focus then BM.focus:ClearFocus() end
    ns.UI.ClosePanel(); W.tick()
  end
  way("Klick auf den Wert", function() W.click(E.bountyHit) end)
  way("Kopfgeld-Zeile", function() if E.bountyLineHit._scripts.OnClick then E.bountyLineHit._scripts.OnClick(E.bountyLineHit) end end)
  way("Rechtsklick am Plakat", function() E._scripts.OnMouseUp(E, "RightButton"); W.tick(); W.click(menuItem(W, L.ACT_BOUNTY)) end)
  way("Zeilenmenue", function()
    local row
    for _, r in ipairs(W.rows()) do if r.item and r.item.key == key then row = r end end
    ns.UI.Kit.UX.RowMenu(row, row); W.tick(); W.click(menuItem(W, L.ACT_BOUNTY))
  end)

  -- the hit list's poster: the button too
  W.gmsg(W.P.EncodeHunt({ key = "Frei-Wild", display = "Frei Wild", class = "ROGUE", level = 40, t = _G.time(), by = "Kollege Wurst", why = "x" }))
  W.tick(2)
  ns.UI.ShowHunts("Frei-Wild"); W.tick()
  -- the button only takes a free ruled line: here every line of the details is taken (it stays hidden, the row
  -- menu is the way); with a free line it opens the sheet like on the own poster
  local full = true
  for i = 1, 4 do if (E.info[i]:GetText() or "") == "" then full = false end end
  check(code .. " Abschussliste: Knopf da, oder alle Linien belegt", (B:IsVisible() and B.bountyKey == "Frei-Wild") or (not B.free and not B:IsShown()), tostring(full))
  if B:IsVisible() then W.click(B) else ns.BountyUI.OpenPost("Frei-Wild"); W.tick() end
  check(code .. " Abschussliste: Blatt mit dem Namen", R:IsShown() and R.name:GetText() == "Frei Wild", R.name:GetText())
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()

  -- a pardoned entry: no button (no bounty allowed)
  local k2 = W.kill("Milde", "Gnade")
  ns.Store.Get(k2).status = "pardoned"
  ns.UI.SetFilter("wanted"); W.tick()
  ns.UI.ShowEnemy(k2); W.tick()
  check(code .. " Begnadigt: kein Knopf", not (E.current and E.current.key == k2) or not B:IsShown())

  -- /dn bounty <name> opens the sheet, with an amount it posts at once
  ns:Fire("TOGGLE_UI"); W.tick()
  ns.HandleSlash("bounty Grimm Bart"); W.tick()
  check(code .. " /dn bounty Name: Buch auf, Reiter Kopfgeld, Blatt mit Name", ns.F and W.kit().Frames():IsShown()
    and ns.UI.Kit.state.filter == "bounty" and R:IsShown() and R.name:GetText() == "Grimm Bart" and BM.focus == R.gold)
  check(code .. " /dn bounty Name: nichts zurueckgenommen oder gesetzt", ns.Guild.OwnBounty(key) == nil)
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()
  ns.HandleSlash("bounty Grimm Bart 30"); W.tick()
  check(code .. " /dn bounty Name Gold: setzt sofort", ns.Guild.OwnBounty(key) == 30)
  ns.HandleSlash("bounty Grimm Bart 0"); W.tick()
  check(code .. " /dn bounty Name 0: nimmt zurueck", ns.Guild.OwnBounty(key) == nil)

  local n, er = W.errs()
  check(code .. ": keine Fehler", n == 0, er)
end

-- without BountyUI.lua: the poster's own field, protected by I1
do
  local W = ohneWelt("deDE")
  local key = W.kill("Grimm", "Bart")
  W.open()
  local P = select(4, W.kit().Frames())
  local E = P.enemy
  W.ns.UI.ShowEnemy(key); W.tick()
  check("ohne BountyUI: Knopf da", E.postBounty:IsVisible())
  W.click(E.postBounty)
  check("ohne BountyUI: Knopf oeffnet das Feld am Plakat", E.bountyEdit:IsShown() and W.BM.focus == E.bountyEdit)
  W.BM.Type(E.bountyEdit, "25")
  W.ns:Fire("GUILD_UPDATED"); W.tick(1)
  E.bountyEdit._scripts.OnEnterPressed(E.bountyEdit); W.tick()
  check("ohne BountyUI: setzt nach einer Auffrischung", W.ns.Guild.OwnBounty(key) == 25)
  local n, er = W.errs()
  check("ohne BountyUI: keine Fehler", n == 0, er)
end

X.done("in1100_ausloben")
