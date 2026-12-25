-- 2.0.0 reach: every state of the channel has its one sentence; reports heard give the situation.
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
for _, lang in ipairs({ "deDE", "ruRU" }) do
  local W = Q.world("notebook", lang, { join = true })
  local ns, L = W.ns, W.L
  local st = "waiting"
  ns.RealmNet = { State = function() return st end }
  W.open()
  local A = W.ru.area
  local function say(s) st = s; ns:Fire("REALM_STATE", s); W.tick(1); W.settle(); return A.say._text end
  for s, key in pairs({ waiting = "REACH_ST_WAIT", alone = "REACH_ST_ALONE", blocked = "REACH_ST_BLOCKED", full = "REACH_ST_FULL",
                        moved = "REACH_ST_MOVED", off = "REACH_ST_WAIT", live = "REACH_ST_ALONE", nonsense = "REACH_ST_ALONE" }) do
    check(lang .. " " .. s .. " with nobody heard", say(s) == L[key], A.say._text)
  end
  W.wanted(2); W.pass()
  local from = say("live")
  check(lang .. " live: number of players and the time", from:find("10", 1, true) and from ~= L.REACH_ST_ALONE, from)
  check(lang .. " alone and moved with reports: the situation", say("alone"):find("10", 1, true) and say("moved"):find("10", 1, true))
  check(lang .. " blocked and full say it although reports are there", say("blocked") == L.REACH_ST_BLOCKED and say("full") == L.REACH_ST_FULL)
  local stats = W.R.Stats
  W.R.Stats = function() local s = stats(); s.starting = true; return s end
  check(lang .. " starting", say("live") == L.REACH_ST_START)
  W.R.Stats = stats
  ns.RealmNet = { State = function() error("broken") end }
  check(lang .. " a broken channel: still a sentence", (say("x") or "") ~= "")
  ns.RealmNet = nil
  check(lang .. " without the channel: the core's own state", say("x") == L.REACH_ST_WAIT)
  check(lang .. " who sees it", A.sees:IsVisible() and A.sees.text._text == L.REACH_SEES)
end
-- with the real channel (RealmNet.lua): every state it names has a sentence, nothing before the yes, off after leaving
do
  local W = Q.world("notebook", "deDE", { net = true })
  local L, N = W.L, W.ns.RealmNet
  W.open()
  check("real channel: asking before the answer", N.State() == "asking" and W.ru.ask:IsVisible(), N.State())
  W.click(W.ru.ask.yes); W.tick(1); W.settle()
  local st = N.State()
  check("real channel: after the yes its state has a sentence", st ~= "asking" and st ~= "off" and W.ru.area.say:IsVisible() and (W.ru.SAY[st] or st == "live")
    and W.ru.area.say._text ~= "", st .. ": " .. tostring(W.ru.area.say._text))
  W.tick(30); W.settle()
  st = N.State()
  check("real channel: and later on", W.ru.area.say._text == (L[W.ru.SAY[st] or "REACH_ST_ALONE"]), st .. ": " .. tostring(W.ru.area.say._text))
  W.click(W.ru.area.leave); W.settle()
  check("real channel: off after leaving", N.State() == "off" and W.ru.ask:IsVisible(), N.State())
end
Q.done("reach200 zustand")
