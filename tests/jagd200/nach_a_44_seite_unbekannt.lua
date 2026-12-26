-- after-hunt 200 a 44: a character whose side the client does not name (UnitFactionGroup says nothing, or neutral). The part
-- does not run, but the tab said "Quiet around here" as if it listened. It has to say that the side is not known.
-- Run from the project root: luajit tests/jagd200/nach_a_44_seite_unbekannt.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { gold = 500 })
local L, ns = W.L, W.ns
local ask = _G.UnitFactionGroup
local function side(fn) rawset(_G, "UnitFactionGroup", fn); rawset(W.G, "UnitFactionGroup", fn) end
side(function() return "Neutral", "Neutral" end)
W.R.SetJoin(true); W.settle()      -- (asks the client anew, as the login does)
check("setup: joined, but the part does not run", W.R.Joined() == true and not W.R.Enabled() and #W.R.List() == 0)
W.open()
check("the situation names the reason", W.ru.area.say._text == L.REACH_ST_NOSIDE, W.ru.area.say._text)
for _, v in ipairs({ "wanted", "bounty", "avengers" }) do
  W.ru.SetView(v); W.settle()
  local t = D.texts(W, W.RP())
  check(v .. ": the page says it too, no 'quiet around here', no 'nobody'", t:find(L.REACH_ST_NOSIDE, 1, true) ~= nil
    and not t:find(L.EMPTY_REACH_SUB, 1, true) and not t:find(L.EMPTY_REACHB_HEAD, 1, true), t)
end
W.ru.SetView("wanted"); W.ru.SetWhat("me", 2); W.settle()
check("a filter does not change that", D.texts(W, W.RP()):find(L.REACH_ST_NOSIDE, 1, true) ~= nil, D.texts(W, W.RP()))
W.ru.SetWhat("all", 1)
side(ask or function() return "Horde", "Horde" end)
W.R.SetJoin(true); W.pass()
check("the side is known: the list as before", W.R.Enabled() and #W.rows() == 1 and W.ru.area.say._text ~= L.REACH_ST_NOSIDE, W.ru.area.say._text)
check("no error", W.errors() == 0, select(2, W.errors()))
D.done("nach a 44 seite unbekannt")
