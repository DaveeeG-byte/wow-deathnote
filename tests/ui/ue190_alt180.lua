-- 1.9.0 overview (U16, U17, U1): a book of 1.9.0 (ranking rows, the ring Seen, ledger.notch, the switch Share my rank
-- off, the guild sheet's page 2 remembered) opened by the real code of v1.8.0 with its whole surface (git archive, not
-- rebuilt): every tab, every House Rules sheet and page, no error; back in 1.9.0 nothing of it is lost. Skipped without
-- the repository. Names made up.
-- Usage: luajit tests/ui/ue190_alt180.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local GitBase = dofile(J.WT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(J.WT, "v1.8.0", "UI.lua")
if not OLD then GitBase.Clean(); GitBase.Skip("ue190_alt180", why); os.exit(0) end

local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[copy(k, seen)] = copy(v, seen) end
  return o
end

local now = 1700000000 + 1000
local db = { version = 5, settings = { welcomed = true, firstRun = "done", ui = { guildMore = true } }, enemies = {}, deaths = {},
  ledger = { v = 1, victims = {}, log = {}, acc = { r = 4, e = 1600, j = 0, s = 0 }, mood = { r = 4, e = 1600, j = 0, s = 0 },
    n = 80, counted = 80, tier = 10, path = "e" },
  ranking = { rows = {
    ["anna ast"] = { name = "Anna Ast", tier = 10, path = "j", total = 2100, notch = 3, t = now - 60, src = "guild" },
    ["berta senf"] = { name = "Berta Senf", tier = 4, path = "e", total = 60, notch = 0, t = now - 60, src = "friends" },
  } },
  seen = { rows = { { key = "Taeter-Lamm", name = "Taeter", surname = "Lamm", class = "ROGUE", level = 40, t = now - 120,
    zone = "Schlingendorntal" } } } }

-- 1) the book of 1.9.0: written by this code, the views Ranking and Seen opened once
local W = J.world("deDE", { db = db })
local ns = W.ns
ns.Store.Setting("ledger.shareRank", false)
ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
ns.UI.ShowRecord(); W.tick(); ns.UI.SetRecordList("ranking"); W.tick(); W.settle()
if ns.FeudUI and ns.FeudUI.SetView then ns.FeudUI.SetView("seen"); W.tick(); W.settle() end
W.AM.FireEvent("PLAYER_LOGOUT")
local d19 = copy(_G.DeathNoteDB)
check("1.9.0: Buch mit Rangliste, Gesehen, Kerbe, Schalter aus", d19.ranking and d19.ranking.rows["anna ast"] and d19.seen
  and #d19.seen.rows == 1 and d19.ledger.notch == 1 and d19.settings.ledger.shareRank == false)
check("1.9.0: keine Fehler", select(1, W.errors()) == 0, select(2, W.errors()))

-- 2) the real 1.8.0 with its whole surface
local O = J.world("deDE", { dir = OLD, db = copy(d19) })
local ons = O.ns
ons:Fire("TOGGLE_UI"); O.tick(1); O.settle()
local tabs = 0
for _, f in ipairs(O.BM.frames) do
  if f.id and f.label and f._scripts and f._scripts.OnClick and f.base then
    tabs = tabs + 1
    if f:IsShown() then f._scripts.OnClick(f, "LeftButton"); O.tick(); O.settle() end
  end
end
check("1.8.0: Reiter gefunden und geklickt", tabs >= 5, tabs)
ons.UI.OpenPanel("settings"); O.tick()
for n = 1, 4 do
  local s
  for _, f in ipairs(O.BM.frames) do if f.page == n and f._scripts and f._scripts.OnClick and f:IsVisible() then s = f end end
  if s then s._scripts.OnClick(s); O.tick(); O.settle() end
end
check("1.8.0: Strafregister liest 1604 Punkte", ons.Ledger.Repute().total == 1604, ons.Ledger.Repute().total)
check("1.8.0: keine Fehler mit dem Buch der 1.9.0", select(1, O.errors()) == 0, select(2, O.errors()))
O.AM.FireEvent("PLAYER_LOGOUT")
local d18 = copy(_G.DeathNoteDB)
check("1.8.0 laesst Rangliste, Gesehen, Kerbe und Schalter stehen", d18.ranking and d18.ranking.rows["anna ast"]
  and d18.ranking.rows["berta senf"] and d18.seen and #d18.seen.rows == 1 and d18.ledger.notch == 1
  and d18.settings.ledger.shareRank == false and d18.settings.ui.guildMore == true)

-- 3) back in 1.9.0
local N = J.world("deDE", { db = d18 })
local nns = N.ns
nns:Fire("TOGGLE_UI"); N.tick(1); N.settle()
nns.UI.ShowRecord(); N.tick(); nns.UI.SetRecordList("ranking"); N.tick(); N.settle()
local list = nns.Ranking.List("all")
check("zurueck in 1.9.0: Anna, ich, Berta", #list == 3 and list[1].name == "Anna Ast" and list[2].me and list[3].name == "Berta Senf", #list)
check("zurueck in 1.9.0: Gesehen da", #nns.Tracker.Seen() == 1)
check("zurueck in 1.9.0: keine Fehler", select(1, N.errors()) == 0, select(2, N.errors()))
GitBase.Clean()
J.done("ue190 alt180")
