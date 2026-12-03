-- 1.9.0 package 3: Unsolved became a view of the Death Log; nothing of the saved book changes. (1) A book of 1.9.0 with
-- open cases, a suspect and an old suspicion filed away, opened in the views Deaths, Unsolved and Filed away, is read
-- by the real code of v1.8.0 (git archive, not rebuilt) with its whole surface (every tab, the tab Unsolved with Open ·
-- Filed): no error, the cases, the suspect and the filed entry are there. (2) Back in 1.9.0 nothing is lost. (3) A book
-- written by 1.8.0 itself (its own cases and filed entries) opens in 1.9.0 in every view without an error, with or
-- without the new files of 1.9.0. Skipped without the repository. Names made up.
-- Usage: luajit tests/ui/zk190_alt180.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local GitBase = dofile(J.WT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(J.WT, "v1.8.0", "UI.lua")
if not OLD then GitBase.Clean(); GitBase.Skip("zk190_alt180", why); os.exit(0) end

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
local function book()
  return { version = 5, settings = { welcomed = true, firstRun = "done" },
    enemies = {
      ["Grimm-Bart"] = { name = "Grimm", surname = "Bart", class = "WARRIOR", level = 60, kills = 1, status = "wanted",
        deaths = { { t = now - 3000, role = "kill", zone = "Z" } } },
      ["Verd-Acht"] = { name = "Verd", surname = "Acht", class = "ROGUE", level = 60, suspected = 1, status = "suspect",
        deaths = { { t = now - 2000, role = "suspect", zone = "Z" } } },
    },
    deaths = {
      { t = now - 1000, zone = "Z", kind = "pvp", me = "Ich", counted = true, candidates = { "Grimm-Bart", "Fremd-Ling" } },
      { t = now - 2000, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = "Verd-Acht", sure = false, candidates = {} },
      { t = now - 3000, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = "Grimm-Bart", sure = true, candidates = {} },
    },
    expired = { ["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2,
      status = "suspect", deaths = {}, expiredAt = now - 86400 } } }
end

local function views(W, tag)
  local ns = W.ns
  local UI, FD = ns.UI, ns.FeudUI
  ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  UI.SetFilter("journal"); W.tick(); W.settle()
  UI.SetFilter("open"); FD.SetOpenView("open"); W.tick(); W.settle()
  local open = #ns.UI.Kit.Data()
  FD.SetOpenView("filed"); W.tick(); W.settle()
  local filed = #ns.UI.Kit.Data()
  FD.SetOpenView("open"); W.tick(); W.settle()
  check(tag .. ": Zu klären zeigt den Fall und den Verdacht", open == 2, open)
  check(tag .. ": Abgelegt zeigt den abgelegten Eintrag", filed == 1, filed)
  check(tag .. ": keine Fehler", select(1, W.errors()) == 0, select(2, W.errors()))
end

-- 1) the book of 1.9.0, every view of the Death Log opened once
local W = J.world("deDE", { db = book() })
views(W, "1.9.0")
W.AM.FireEvent("PLAYER_LOGOUT")
local d19 = copy(_G.DeathNoteDB)
check("1.9.0: gespeichertes Buch unveraendert im Format (deaths, expired, enemies)", #d19.deaths == 3 and d19.expired["Konst-Abend"]
  and d19.enemies["Verd-Acht"].status == "suspect" and d19.deaths[1].killerKey == nil)
local keys = {}
for k in pairs(d19.settings.ui or {}) do keys[#keys + 1] = k end
table.sort(keys)
check("1.9.0: keine neue Einstellung fuer die Ansicht", not table.concat(keys, ","):find("unsolved") and not table.concat(keys, ","):find("filter"),
  table.concat(keys, ","))

-- 2) the real 1.8.0 with its whole surface, the tab Unsolved and its views included
local O = J.world("deDE", { dir = OLD, db = copy(d19) })
local ons = O.ns
ons:Fire("TOGGLE_UI"); O.tick(1); O.settle()
local tabs, openTab = 0, false
for _, f in ipairs(O.BM.frames) do
  if f.id and f.label and f._scripts and f._scripts.OnClick and f.base then
    tabs = tabs + 1
    if f.id == "open" and f:IsShown() then openTab = true end
    if f:IsShown() then f._scripts.OnClick(f, "LeftButton"); O.tick(); O.settle() end
  end
end
check("1.8.0: Reiter Zu klären da und geklickt", tabs >= 5 and openTab, tabs)
ons.UI.SetFilter("open"); O.tick(); O.settle()
local oOpen = #ons.UI.Kit.Data()
if ons.FeudUI and ons.FeudUI.SetOpenView then ons.FeudUI.SetOpenView("filed"); O.tick(); O.settle() end
local oFiled = #ons.UI.Kit.Data()
check("1.8.0: Zu klären zeigt Fall und Verdacht, Abgelegt den Eintrag", oOpen == 2 and oFiled == 1, oOpen .. " " .. oFiled)
check("1.8.0: keine Fehler mit dem Buch der 1.9.0", select(1, O.errors()) == 0, select(2, O.errors()))
O.AM.FireEvent("PLAYER_LOGOUT")
local d18 = copy(_G.DeathNoteDB)
check("1.8.0 laesst alles stehen", #d18.deaths == 3 and d18.expired["Konst-Abend"] and d18.enemies["Verd-Acht"].status == "suspect")

-- 3) back in 1.9.0, with and without the new files of 1.9.0
for _, drop in ipairs({ false, true }) do
  local N = J.world("deDE", { db = copy(d18), drop = drop and { ["BountyUI.lua"] = true, ["Payday.lua"] = true, ["Ranking.lua"] = true } or nil,
    skip = drop and { ["BountyUI.lua"] = true } or nil })
  views(N, "zurueck in 1.9.0" .. (drop and " ohne neue Dateien" or ""))
end

-- 4) a book written by 1.8.0 itself: a death with candidates and a filed suspicion recorded there
local O2 = J.world("deDE", { dir = OLD, db = { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {} } })
O2.ns.Store.RecordDeath({ t = now - 500, zone = "Z", kind = "pvp", me = "Ich", counted = true, candidates = { "Fremd-Ling", "Anders-Wo" } })
O2.ns.Store.ApplyKill({ name = "Verd", surname = "Acht", class = "ROGUE", level = 60 }, { t = now - 400, zone = "Z" }, false)
O2.tick(); O2.AM.FireEvent("PLAYER_LOGOUT")
local o18 = copy(_G.DeathNoteDB)
o18.expired = o18.expired or {}
o18.expired["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2, status = "suspect", deaths = {},
  expiredAt = now - 86400 }
for _, drop in ipairs({ false, true }) do
  local N = J.world("deDE", { db = copy(o18), drop = drop and { ["BountyUI.lua"] = true, ["Payday.lua"] = true, ["Ranking.lua"] = true } or nil,
    skip = drop and { ["BountyUI.lua"] = true } or nil })
  views(N, "Buch von 1.8.0 in 1.9.0" .. (drop and " ohne neue Dateien" or ""))
end
GitBase.Clean()
J.done("zk190 alt180")
