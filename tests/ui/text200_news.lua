-- 2.0.0 text: the line after the update (news200) once for everybody who had the book before, after the chain of 1.10.0
-- when he has not seen that one yet; never for a new installation, never in combat; while RealmUI.lua is missing (an update
-- while the game ran: new files, the pictures of the signs too, come only with the restart) neither the line nor its marker. It
-- names the chapter on signs and photos and nothing of the tab "in reach", which is off as shipped.
-- Names made up. Usage: luajit tests/ui/text200_news.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function find(W, text)
  local n, at = 0, nil
  for i, l in ipairs(W.chat()) do if plain(l):find(plain(text), 1, true) then n = n + 1; at = at or i end end
  return n, at
end
local function db(o)
  local st = { welcomed = true, firstRun = "done", news1100 = true, news190 = true, news180 = true, news171 = true, news170 = true,
    news164 = true, news160 = true, news150 = true, news140 = true }
  for k, v in pairs(o or {}) do if v == "none" then st[k] = nil else st[k] = v end end
  return { version = 5, settings = st, enemies = {}, deaths = {} }
end
local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
for _, code in ipairs(CODES) do
  local d = db({ lang = code })
  local W = J.world(code, { db = d })
  W.tick(60)
  local L, line = W.ns.L, W.ns.Start.NewsLine200()
  check(code .. ": one line, marker set", find(W, line) == 1 and d.settings.news200 == true)
  check(code .. ": not the one of 1.10.0", find(W, L.NEWS1100_INPUT) == 0)
  check(code .. ": names the chapter, filled", line:find(L.MANUAL_SIGNS_TITLE, 1, true) and line:find("2.0.0", 1, true) and not line:find("[{}]"), line)
  check(code .. ": nothing of what is switched off", not line:find(L.TAB_REACH, 1, true) and not line:find("Most Wanted", 1, true)
    and not line:find(L.REACHB_POST, 1, true), line)
  local R = W.reload(code); R.tick(60)
  check(code .. ": once", find(R, R.ns.Start.NewsLine200()) == 0)
  check(code .. ": no error", W.errors() == 0)
end
do
  local d = db({ news1100 = "none" })
  local W = J.world("deDE", { db = d }); W.tick(60)
  local _, a = find(W, W.ns.L.NEWS1100_INPUT)
  local _, b = find(W, W.ns.Start.NewsLine200())
  check("from 1.9.0: 1.10.0 first, then 2.0.0", a and b and a < b and d.settings.news1100 == true and d.settings.news200 == true, tostring(a) .. " " .. tostring(b))
end
do
  local d = db()
  local W = J.world("deDE", { db = d, skip = { ["RealmUI.lua"] = true, ["RealmHonorUI.lua"] = true, ["RealmBountyUI.lua"] = true } }); W.tick(60)
  check("before the restart: no line, no marker", find(W, W.ns.Start.NewsLine200()) == 0 and d.settings.news200 == nil)
  local R = W.reload("deDE"); R.tick(60)
  check("after it: the line", find(R, R.ns.Start.NewsLine200()) == 1)
end
do
  local d = db()
  local W = J.world("deDE", { db = d })
  W.AM.inCombat, W.BM.combat = true, true
  W.tick(60)
  check("nothing in combat", d.settings.news200 == nil)
  W.combat(false)
  check("after the fight", find(W, W.ns.Start.NewsLine200()) == 1)
end
do
  local W = J.world("deDE", { db = nil, whole = true }); W.tick(60)
  local st = _G.DeathNoteDB.settings
  check("new installation: markers at once, no line", st.news200 == true and st.news1100 == true and find(W, W.ns.Start.NewsLine200()) == 0)
end
J.done("text200 news")
