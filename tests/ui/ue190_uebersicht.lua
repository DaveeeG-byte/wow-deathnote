-- 1.9.0 overview (package 2, section A): the file of the Rap Sheet (four account lines, the ladder of ten ranks, the
-- notches above rank 10, the award given last, the word "Latest kills" as a link), a new rank and a new notch as an
-- event (stamp, sound of the stock, click opens the Rap Sheet, chat line, waits in combat), the rank in the minimap
-- tooltip and in the chat line after a kill, and the guild tab (the hit list always a view, the word "Chronik" as a
-- second door to the ribbon's pages, the clickable status line, the gear, the button "recommend" on the empty page,
-- the tooltip of the search field). Real logic; names made up.
-- Usage: luajit tests/ui/ue190_uebersicht.lua [project folder]
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1
  else bad = bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local GUILD = "Die Rostigen Nägel"
local ME = "Player-93-0000AAAA"
-- a world with the real logic and the book; sum: honour points of a stored rap sheet; guild: in a guild
local function world(code, opt)
  opt = opt or {}
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code or "deDE"
  local files = {}
  for _, f in ipairs(AM.Files()) do files[#files + 1] = f end
  files[#files + 1] = "Share.lua"
  local db = opt.db
  if not db and opt.sum then
    db = { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
      ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = opt.sum - 4, j = 0, s = 0 },
        mood = { r = 4, e = opt.sum - 4, j = 0, s = 0 }, n = 80, counted = 80, tier = opt.tier or 1, path = "e",
        awards = opt.awards } }
    if opt.guildView then db.settings.ui = { guildView = opt.guildView } end
  end
  local ns = AM.Load({ noLogin = true, files = files, db = db,
    before = function() if opt.guild ~= false then AM.units.player.guild = GUILD end end })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua", "Humor.lua" }) do
    BM.Load(ADDON .. "/" .. f, ns)
  end
  local W = { AM = AM, BM = BM, G = BM.G, ns = ns, sent = {} }
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  AM.units.player.level = 40
  _G.SendChatMessage = function(text, ch) W.sent[#W.sent + 1] = { text = text, ch = ch } end
  _G.IsInRaid, _G.IsInGroup = function() return false end, function() return false end
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  function W.msg(sender, text) AM.FireEvent("CHAT_MSG_ADDON", "DeathNote", text, "GUILD", sender .. "-Forever") end
  function W.click(b, mouse) if b then b._scripts.OnClick(b, mouse or "LeftButton") end; W.tick() end
  function W.enter(f) BM.G.GameTooltip._lines = {}; BM.G.GameTooltip._text = nil; f._scripts.OnEnter(f); W.tick() end
  function W.tip() local t = { BM.G.GameTooltip._text }; for _, l in ipairs(BM.G.GameTooltip._lines or {}) do t[#t + 1] = l end return t end
  function W.find(pred) for _, f in ipairs(BM.frames) do if pred(f) then return f end end end
  function W.text(s) return W.find(function(f) return f._text == s and f:IsVisible() end) end
  function W.said(s) local n = 0; for _, l in ipairs(AM.chat) do if type(l) == "string" and l:find(s, 1, true) then n = n + 1 end end return n end
  local plate = 0
  -- one yellow kill (3 honour) on a new victim
  function W.kill(name)
    plate = plate + 1
    local o = { name = name, surname = "Ast" .. plate, level = 40, guid = "Player-93-" .. name .. plate }
    AM.AddEnemy("nameplate" .. plate, o)
    AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate)
    AM.FireEvent("PARTY_KILL", ME, o.guid)
    W.tick(0.1)
  end
  ns:Fire("TOGGLE_UI"); W.tick(30); W.settle()
  return W
end
local function has(t, s)
  for _, l in ipairs(t) do if type(l) == "string" and l:find(s, 1, true) then return true end end
  return false
end
local function record(W) W.ns.UI.ShowRecord(); W.tick(); W.settle() end

------------------------------------------------------------------------
-- U1, U4: the file at 1399 and at 2000 points (notches), the four account lines, "Latest kills"
------------------------------------------------------------------------
local W = world("deDE", { sum = 1399, tier = 10 })
record(W)
check("U1 1399: Zahl bis zur naechsten Kerbe", W.text("1399 / 1500") ~= nil)
check("U1 1399: noch 101 Punkte bis zur naechsten Kerbe", W.text("noch 101 Punkte bis zur nächsten Kerbe") ~= nil)
check("U1 1399: kein Satz Hoechster Rang erreicht auf der Seite", W.text("Höchster Rang erreicht.") == nil)
check("U4 vier Kontenzeilen in fester Reihenfolge", (function()
  local want = { "Ehre 1395 · ", "Jagd 0 · ", "Schutz 0 · ", "Verruf 4 · " }
  local ys = {}
  for i, w in ipairs(want) do
    local f = W.find(function(f) return type(f._text) == "string" and f._text:sub(1, #w) == w and f:IsVisible() end)
    if not f then return false end
    local _, b = W.BM.RectUI(f)
    ys[i] = b
  end
  return ys[1] > ys[2] and ys[2] > ys[3] and ys[3] > ys[4]
end)())
check("U4 Kontenzeile nennt, wofuer (eigener kurzer Satz, 1.9.0 B)", W.find(function(f)
  return f._text == "Ehre 1395 · Kills auf deiner Stufe, Rache" end) ~= nil)
-- 1.9.0 B (orchestrator's look at the pictures): nothing on the file is cut, in any of the 21 languages
do
  local cut = {}
  for _, code in ipairs({ "deDE", "enUS", "csCZ", "ruRU", "frFR", "huHU", "fiFI", "ptBR", "plPL", "zhCN", "koKR" }) do
    local WX = world(code, { sum = 2010, tier = 10, awards = { first_entry = 1, receipt = 2, david = 3, same_day = 4 } })
    WX.ns.UI.ShowRecord(); WX.tick(); WX.settle()
    for _, f in ipairs(WX.BM.frames) do
      if f._kind == "FontString" and f:IsVisible() and f.IsTruncated and f:IsTruncated() and type(f._text) == "string"
        and WX.BM.RectUI(f) and (WX.BM.RectUI(f)) > 440 then
        cut[#cut + 1] = code .. ": " .. f._text
      end
    end
  end
  check("Akte: nichts abgeschnitten (11 Sprachen)", #cut == 0, table.concat(cut, " | "))
end
check("U4/U14 Wort Letzte Kills statt Mehr anzeigen, rote Tinte", (function()
  local f = W.find(function(f) return f._text == "Letzte Kills" and f:IsVisible() and f._parent and f._parent.ul end)
  return f and f._parent.ul:IsShown() and W.text("Mehr anzeigen") == nil
end)())
check("U2 Leiter RAENGE 10/10", W.text("10/10") ~= nil and W.text("R Ä N G E") ~= nil)
W = world("deDE", { sum = 2000, tier = 10 })
record(W)
check("U1 2000: Rang 10 · Weg: Ehre · 3 Kerben", W.text("Rang 10 · Weg: Ehre · 3 Kerben") ~= nil)
check("U1 2000: 2000 / 2250", W.text("2000 / 2250") ~= nil)
check("U5 Minimap-Tooltip: Rang, Kerben und Weg zur naechsten", (function()
  local mm = W.G.DeathNoteMinimapButton
  if not (mm and mm._scripts.OnEnter) then return false end
  W.enter(mm)
  return has(W.tip(), "Legende der Arena ohne Arena · 3 Kerben · noch 250 Punkte bis zur nächsten Kerbe")
end)(), table.concat(W.tip(), " | "))

------------------------------------------------------------------------
-- U2: the ladder at rank 6 (194 points): six dots filled, the seventh with its ring, the tooltips
------------------------------------------------------------------------
W = world("deDE", { sum = 194, tier = 6 })
record(W)
local dots = {}
for _, f in ipairs(W.BM.frames) do if f.rim and f.tip and f:IsVisible() then dots[#dots + 1] = f end end
table.sort(dots, function(a, b) return W.BM.RectUI(a) < W.BM.RectUI(b) end)
check("U2 zehn Punkte der Leiter", #dots == 10, #dots)
check("U2 Ring nur am naechsten Rang (7)", dots[7] and dots[7].rim:IsShown() and not dots[6].rim:IsShown() and not dots[8].rim:IsShown())
check("U2 Tooltip Rang 7: Name, ab 300 Punkten, noch 106 Punkte", dots[7] and dots[7].tip[1] == "Streiter"
  and dots[7].tip[2] == "Rang 7 · ab 300 Punkten" and dots[7].tip[3] == "noch 106 Punkte",
  dots[7] and table.concat(dots[7].tip, " | "))
check("U2 Tooltip Rang 6: erreicht", dots[6] and dots[6].tip[3] == "erreicht")
check("U2 Rang 9 und 10 vor dem Erreichen ???", dots[9] and dots[9].tip[1] == "???" and dots[10].tip[1] == "???")
check("U2 Rang 8 mit Namen", dots[8] and dots[8].tip[1] == "Ehrenmann")
check("U4 noch 106 Punkte bis Streiter", W.text("noch 106 Punkte bis Streiter") ~= nil)
check("U6 ohne Orden: Hinweis auf die Maus", W.text("Maus auf einen Orden zeigt, wofür.") ~= nil)
-- a language without rank names: "Rank 7" in the tooltip
local WF = world("frFR", { sum = 194, tier = 6 })
record(WF)
local d7
for _, f in ipairs(WF.BM.frames) do if f.rim and f.tip and f.rim:IsShown() then d7 = f end end
check("U2 frFR: Rang 7 ohne Namen", d7 and d7.tip[1] == "Rang 7", d7 and d7.tip[1])

------------------------------------------------------------------------
-- U3, U5: a new rank as an event; the kill's chat line with the way to the next rank
------------------------------------------------------------------------
W = world("deDE", { sum = 173, tier = 5 })
W.BM.soundCalls = {}
W.kill("Feinda")
W.tick(1)
local B = W.G.DeathNoteBanner
check("U3 Meldung NEUER RANG mit Stempel BEFOERDERT", B and B:IsShown() and B.stampText:IsShown() and B.stampText._text == "BEFÖRDERT",
  B and B.stampText._text)
check("U3 dritte Zeile: Rang und noch 124 Punkte bis Streiter", B and type(B.line._text) == "string" and B.line._text:find("noch 124 Punkte bis Streiter", 1, true) ~= nil, B and B.line._text)
check("U3 Ton des Bestands: Gong Stufe 3", (function()
  for _, c in ipairs(W.BM.soundCalls) do if tostring(c.file):find("gong_3.ogg", 1, true) then return true end end
  return false end)())
check("U3 Chatzeile Neuer Rang", W.said("Neuer Rang: Duellant (Rang 6 · Weg: Ehre).") == 1)
check("U5 Kill-Chatzeile endet mit dem Weg zum naechsten Rang", W.said("Noch 124 bis Streiter.") == 1)
check("U3 Klick oeffnet den Reiter Strafregister", (function()
  W.ns.UI.SetFilter("wanted"); W.tick()
  if not B.open then return false end
  B._scripts.OnMouseUp(B, "LeftButton"); W.tick(); W.settle()
  return W.text("Eigene Akte") ~= nil or W.text("EIGENE AKTE") ~= nil or W.find(function(f) return f._text == "Rang 6 · Weg: Ehre" and f:IsVisible() end) ~= nil
end)())
-- in combat the notice waits
W = world("deDE", { sum = 173, tier = 5 })
W.AM.inCombat, W.BM.combat = true, true
W.AM.FireEvent("PLAYER_REGEN_DISABLED")
W.kill("Feindb")
W.tick(1)
check("U3 im Kampf keine Meldung", not W.G.DeathNoteBanner or not W.G.DeathNoteBanner:IsShown())
W.AM.inCombat, W.BM.combat = false, false
W.AM.FireEvent("PLAYER_REGEN_ENABLED")
W.tick(1)
check("U3 nach dem Kampf kommt sie", W.G.DeathNoteBanner and W.G.DeathNoteBanner:IsShown()
  and W.G.DeathNoteBanner.stampText._text == "BEFÖRDERT")
-- a new notch: 1497 -> 1500
W = world("deDE", { sum = 1497, tier = 10 })
W.kill("Feindc")
W.tick(1)
B = W.G.DeathNoteBanner
check("U1 Meldung NEUE KERBE mit Stempel", B and B:IsShown() and B.stampText._text == "EINGEKERBT" and B.kicker._text == "N E U E   K E R B E",
  B and tostring(B.kicker._text) .. " / " .. tostring(B.stampText._text))
check("U1 Chatzeile Neue Kerbe", W.said("Neue Kerbe: Legende der Arena ohne Arena (Rang 10 · Weg: Ehre · 1 Kerbe).") == 1)
check("U5 Kill-Chatzeile ueber Rang 10: bis zur naechsten Kerbe", W.said("Noch 250 bis zur nächsten Kerbe.") == 1)
W.kill("Feindd")
W.tick(1)
check("U1 dieselbe Kerbe kommt kein zweites Mal", W.said("Neue Kerbe:") == 1)

------------------------------------------------------------------------
-- U7, U8, U9: the guild tab
------------------------------------------------------------------------
W = world("deDE", { sum = 50, tier = 4, guildView = "hunt" })
W.ns.UI.SetFilter("guild"); W.tick(); W.settle()
local VIEWS = W.find(function(f) return f.items and f.items[1] and f.items[1].view and f.chron end)
check("U7 vier Woerter, Chronik rechts aussen", VIEWS and #VIEWS.items == 4 and VIEWS.chron.text._text == "Chronik"
  and (W.BM.RectUI(VIEWS.chron)) > (W.BM.RectUI(VIEWS.items[1])))
check("U7 Taeter und Kollegen", VIEWS and VIEWS.items[2].text._text == "Täter" and VIEWS.items[1].text._text == "Kollegen")
check("U8 Abschussliste ohne Freigabe sichtbar und gemerkte Ansicht bleibt", VIEWS and VIEWS.items[3]:IsShown()
  and VIEWS.items[3].mark:IsShown())
check("U8 leere Abschussliste sagt, wie man freigibt", W.text("Die Abschussliste ist leer.") ~= nil and W.text("Am Plakat: Zur Jagd freigeben.") ~= nil)
local GL = W.ns.GuildLogUI
W.click(VIEWS.chron)
check("U7 Chronik oeffnet die Seiten des Baendchens", GL.IsOpen() and VIEWS.chron.mark:IsShown() and not VIEWS.items[3].mark:IsShown())
local R = GL.Frames()
W.click(R)
check("U7 Baendchen schliesst, das Wort folgt", not GL.IsOpen() and not VIEWS.chron.mark:IsShown() and VIEWS.items[3].mark:IsShown())
W.click(R)
check("U7 Baendchen oeffnet, das Wort ist unterstrichen", GL.IsOpen() and VIEWS.chron.mark:IsShown())
W.click(VIEWS.chron)
check("U7 Wort schliesst wieder", not GL.IsOpen() and not VIEWS.chron.mark:IsShown())
-- members with the book: the status line, its click, the gear
local P, t = W.ns.Guild.Proto, _G.time()
W.msg("Bertram", P.EncodeHello(t - 60, "1.8.0"))
W.tick(2); W.ns.UI.Refresh(); W.tick(); W.settle()
local hit = W.find(function(f) return f._scripts.OnEnter and f._scripts.OnClick and f:IsVisible() and f._w and f._w >= 200 and f._w <= 232 end)
check("U9 Fusszeile klickbar", hit ~= nil)
if hit then
  W.enter(hit)
  check("U9 Tooltip der Fusszeile: geteilt wird und Klick-Weg", has(W.tip(), "Geteilt wird:") and has(W.tip(), "Klick: Gildenchronik > Wer hat das Buch"),
    table.concat(W.tip(), " | "))
  W.click(hit)
  check("U9 Klick oeffnet Chronik, Ansicht Wer hat das Buch", GL.IsOpen() and GL.state.view == "holders" and VIEWS.chron.mark:IsShown())
  GL.Close(); W.tick()
end
local gear = W.find(function(f) return f.tex and f._scripts.OnClick and f:IsVisible() and f._w == 18 and f._parent and f._parent.views end)
check("U9 Zahnrad in der Fusszeile", gear ~= nil)
if gear then
  W.enter(gear)
  check("U9 Zahnrad-Tooltip Hausordnung > Gilde", has(W.tip(), "Hausordnung > Gilde"), table.concat(W.tip(), " | "))
  W.click(gear); W.settle()
  check("U9 Zahnrad oeffnet die Hausordnung auf dem Blatt Gilde", W.find(function(f) return f.page == 3 and f.mark and f.mark:IsShown() and f:IsVisible() end) ~= nil)
end
-- in a guild, nobody else with the book: the button "recommend" on the empty page
W = world("deDE", { sum = 50, tier = 4 })
W.ns.UI.SetFilter("guild"); W.tick()
W.ns.UI.SetGuildView("enemy"); W.tick(); W.settle()
local rec = W.find(function(f) return f.text and f.text._text == "Der Gilde empfehlen" and f:IsVisible() end)
check("U9 leere Seite mit Knopf Der Gilde empfehlen", rec ~= nil, W.text("Im Gildenbuch steht noch nichts.") and "leer ohne Knopf")
if rec then
  W.click(rec)
  check("U9 Empfehlen schreibt eine Zeile in den Gildenchat", #W.sent == 1 and W.sent[1].ch == "GUILD")
  check("U9 danach wartet der Knopf", W.find(function(f) return f.text and type(f.text._text) == "string" and f.text._text:find("Min", 1, true) and f:IsVisible() end) ~= nil)
end
-- without a guild: no button
W = world("deDE", { sum = 50, tier = 4, guild = false })
W.ns.UI.SetFilter("guild"); W.tick(); W.settle()
check("U9 ohne Gilde kein Knopf", W.find(function(f) return f.text and f.text._text == "Der Gilde empfehlen" and f:IsVisible() end) == nil)
-- the search field of Wanted
W.ns.UI.SetFilter("wanted"); W.tick()
W.enter(W.G.DeathNoteSearch)
check("U9 Tooltip am Suchfeld von Gesucht", has(W.tip(), "Name tippen, Enter trägt ihn ein."))
W.ns.UI.SetFilter("journal"); W.tick()
W.enter(W.G.DeathNoteSearch)
check("U9 im Todesjournal kein Eintrage-Tooltip", not has(W.tip(), "Name tippen"))

io.write(("ue190 uebersicht: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad > 0 and 1 or 0)
