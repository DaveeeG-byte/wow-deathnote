-- 1.9.0 overview (U16): the Rap Sheet's view "Ranking": the views at the top, a head row with the own place, one row
-- per player who shares his rank and me, the most points first, the source filter, nothing to click, the sorting gone
-- in this view; the switch "Share my rank" in the House Rules. Names made up.
-- Usage: luajit tests/ui/ue190_rangliste.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local now = 1700000000 + 1000
local db = { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
  ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = 190, j = 0, s = 0 }, mood = { r = 4, e = 190, j = 0, s = 0 },
    n = 50, counted = 50, tier = 6, path = "e" },
  ranking = { rows = {
    ["anna ast"] = { name = "Anna Ast", tier = 10, path = "j", total = 1600, notch = 1, t = now - 60, src = "guild" },
    ["berta senf"] = { name = "Berta Senf", tier = 4, path = "e", total = 60, notch = 0, t = now - 60, src = "friends" },
  } } }
local W = J.world("deDE", { db = db })
local ns = W.ns
ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
ns.UI.ShowRecord(); W.tick(); W.settle()
local function find(pred) for _, f in ipairs(W.BM.frames) do if pred(f) then return f end end end
local function text(s) return find(function(f) return f._text == s and f:IsVisible() end) end
local rv = find(function(f) return f.items and f.items[1] and f.items[1].view == "ranking" end)
check("Umschalter Opfer · Rangliste oben", rv and rv:IsVisible() and text("Rangliste") and text("Opfer"))
check("Opfer ist die gewaehlte Ansicht", rv and rv.items[2].mark:IsShown())
ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
check("Kopfzeile: Platz 2 von 3", find(function(f) return type(f._text) == "string" and f._text:gsub("%s", "") == "Platz2von3" and f:IsVisible() end) ~= nil)
check("Anna vor mir, Berta hinter mir", text("Anna Ast") and text("Berta Senf") and text("Varorak (du)"))
local rowOf = function(s) local fs = text(s); return fs and fs._parent end
local ra, rm = rowOf("Anna Ast"), rowOf("Varorak (du)")
check("Reihenfolge nach Punkten", ra and rm and (select(2, W.BM.RectUI(ra))) > (select(2, W.BM.RectUI(rm))))
-- section B acceptance (rewritten): the points stand whole in the right column, rank name, notch and path in the sub line
check("Zeile: Rangname und Kerbe unten, Punkte rechts ganz", ra and ra.sub._text and ra.sub._text:find("1 Kerbe", 1, true)
  and ra.mark._text == "1600 Punkte" and not ra.mark:IsTruncated(), ra and ra.sub._text)
local sortB = find(function(f) return f.arrow and f._scripts.OnClick end)
check("in der Rangliste keine Sortierung", sortB and not sortB:IsVisible())
if ra then ra._scripts.OnClick(ra, "LeftButton"); W.tick(); W.settle() end
check("Klick auf eine Zeile oeffnet nichts, die Akte bleibt", text("Eigene Akte") ~= nil or find(function(f) return f._text == "Rang 6 · Weg: Ehre" and f:IsVisible() end) ~= nil)
ns.UI.SetRankSource("friends"); W.tick(); W.settle()
check("Quelle Freunde: Anna fort, Berta da", text("Anna Ast") == nil and text("Berta Senf") ~= nil)
ns.UI.SetRankSource("all"); W.tick(); W.settle()
-- nobody else: the head row says what will stand here
ns.Store.DB().ranking.rows = {}
ns.UI.Refresh(); W.tick(); W.settle()
check("leer: Satz, was hier stehen wird", find(function(f) return type(f._text) == "string" and f._text:find("Bisher nur du", 1, true) end) ~= nil)
-- 1.9.0 overview, section B acceptance: the sentence stands whole (before: cut in the head row's sub line)
check("leer: der Satz steht ganz, nicht abgeschnitten", find(function(f) return type(f._text) == "string"
  and f._text:find("Bisher nur du", 1, true) and f:IsVisible() and not f:IsTruncated() end) ~= nil
  and find(function(f) return type(f._text) == "string" and f._text:find("Bisher nur du", 1, true) and f:IsVisible()
  and f:IsTruncated() end) == nil)
ns.UI.SetRankSource("friends"); W.tick(); W.settle()
check("leer mit Quelle Freunde: derselbe Satz", find(function(f) return f._text == ns.L.RANKING_EMPTY and f:IsVisible() end) ~= nil)
ns.UI.SetRankSource("all"); W.tick(); W.settle()
ns.UI.SetRecordList("victims"); W.tick(); W.settle()
check("zurueck zu Opfer: Sortierung wieder da", sortB and sortB:IsVisible())
-- the switch in the House Rules
ns.UI.OpenPanel("settings"); W.tick()
-- fixer D4 (rewritten): the switch stands on the sheet Guild (3), page 1, under SHARING
local sheet = find(function(f) return f.page == 3 and f._scripts.OnClick end)
if sheet then sheet._scripts.OnClick(sheet); W.tick(); W.settle() end
local cb = find(function(f) return f._kind == "CheckButton" and f.opt and f.opt.path == "ledger.shareRank" and f:IsVisible() end)
check("Schalter Rang teilen, Standard an", cb ~= nil and cb:GetChecked())
check("keine Fehler", select(1, W.errors()) == 0, select(2, W.errors()))
J.done("ue190 rangliste")
