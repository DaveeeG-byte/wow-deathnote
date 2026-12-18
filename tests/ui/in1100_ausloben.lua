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
  -- Grip.lua is a logic file (the client's own unit functions): loaded as tests/mock_wow loads them
  if not ns.Grip then assert(loadfile(DIR .. "/DeathNote/Grip.lua"))("DeathNote", ns); ns.Grip.SetNames() end
  BM.measure = true
  local F = ns.F
  local key = W.kill("Grimm", "Bart")
  W.open()
  local _, LP, RP, P = W.kit().Frames()
  local E = P.enemy
  ns.UI.ShowEnemy(key); W.tick()
  local B = E.postBounty
  check(code .. " Plakat: Knopf unter dem Foto sichtbar", B ~= nil and B:IsVisible(), B and tostring(B:IsShown()))
  check(code .. " Plakat: Wort sagt ausloben", B and B.text:GetText() == L.POSTER_WORD_POST, B and B.text:GetText())
  -- fix N1: the word stands left of the keyword over the value, inside the poster's margin, not on the value
  local bl, bb, br, bt = BM.RectUI(B)
  local ll, lb, lr, lt = BM.RectUI(E.bountyLabel)
  local pl = BM.RectUI(E)
  local _, _, _, vt = BM.RectUI(E.bounty)
  check(code .. " Plakat: Wort links neben dem Kennwort des Werts", bl and ll and br <= ll + 0.5 and bl >= pl + 17.5
    and math.abs((bb + bt) / 2 - (lb + lt) / 2) < 3 and bb >= vt - 2,
    ("wort %s..%s/%s..%s kennwort %s..%s/%s..%s wert oben %s"):format(bl, br, bb, bt, ll, lr, lb, lt, tostring(vt)))
  check(code .. " Plakat: Wort ist unterstrichen (Verweis)", B.ul ~= nil and B.ul:IsShown())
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
  check(code .. " Plakat: Wort sagt aendern", B.text:GetText() == L.POSTER_WORD_CHANGE, B.text:GetText())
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

  -- (hunt JN4) Enter in the name with the gold empty: on to the gold like Tab, no red line, the name not marked
  ns.BountyUI.OpenPost(); W.tick()
  BM.Type(R.name, "Neuer Kerl")
  local marked = 0
  local hl = R.name.HighlightText
  R.name.HighlightText = function(self, ...) marked = marked + 1; return hl(self, ...) end
  R.name._scripts.OnEnterPressed(R.name); W.tick()
  R.name.HighlightText = nil
  check(code .. " Enter im Namen ohne Gold: weiter ins Gold, keine rote Zeile, Name nicht markiert", R:IsShown()
    and BM.focus == R.gold and (R.msg._text or "") == "" and marked == 0 and R.name:GetText() == "Neuer Kerl")
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()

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
  check(code .. " Abschussliste: Wort da, auch wenn alle Linien belegt sind", B:IsVisible() and B.bountyKey == "Frei-Wild", tostring(full))
  W.click(B)
  check(code .. " Abschussliste: Blatt mit dem Namen", R:IsShown() and R.name:GetText() == "Frei Wild", R.name:GetText())
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()

  -- the sheet of a sighting (Wanted > Seen, FeudUI.lua) has had "Post a bounty" since 1.9.0: it opens the same sheet
  local FD = ns.FeudUI
  if FD and FD.SeenBounty then
    FD.SeenBounty({ key = key }); W.tick()
    check(code .. " Gesehen: Kopfgeld ausloben oeffnet dasselbe Blatt", R:IsShown() and R.name:GetText() == "Grimm Bart" and BM.focus == R.gold)
    if BM.focus then BM.focus:ClearFocus() end
    ns.UI.ClosePanel(); W.tick()
  else
    check(code .. " Gesehen: FeudUI.SeenBounty da", false)
  end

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

  -- the key binding "Bounty on my target" (fix N3): book on the tab Bounties with the sheet for the hostile target,
  -- without a target the sheet empty with the keyboard in the name; also in combat (the book is no protected frame)
  check(code .. " Taste: Bindings.xml kennt DEATHNOTE_BOUNTY", (function()
    local h = io.open(DIR .. "/DeathNote/Bindings.xml"); local t = h:read("*a"); h:close()
    return t:find('DeathNote_Binding("BOUNTY")', 1, true) ~= nil end)())
  check(code .. " Taste: Name im Tastenfenster", rawget(W.G, "BINDING_NAME_DEATHNOTE_BOUNTY") == L.BIND_BOUNTY or rawget(_G, "BINDING_NAME_DEATHNOTE_BOUNTY") == L.BIND_BOUNTY)
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()
  ns:Fire("TOGGLE_UI"); W.tick()
  W.AM.AddEnemy("target", { name = "Grimm", surname = "Bart", guid = "Player-93-GrimmBart", class = "MAGE", level = 40 })
  W.AM.inCombat, BM.combat = true, true
  (rawget(W.G, "DeathNote_Binding") or _G.DeathNote_Binding)("BOUNTY")
  -- the key that opened the sheet is no letter in the field: right after the key press no field holds the keyboard
  -- (the client would write the key's character into it), one frame later the gold does
  check(code .. " Taste: im selben Tastendruck noch kein Feld mit Fokus", BM.focus == nil and BM.Type(R.gold, "b") == false)
  W.tick()
  check(code .. " Taste mit Ziel (im Kampf): Buch, Reiter Kopfgeld, Blatt mit Name, Fokus im Gold", W.kit().Frames():IsShown()
    and ns.UI.Kit.state.filter == "bounty" and R:IsShown() and R.name:GetText() == "Grimm Bart" and BM.focus == R.gold, R.name:GetText())
  W.AM.inCombat, BM.combat = false, false
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()
  W.AM.units.target = nil
  (rawget(W.G, "DeathNote_Binding") or _G.DeathNote_Binding)("BOUNTY")
  check(code .. " Taste ohne Ziel: im selben Tastendruck noch kein Fokus", BM.focus == nil)
  W.tick()
  check(code .. " Taste ohne Ziel: Blatt leer, Fokus im Namen", R:IsShown() and R.name:GetText() == "" and BM.focus == R.name)
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()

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
