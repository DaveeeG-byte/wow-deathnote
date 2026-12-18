-- 1.10.0 input: the points around typing in the book (brief I1.4), with the client's focus model of the mock:
-- (a) a note on the poster survives a refresh while typed and is stored with Enter; (b) Esc in a field of a sheet
-- closes first the field, then the sheet, then the book, and the book is on the Esc list again afterwards; (c) typing
-- goes on when a fight starts; (d) an alarm that opens while typing takes no focus; (e) the game's key bindings are
-- blocked only while a box holds the focus: never after Enter, Esc or closing the book. Names made up.
-- Usage: luajit tests/ui/in1100_fokus_punkte.lua <project>
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check

local function onList(W, name)
  local n = 0
  for _, v in ipairs(W.G.UISpecialFrames) do if v == name then n = n + 1 end end
  return n
end
-- the client's Esc while no box holds the focus: every shown frame named in UISpecialFrames is hidden
local function esc(W)
  local list = {}
  for i, v in ipairs(W.G.UISpecialFrames) do list[i] = v end
  for _, n in ipairs(list) do
    local f = rawget(W.G, n)
    if f and f:IsShown() then f:Hide() end
  end
  W.tick(0.1)
end
local function boxEsc(W, box) box._scripts.OnEscapePressed(box); W.tick(0.1) end
local function combat(W, v)
  W.AM.inCombat, W.BM.combat = v, v
  W.AM.FireEvent(v and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
  W.tick(0.1)
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = X.world(code)
  local ns, BM = W.ns, W.BM
  local key = W.kill("Grimm", "Bart")
  W.open()
  local F, LP, RP, P = W.kit().Frames()
  local E = P.enemy

  -- (a) the note: typed, a refresh, still there and focused; Enter stores it
  ns.UI.ShowEnemy(key); W.tick()
  E.note:SetFocus()
  BM.Type(E.note, "campt am Steg")
  ns:Fire("GUILD_UPDATED"); W.tick(1)
  ns:Fire("ENEMY_UPDATED", key, "seen"); W.tick(1)
  check(code .. " (a) Notiz: nach Auffrischen Fokus und Text", E.note:HasFocus() and E.note:GetText() == "campt am Steg", E.note:GetText())
  E.note._scripts.OnEnterPressed(E.note); W.tick()
  check(code .. " (a) Notiz: Enter speichert", (ns.Store.Get(key).note or "") == "campt am Steg", ns.Store.Get(key).note)
  check(code .. " (e) nach Enter kein Fokus, Tasten frei", not BM.BindingsBlocked())

  -- (b) Esc: field, then sheet, then book; for every sheet with a field
  local sheets = {
    -- fix N2: the sheet Post a bounty is a short dialog: Esc in its field closes it at once
    { "Kopfgeld ausloben", function() ns.BountyUI.OpenPost(key) end, function() return RP.bountyPost end, true },
    { "Auf die Abschussliste", function()
        ns.UI.ShowEnemy(key); W.tick(); ns.UI.OpenRelease(key)
        local R = RP.release
        if R and R.edit then R.edit:SetFocus() end   -- (in RP.release the field is R.edit of its page)
      end, function() return RP.release end },
    { "Einlesen", function() ns.UI.OpenIO("import") end, function() return RP.io end },
  }
  for _, s in ipairs(sheets) do
    s[2](); W.tick()
    local box = BM.focus
    local sheet = s[3]()
    check(code .. " (b) " .. s[1] .. ": offen mit Fokus", box ~= nil and sheet ~= nil and sheet:IsShown(), box and "fokus" or "kein Fokus")
    if box then
      check(code .. " (e) " .. s[1] .. ": Tasten gesperrt beim Tippen", BM.BindingsBlocked())
      boxEsc(W, box)
      if s[4] then
        check(code .. " (b) " .. s[1] .. ": 1. Esc schliesst das Blatt in einem Schritt", not box:HasFocus() and not sheet:IsShown() and F:IsShown())
      else
        check(code .. " (b) " .. s[1] .. ": 1. Esc nimmt nur dem Feld den Fokus", not box:HasFocus() and sheet:IsShown() and F:IsShown())
      end
      check(code .. " (e) " .. s[1] .. ": danach Tasten frei", not BM.BindingsBlocked())
    end
    if not s[4] then esc(W) end
    check(code .. " (b) " .. s[1] .. ": 2. Esc schliesst das Blatt, das Buch bleibt", not sheet:IsShown() and F:IsShown()
      and ns.UI.Kit.state.panel == nil, tostring(ns.UI.Kit.state.panel))
    check(code .. " (b) " .. s[1] .. ": rechts wieder eine Seite", P:IsShown() or RP.empty:IsShown())
    W.tick(0.1)
    check(code .. " (b) " .. s[1] .. ": Buch wieder genau einmal auf der Esc-Liste", onList(W, "DeathNoteFrame") == 1
      and onList(W, "DeathNoteSheetEsc") == 0, onList(W, "DeathNoteFrame"))
    esc(W)
    check(code .. " (b) " .. s[1] .. ": 3. Esc schliesst das Buch", not F:IsShown())
    W.open()
  end
  -- the book closed while a sheet is open: Esc in the world eats nothing; open again: Esc closes the sheet first
  ns.BountyUI.OpenPost(key); W.tick()
  ns:Fire("TOGGLE_UI"); W.tick()
  check(code .. " (e) Buch zu mit offenem Blatt: kein Fokus haengt, Tasten frei", not F:IsShown() and not BM.BindingsBlocked())
  check(code .. " (b) Buch zu: Buch auf der Esc-Liste, Ersatz weg", onList(W, "DeathNoteFrame") == 1
    and not (rawget(W.G, "DeathNoteSheetEsc") and rawget(W.G, "DeathNoteSheetEsc"):IsShown()))
  W.open()
  esc(W)
  check(code .. " (b) wieder offen: Esc schliesst erst das Blatt", F:IsShown() and not RP.bountyPost:IsShown())
  W.tick(0.1)
  -- Esc in House Rules (no field) closes the book as before
  ns.UI.OpenPanel("settings"); W.tick()
  esc(W)
  check(code .. " (b) Hausordnung (ohne Feld): Esc schliesst das Buch wie bisher", not F:IsShown())
  W.open()
  ns.UI.ClosePanel(); W.tick()

  -- (c) a fight starts while typing the gold
  ns.BountyUI.OpenPost(key); W.tick()
  local gold = BM.focus
  BM.Type(gold, "1")
  combat(W, true)
  BM.Type(gold, "2")
  check(code .. " (c) im Kampf: Feld behaelt Fokus und Text", gold and gold:HasFocus() and gold:GetText() == "12", gold and gold:GetText())
  combat(W, false)

  -- (d) an alarm opens while typing
  ns.Alert.Test(); W.tick(1)
  check(code .. " (d) Alarm nimmt den Fokus nicht", BM.focus == gold and gold:HasFocus() and gold:GetText() == "12")
  local pop = W.popup()
  check(code .. " (d) der Alarm ist wirklich da", pop ~= nil and pop:IsShown())

  -- (e) closing the book while typing: no focus hangs
  ns:Fire("TOGGLE_UI"); W.tick()
  check(code .. " (e) Buch zu beim Tippen: kein Fokus, Tasten frei", not F:IsShown() and BM.focus == nil and not BM.BindingsBlocked())

  -- (hunt O5 a) a real change of view while typing in the note: the poster is hidden at the end of the pass (it must
  -- never lie over the Death Log); the focus goes with it
  W.open()
  ns.UI.SetFilter("wanted"); W.tick()
  ns.UI.ShowEnemy(key); W.tick()
  E.note:SetFocus()
  BM.Type(E.note, "x")
  -- the rap sheet (its own file shows, nothing of a module hides the poster for it)
  ns.UI.Kit.state.filter = "record"
  ns.UI.Refresh(); W.tick()
  check(code .. " (O5 a) echter Ansichtswechsel beim Tippen: Plakat versteckt", ns.UI.Kit.state.filter == "record"
    and not E:IsShown() and not E.note:HasFocus(), "filter=" .. tostring(ns.UI.Kit.state.filter) .. " plakat=" .. tostring(E:IsShown()))
  ns.UI.SetFilter("wanted"); W.tick()

  -- (hunt O5 b) the digit filter of the gold field holds without the client's SetNumeric (the only barrier then)
  ns.BountyUI.OpenPost(key); W.tick()
  local g2 = RP.bountyPost.gold
  g2._numeric = false
  g2:SetText("")
  BM.Type(g2, "7x5")
  check(code .. " (O5 b) Ziffernfilter ohne SetNumeric: nur Ziffern", g2:GetText() == "75", g2:GetText())
  if BM.focus then BM.focus:ClearFocus() end
  ns.UI.ClosePanel(); W.tick()

  local n, er = W.errs()
  check(code .. ": keine Fehler", n == 0, er)
end

X.done("in1100_fokus_punkte")
