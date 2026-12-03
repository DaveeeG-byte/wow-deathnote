-- 1.9.0 overview (U17): "Seen", the enemy players the tracker had in sight lately, as a third view of Wanted. The
-- ring (at most 60, one day, one row per player, open world only, the other faction only, kept across a reload,
-- repaired at the start, never sent), the hot path writes at most once per minute and player, the rows (newest first,
-- zone and time, the mark of the book he stands in), the click (own book: his poster; else the sheet of the sighting
-- with "Add to book" and the map), the search, "Clear list", the empty view. Real logic; names made up.
-- Usage: luajit tests/ui/ue190_gesehen.lua [project folder]
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1
  else bad = bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local function world(code, db)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code or "deDE"
  local files = {}
  for _, f in ipairs(AM.Files()) do files[#files + 1] = f end
  files[#files + 1] = "Share.lua"
  local ns = AM.Load({ noLogin = true, files = files, db = db or { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {} } })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua", "FeudUI.lua", "BountyUI.lua" }) do
    BM.Load(ADDON .. "/" .. f, ns)
  end
  local W = { AM = AM, BM = BM, G = BM.G, ns = ns }
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  function W.find(pred) for _, f in ipairs(BM.frames) do if pred(f) then return f end end end
  function W.text(s) return W.find(function(f) return f._text == s and f:IsVisible() end) end
  local plate = 0
  function W.see(name, surname, o)
    plate = plate + 1
    o = o or {}
    o.name, o.surname, o.level = name, surname, o.level or 60
    o.guid = o.guid or ("Player-93-" .. name .. surname)
    AM.AddEnemy("nameplate" .. plate, o)
    AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate)
    W.tick(0.1)
    return "nameplate" .. plate
  end
  W.tick(1)
  return W
end
local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end

------------------------------------------------------------------------
-- The ring
------------------------------------------------------------------------
local W = world("deDE")
local T = W.ns.Tracker
check("leer am Anfang", #T.Seen() == 0)
local p1 = W.see("Feinda", "Ast")
local rows = T.Seen()
check("eine Sichtung mit Name, Klasse, Stufe, Gebiet, Zeit und eigener Position", #rows == 1 and rows[1].name == "Feinda"
  and rows[1].class == "ROGUE" and rows[1].level == 60 and rows[1].zone == "Schlingendorntal" and type(rows[1].t) == "number"
  and rows[1].mapID == 1434 and type(rows[1].x) == "number", rows[1] and rows[1].zone)
local t0 = rows[1].t
W.AM.Advance(30); W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", p1); W.tick(0.1)
check("nach 30 s kein neuer Eintrag (Drossel)", #T.Seen() == 1 and T.Seen()[1].t == t0)
W.AM.Advance(31); W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", p1); W.tick(0.1)
check("nach 61 s dieselbe Zeile aufgefrischt", #T.Seen() == 1 and T.Seen()[1].t > t0)
W.see("Feindb", "Ast")
check("neueste zuerst", T.Seen()[1].name == "Feindb" and T.Seen()[2].name == "Feinda")
W.see("Freund", "Lich", { faction = "Horde", enemy = false, canAttack = false })
check("eigene Fraktion nie", #T.Seen() == 2)
W.AM.instance = { true, "pvp" }
W.see("Feindc", "Ast")
check("im Schlachtfeld nichts", #T.Seen() == 2)
W.AM.instance = { false, "none" }
for i = 1, 70 do W.see("Viel" .. string.char(96 + (i % 26) + 1) .. i, "Ring") end
check("hoechstens 60", #T.Seen() == 60, #T.Seen())
check("nichts davon gesendet", (function()
  for _, m in ipairs(W.AM.addonSent or {}) do if tostring(m[2] or m.text):find("Viel", 1, true) then return false end end
  return true end)())
-- reload: kept; too old and broken rows go
local db = copy(_G.DeathNoteDB)
db.seen.rows[1].t = db.seen.rows[1].t - 90000
db.seen.rows[2] = { key = 42 }
local W2 = world("deDE", db)
check("nach dem Neuladen da, alt und kaputt gesaeubert", #W2.ns.Tracker.Seen() == 58, #W2.ns.Tracker.Seen())

------------------------------------------------------------------------
-- The view
------------------------------------------------------------------------
W = world("deDE")
W.ns.Store.AddManual("Feindb", "Ast")
W.see("Feinda", "Ast", { guild = "Die Schatten" })
W.see("Feindb", "Ast")
W.ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
local sw = W.find(function(f) return f.items and f.items[3] and f.items[3].view == "seen" end)
check("Umschalter Spieler · Gesehen in Gesucht sichtbar", sw and sw:IsVisible() and sw.items[3]:IsShown() and sw.items[3].text._text == "Gesehen")
W.click = function(b) b._scripts.OnClick(b, "LeftButton"); W.tick(); W.settle() end
W.click(sw.items[3])
check("zwei Zeilen, neueste zuerst", W.text("Feindb Ast") ~= nil and W.text("Feinda Ast") ~= nil)
check("Zeile mit Gebiet und Zeit", W.find(function(f) return type(f._text) == "string" and f._text:find("Schlingendorntal", 1, true)
  and f._text:find("gerade eben", 1, true) and f:IsVisible() end) ~= nil)
-- the stranger's sheet
local rowA = W.find(function(f) return f.item and f.item.fdItem == "seen" and f.item.key == "Feinda-Ast" and f:IsVisible() end)
rowA._scripts.OnClick(rowA, "LeftButton"); W.tick(); W.settle()
check("Blatt: Gesehen, Zeit, Ort als eigene Position", W.text("Gesehen") ~= nil and W.find(function(f)
  return type(f._text) == "string" and f._text:find("Du warst in: Schlingendorntal", 1, true) and f:IsVisible() end) ~= nil)
local add = W.find(function(f) return f.text and f.text._text == "Eintragen" and f:IsVisible() end)
local map = W.find(function(f) return f.text and f.text._text == "Karte" and f:IsVisible() end)
check("Knoepfe Eintragen und Karte", add ~= nil and map ~= nil)
-- 1.9.0 B (with package 1): "Post a bounty" opens the bounty sheet with his name; ns.Seen.Last reads the ring
local post = W.find(function(f) return f.text and f.text._text == "Kopfgeld ausloben" and f:IsVisible() and f.fn end)
check("Knopf Kopfgeld ausloben am Blatt eines Fremden", post ~= nil)
local last = W.ns.Seen and W.ns.Seen.Last("Feinda-Ast")
check("ns.Seen.Last: Zeit und Gebiet aus dem Ring", last and last.zone == "Schlingendorntal" and type(last.t) == "number"
  and W.ns.Seen.Last("Niemand-Hier") == nil and W.ns.Seen.Last(42) == nil)
if post then
  post.fn(); W.tick(); W.settle()
  local R = W.G.DeathNoteFrame and W.find(function(f) return f._kind == "EditBox" and f:IsVisible() and f._text == "Feinda Ast" end)
  check("Auslobe-Blatt mit seinem Namen offen", R ~= nil)
  W.ns.UI.ClosePanel(); W.tick(); W.settle()
  rowA = W.find(function(f) return f.item and f.item.fdItem == "seen" and f.item.key == "Feinda-Ast" and f:IsVisible() end)
  if rowA then rowA._scripts.OnClick(rowA, "LeftButton"); W.tick(); W.settle() end
  add = W.find(function(f) return f.text and f.text._text == "Eintragen" and f:IsVisible() end)
end
if add then
  add.fn(); W.tick(); W.settle()
  check("Eintragen: im Buch, Plakat, Ansicht zurueck auf Spieler", W.ns.Store.Get("Feinda-Ast") ~= nil and W.ns.FeudUI.view == "players")
end
-- own book: the row opens the poster
W.ns.FeudUI.SetView("seen"); W.tick(); W.settle()
local rowB = W.find(function(f) return f.item and f.item.fdItem == "seen" and f.item.key == "Feindb-Ast" and f:IsVisible() end)
check("eigenes Buch: Zeile traegt den Stand", rowB and rowB.mark._text ~= nil and rowB.mark._text ~= "")
rowB._scripts.OnClick(rowB, "LeftButton"); W.tick(); W.settle()
check("eigenes Buch: Klick oeffnet sein Plakat", W.ns.FeudUI.view == "players" and W.text("WANTED") ~= nil)
-- search, clear, empty
W.ns.FeudUI.SetView("seen"); W.tick(); W.settle()
W.G.DeathNoteSearch:SetText("feinda"); W.G.DeathNoteSearch._scripts.OnTextChanged(W.G.DeathNoteSearch); W.tick(); W.settle()
check("Suchfeld filtert", W.text("Feinda Ast") ~= nil and W.text("Feindb Ast") == nil)
W.G.DeathNoteSearch:SetText(""); W.G.DeathNoteSearch._scripts.OnTextChanged(W.G.DeathNoteSearch); W.tick(); W.settle()
local clear = W.find(function(f) return f.text and f.text._text == "Liste leeren" and f:IsVisible() end)
check("Wort Liste leeren", clear ~= nil)
if clear then clear._scripts.OnClick(clear); W.tick(); W.settle() end
check("geleert, leere Seite sagt, was hier steht", #W.ns.Tracker.Seen() == 0 and W.text("Niemand gesehen.") ~= nil)
check("keine Fehler", #W.AM.errors + #W.BM.violations == 0, tostring(W.AM.errors[1] or W.BM.violations[1]))

io.write(("ue190 gesehen: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad > 0 and 1 or 0)
