-- 1.9.0 bounty (K10): the line after the update (news190) once for everybody who had the book before, after the chain of
-- 1.8.0 when he has not seen that one yet; never for a new installation, never in combat; without BountyUI.lua (an
-- update while the game ran: a new file comes only with the restart) neither the line nor its marker. The line names
-- the tab in the words of the language. Names made up. Usage: luajit tests/ui/kg190_news.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function count(W, text)
  local n = 0
  for _, l in ipairs(W.chat()) do if plain(l):find(plain(text), 1, true) then n = n + 1 end end
  return n
end
local function db(extra)
  local st = { welcomed = true, firstRun = "done" }
  for k, v in pairs(extra or {}) do st[k] = v end
  return { version = 5, settings = st, enemies = {}, deaths = {} }
end
local SEEN180 = { news180 = true, news171 = true, news170 = true, news164 = true, news160 = true, news150 = true, news140 = true }
local function with(t, k, v) local o = {}; for a, b in pairs(t) do o[a] = b end; o[k] = v; return o end

for _, code in ipairs({ "deDE", "enUS" }) do
  do -- from 1.8.0: only the line of 1.9.0
    local d = db(with(SEEN180, "lang", code))
    local W = J.world(code, { db = d })
    W.tick(60)
    local S, L = W.ns.Start, W.ns.L
    local line = S.NewsLine190()
    check(code .. " news190: eine Zeile", count(W, line) == 1)
    check(code .. " news190: nennt den Reiter", line:find(L.TAB_BOUNTY, 1, true) ~= nil and not line:find("[{}]"), line)
    check(code .. " news190: nicht die von 1.8.0", count(W, S.NewsLine180()) == 0)
    check(code .. " news190: Merker", d.settings.news190 == true)
    local R = W.reload(code)
    R.tick(60)
    check(code .. " news190: nach dem Neuladen keine zweite", count(R, R.ns.Start.NewsLine190()) == 0)
  end
  do -- from 1.7.1: the line of 1.8.0 first, then this one
    local d = db(with(with(SEEN180, "news180", nil), "lang", code))
    local W = J.world(code, { db = d })
    W.tick(60)
    local S = W.ns.Start
    local a, b
    for i, l in ipairs(W.chat()) do
      if plain(l):find(plain(S.NewsLine180()), 1, true) then a = i end
      if plain(l):find(plain(S.NewsLine190()), 1, true) then b = i end
    end
    check(code .. " aus 1.7.1: erst 1.8.0, dann 1.9.0", a and b and a < b, tostring(a) .. " " .. tostring(b))
    check(code .. " aus 1.7.1: beide Merker", d.settings.news180 == true and d.settings.news190 == true)
  end
end
do -- without BountyUI.lua: no line, no marker (it comes with the restart)
  local d = db(SEEN180)
  local W = J.world("deDE", { db = d, skip = { ["BountyUI.lua"] = true } })
  W.tick(60)
  check("ohne BountyUI: keine Zeile, kein Merker", count(W, W.ns.L.CHAT_NEWS_190:sub(1, 12)) == 0 and d.settings.news190 == nil)
  check("ohne BountyUI: kein Reiter Kopfgeld", (function()
    local F = rawget(W.G or {}, "DeathNoteFrame")
    if not F then return true end
    for _, t in ipairs(F.tabs or {}) do if t.id == "bounty" and t:IsShown() then return false end end
    return true
  end)())
end
do -- in combat: waits
  local d = db(SEEN180)
  local W = J.world("deDE", { db = d })
  W.AM.inCombat, W.BM.combat = true, true
  W.tick(60)
  check("news190: nichts im Kampf", d.settings.news190 == nil)
  W.combat(false)
  check("news190: nach dem Kampf", count(W, W.ns.Start.NewsLine190()) == 1)
end
do -- a new installation: no line, every marker at once
  local W = J.world("deDE", { db = nil, whole = true })
  W.tick(4)
  local st = _G.DeathNoteDB.settings
  check("neu: Merker 1.9.0 und 1.8.0 sofort", st.news190 == true and st.news180 == true)
end
J.done()
