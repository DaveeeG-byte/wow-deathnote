-- 1.8.0 cover: the line after the update (news180) once for everybody who had the book before, after the chain of
-- 1.7.1 when he has not seen that one yet; never for a new installation, never in combat; every marker is set with it.
-- The line names the fourth cover and the way to it with the words of the surface of its language (and cover).
-- Names made up. Usage: luajit tests/ui/cover180_news.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function count(W, text)
  local n = 0
  for _, l in ipairs(W.chat()) do if plain(l):find(plain(text), 1, true) then n = n + 1 end end
  return n
end
local function index(W, text)
  for i, l in ipairs(W.chat()) do if plain(l):find(plain(text), 1, true) then return i end end
end
local function db(extra)
  local st = { welcomed = true, firstRun = "done" }
  for k, v in pairs(extra or {}) do st[k] = v end
  return { version = 5, settings = st, enemies = {}, deaths = {} }
end
local SEEN171 = { news171 = true, news170 = true, news164 = true, news160 = true, news150 = true, news140 = true }
local function with(t, k, v) local o = {}; for a, b in pairs(t) do o[a] = b end; o[k] = v; return o end

local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
for _, code in ipairs(CODES) do -- from 1.7.1: only the line of 1.8.0, once, the words of the language
  local d = db(with(SEEN171, "lang", code))
  local W = J.world(code, { db = d })
  W.tick(60)
  local S, L = W.ns.Start, W.ns.L
  local line = S.NewsLine180()
  check(code .. " news180: eine Zeile", count(W, line) == 1)
  check(code .. " news180: nicht die von 1.7.1", count(W, S.NewsLine171()) == 0)
  check(code .. " news180: Platzhalter gefuellt", not line:find("[{}]"), line)
  for _, k in ipairs({ "THEME_PARCHMENT", "HEAD_RULES", "SHEET_BOOK", "SET_THEME" }) do
    check(code .. " news180 nennt " .. k, line:find(L[k], 1, true) ~= nil, line)
  end
  check(code .. " news180 nennt den Befehl", line:find("/dn theme", 1, true) or line:find("/dn einband", 1, true), line)
  check(code .. " news180: Merker", d.settings.news180 == true)
  local R = W.reload(code)
  R.tick(60)
  check(code .. " news180: nach dem Neuladen keine zweite", count(R, R.ns.Start.NewsLine180()) == 0)
  check(code .. " news180: keine Fehler", W.errors() == 0)
end
do -- in the harbor cover the House Rules are the cover's word (the book shows it so)
  local d = db(with(with(SEEN171, "lang", "deDE"), "ui", { theme = "harbor" }))
  local W = J.world("deDE", { db = d })
  W.tick(60)
  local line = W.ns.Start.NewsLine180()
  check("harbor: Hausordnung im Wort des Einbands", W.ns.Theme.id == "harbor" and line:find(W.ns.L.HEAD_RULES, 1, true) ~= nil, line)
  check("harbor: eine Zeile", count(W, line) == 1)
end
for _, code in ipairs({ "deDE", "enUS" }) do
  do -- from 1.7.0: 1.7.1 first, then 1.8.0
    local d = db({ news170 = true, news164 = true, news160 = true, news150 = true, news140 = true, lang = code })
    local W = J.world(code, { db = d })
    W.tick(60)
    local a, b = index(W, W.ns.Start.NewsLine171()), index(W, W.ns.Start.NewsLine180())
    check(code .. " aus 1.7.0: beide, 1.7.1 zuerst", a and b and a < b, tostring(a) .. " " .. tostring(b))
    check(code .. " aus 1.7.0: alle Merker", d.settings.news180 and d.settings.news171 and d.settings.news170)
  end
end
do -- from 1.4.x: 1.5.0, 1.6.0, 1.6.4, 1.7.0, 1.7.1, 1.8.0 in this order
  local W = J.world("deDE", { db = db({ news140 = true }) })
  W.tick(60)
  local S = W.ns.Start
  local idx = { index(W, W.ns.L.CHAT_NEWS_150), index(W, S.NewsLine()), index(W, S.NewsLine164()), index(W, S.NewsLine170()),
    index(W, S.NewsLine171()), index(W, S.NewsLine180()) }
  local inOrder = #idx == 6
  for i = 2, 6 do if not (idx[i] and idx[i - 1] and idx[i - 1] < idx[i]) then inOrder = false end end
  check("aus 1.4: sechs Zeilen in der Reihenfolge", inOrder)
end
do -- in combat: waits for the end of the fight
  local d = db(SEEN171)
  local W = J.world("deDE", { db = d })
  W.AM.inCombat, W.BM.combat = true, true
  W.tick(60)
  check("news180: nichts im Kampf", count(W, W.ns.Start.NewsLine180()) == 0 and d.settings.news180 == nil)
  W.combat(false)
  check("news180: nach dem Kampf", count(W, W.ns.Start.NewsLine180()) == 1)
end
do -- a new installation: no line, every marker at once
  local W = J.world("deDE", { db = nil, whole = true })
  W.tick(4)
  local st = _G.DeathNoteDB.settings
  check("neu: alle Merker sofort", st.news180 == true and st.news171 == true and st.news170 == true)
  local dlg = W.frame("DeathNoteStart")
  if dlg and dlg.go then dlg.go._scripts.OnClick(dlg.go, "LeftButton") end
  W.tick(60)
  check("neu: keine Zeile", count(W, W.ns.Start.NewsLine180()) == 0)
end
-- 1.8.0 fixer (F4): an update while the game ran. The client knows new files only after a restart: everything of 1.8.0
-- but Themes/parchment.lua runs. Then no line news180 and no marker; the older chain is told; the manual names only the
-- covers there are. After the restart (the file loads) the line comes once.
do
  local realLoad = loadfile
  local function without() _G.loadfile = function(p, ...)
    if type(p) == "string" and p:find("Themes/parchment.lua", 1, true) then return function() end end
    return realLoad(p, ...)
  end end
  for _, code in ipairs(CODES) do   -- second round (N-4): every language (the form of the list of covers)
    without()
    local d = db({ news164 = true, news160 = true, news150 = true, news140 = true, lang = code })
    local W = J.world(code, { db = d })
    W.tick(60)
    local ns = W.ns
    check(code .. " ohne Datei: Einband nicht registriert", not ns.Theme.Known("parchment"))
    check(code .. " ohne Datei: Kette bis 1.7.1 kommt", count(W, ns.Start.NewsLine171()) == 1 and count(W, ns.Start.NewsLine170()) == 1)
    check(code .. " ohne Datei: keine Zeile news180", count(W, ns.Start.NewsLine180()) == 0)
    check(code .. " ohne Datei: Merker news180 offen, aeltere gesetzt", d.settings.news180 == nil and d.settings.news171 == true
      and d.settings.news170 == true)
    -- the manual: three covers by name, no fourth name, nothing open
    local M = ns.UI.Manual(true)
    local para
    for i, c in ipairs(ns.UI.MANUAL_DATA.chapters) do
      for p, k in ipairs(c.paras) do if k[2] == "MANUAL_RULES_4" then para = M.chapters[i].paras[p][2] end end
    end
    para = para or ""
    local L = ns.L
    check(code .. " ohne Datei: Anleitung nennt die drei", para:find(L.THEME_NOTEBOOK, 1, true) and para:find(L.THEME_HARBOR, 1, true)
      and para:find(L.THEME_TRADE, 1, true), para)
    check(code .. " ohne Datei: Anleitung nennt das Pergament nicht", not para:find(L.THEME_PARCHMENT, 1, true), para)
    check(code .. " ohne Datei: kein Platzhalter, keine leeren Zeichen", not para:find("[{}]") and not para:find(", %.")
      and not para:find("„”", 1, true) and not para:find("«»", 1, true) and not para:find("、。", 1, true), para)
    _G.loadfile = realLoad
    -- the restart: the file loads, the line comes once
    local R = W.reload(code)
    R.tick(60)
    check(code .. " nach dem Neustart: Einband da, Zeile einmal", R.ns.Theme.Known("parchment") and count(R, R.ns.Start.NewsLine180()) == 1)
    check(code .. " nach dem Neustart: Merker", _G.DeathNoteDB.settings.news180 == true)
    local R2 = R.reload(code)
    R2.tick(60)
    check(code .. " danach: keine zweite", count(R2, R2.ns.Start.NewsLine180()) == 0)
  end
  _G.loadfile = realLoad
end
J.done("cover180 news")
