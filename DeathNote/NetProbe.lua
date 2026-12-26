-- DeathNote - NetProbe.lua (1.11.0 net)
-- /dn probe net: the guided test of a chat channel of our own for addon messages, for two or three testers. Logic only;
-- the window is NetProbeUI.lua. A tool for testers, never part of a feature: nothing here runs until its window is open,
-- and no channel is joined before a button is pressed. Closing the window (or a reload) leaves the channel.
--
-- One button per step, one result per step and day ("go", "no", "unclear") in DeathNoteDB.probe.net. A test counts as
-- "go" only when the OTHER client answered in the channel that it heard the message; result code 0 only means queued.
-- No answer in ANSWER seconds: "no" when a code or a later refusal was seen (or the other one is heard but does not
-- hear us: one direction), else "unclear" (nobody there).
--
-- Wire (prefix RevengeBookNet, fields split by tab, first field P1; anything else is dropped):
--   P1 N n session textName faction rules server way        a test message; textName is a WRONG name on purpose
--   P1 A n session heardAs faction rules server extra       the answer: "heard number n of <sender of the event>"
--   P1 L i session                                          one message of the throttle step (counted, not answered)
--   P1 E n session textName faction rules server accepted   its end; extra of the answer = how many L were heard
--   P1 G n session name guid day                            GUID of an enemy; extra of the answer = same, diff, none
-- session is a random number per start of the client; an answer is mine when it carries mine (never by name).
--
-- DeathNoteDB.probe.net = { v, days = { ["2026-12-26"] = { s1 = { res, at, why, info } .. s12 } }, states (sent, heard and
-- refused per state), senders (event name against text name), sides (faction/rules heard), codes (per way), log (notices
-- of the channel), guids (own marks per name and day), heardGuids, chan (numbers before and after the join), throttle }.
-- The counters of the first test (1.6.0) stay where they were: DeathNoteDB.probe.call.net.

local ADDON, ns = ...
local Util = ns.Util
local IsSecret, Str, Num, True, Call_ = Util.IsSecret, Util.Str, Util.Num, Util.True, Util.Call

local Net = {}
ns.NetProbe = Net

local C = {
  PREFIX = "RevengeBookNet", PROTO = "P1",
  NAMES = { "RevengeBookNet1", "RevengeBookNet2", "RevengeBookNet3" },   -- no "-" allowed in a channel name
  JOIN_WAIT = 2, JOIN_TRIES = 2,     -- seconds until the number is looked up, how often per name
  ANSWER = 10,                       -- seconds an answer may take
  ONEWAY = 120,                      -- the other one heard in this time but no answer: one direction only
  LOAD_MAX = 30,                     -- messages of the throttle step per session, its end message included
  LOAD_FREE = 10,                    -- a refusal up to here is a failure, later it is the measured limit
  ACK_MINUTE = 20,                   -- answers per minute at most
  PW_STAY = 5, PASSWORD = "probe",
  RELOAD_FOR = 600, ZONE_FOR = 120,  -- seconds a send counts as "after a reload" / "after a zone change"
  DAYS = 7, SENDERS = 20, LOG = 40, MARKS = 10, MARK_DAYS = 5, CODES = 12, SIDES = 12,
  FAKE = "Grimmzahn Probe",          -- the wrong name in the text (the book's sample name)
}
Net.C = C
Net.STEPS = 12
Net.STATES = { "combat", "instance", "reload", "zone" }   -- "calm" is counted too, but not asked for

-- seconds before message i of the throttle step
function Net.LoadGap(i)
  if i <= 8 then return 1.5 elseif i <= 14 then return 1 elseif i <= 20 then return 0.6 end
  return 0.3
end

local open, joined, joining, busy = false, nil, false, nil
local session, serial, pending = nil, 0, {}
local before, heardAt, loadSent, loadRun, loadHeard = nil, nil, 0, nil, {}
local ackTimes, pwOn, owner, hostile, pwTried = {}, false, nil, nil, false
local reloadAt, zoneAt
local epoch = 0      -- goes up when the window closes: a timer of an older one does nothing
local keep           -- the table itself: /dn probe builds DeathNoteDB.probe anew

local function now() return time() end
local function After(d, fn)
  local e = epoch
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(d, function() if e == epoch then fn() end end) end
end
local function api(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end
local function inCombat() return True(Call_(_G.InCombatLockdown)) end
local function changed() ns:Fire("NETPROBE_UPDATED") end
local function clean(s, max)
  s = Str(s)
  if not s then return nil end
  return ns.Guild.Proto.CutUTF8((s:gsub("[%c|]", "")), max or 80)
end

function Net.Day(t) return date("%Y-%m-%d", t or now()) end

---------------------------------------------------------------------------
-- Stored results
---------------------------------------------------------------------------
local TABLES = { "days", "states", "senders", "sides", "codes", "log", "guids", "heardGuids" }
local RES = { go = true, no = true, unclear = true }

-- a hand-edited or broken table must not break the test (pure)
function Net.Sanitize(p)
  if type(p) ~= "table" then p = {} end
  p.v = 1
  for _, k in ipairs(TABLES) do
    if type(p[k]) ~= "table" then p[k] = {} end
    if k ~= "log" then
      for x, v in pairs(p[k]) do if type(x) ~= "string" or type(v) ~= "table" and k ~= "sides" then p[k][x] = nil end end
    end
  end
  for x, v in pairs(p.sides) do if type(v) ~= "number" then p.sides[x] = nil end end
  for _, day in pairs(p.days) do
    for id, r in pairs(day) do
      if type(r) ~= "table" or not RES[r.res] then day[id] = nil
      else
        if type(r.why) ~= "string" then r.why = nil end
        if type(r.info) ~= "string" then r.info = nil end
      end
    end
  end
  for _, s in pairs(p.states) do
    for _, f in ipairs({ "sent", "ok", "no" }) do if type(s[f]) ~= "number" then s[f] = 0 end end
  end
  for _, s in pairs(p.senders) do
    for _, f in ipairs({ "heard", "acks", "at" }) do if type(s[f]) ~= "number" then s[f] = 0 end end
  end
  for _, t in pairs(p.codes) do for c, n in pairs(t) do if type(n) ~= "number" then t[c] = nil end end end
  for _, t in pairs(p.guids) do for d, g in pairs(t) do if type(d) ~= "string" or type(g) ~= "string" then t[d] = nil end end end
  for k, t in pairs(p.heardGuids) do
    if type(t.guid) ~= "string" or type(t.day) ~= "string" then p.heardGuids[k] = nil end
  end
  if type(p.chan) ~= "table" then p.chan = nil end
  if type(p.throttle) ~= "table" then p.throttle = nil end
  return p
end

function Net.DB()
  local db = ns.Store and ns.Store.DB and ns.Store.DB()
  if type(db) ~= "table" then return nil end
  if type(db.probe) ~= "table" then db.probe = {} end
  if not keep then keep = Net.Sanitize(db.probe.net) end
  db.probe.net = keep
  return keep
end

-- keeps a map of day -> x or name -> x at n entries: the smallest by fn goes
local function trim(t, n, fn)
  while true do
    local c, low, lk = 0, nil, nil
    for k, v in pairs(t) do
      c = c + 1
      local x = fn(k, v)
      if lk == nil or x < low then low, lk = x, k end
    end
    if c <= n then return end
    t[lk] = nil
  end
end
local function bump(t, k, max)
  if t[k] == nil then
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    if n >= max then k = "other" end
  end
  t[k] = math.min(1e6, (tonumber(t[k]) or 0) + 1)
end

function Net.Result(step, day)
  local p = Net.DB()
  local d = p and p.days[day or Net.Day()]
  return d and d["s" .. step] or nil
end

-- "unclear" says nothing: it never takes the place of a measured result of the same day
local function store(step, res, why, info)
  local p = Net.DB()
  if not p then return end
  local day = Net.Day()
  local d = p.days[day]
  if not d then
    d = {}
    p.days[day] = d
    trim(p.days, C.DAYS, function(k) return k end)
  end
  local old = d["s" .. step]
  if res == "unclear" and old and old.res ~= "unclear" then return end
  d["s" .. step] = { res = res, at = now(), why = why, info = info }
end

-- the newest day before today with any result, or nil
function Net.EarlierDay()
  local p, best = Net.DB(), nil
  for d, x in pairs(p and p.days or {}) do
    if d < Net.Day() and next(x) and (not best or d > best) then best = d end
  end
  return best
end

-- the newest measured result of a step over all days, else "unclear"
function Net.Best(step)
  local p, bd, br = Net.DB(), nil, nil
  for d, x in pairs(p and p.days or {}) do
    local r = x["s" .. step]
    if r and r.res ~= "unclear" and (not bd or d > bd) then bd, br = d, r end
  end
  return br and br.res or "unclear", br and br.why or nil, bd
end

-- Plan 3.4, the switch: green = steps 1, 4, 6, 7 and 9 work; red = step 1 fails in both directions; yellow = step 1
-- works at least one way and something else is missing; open = step 1 is not measured. get(step) -> res, why (pure)
function Net.Switch(get)
  local r1, why = get(1)
  if r1 == "no" then return why == "oneway" and "yellow" or "red" end
  if r1 ~= "go" then return "open" end
  for _, s in ipairs({ 4, 6, 7, 9 }) do
    if get(s) ~= "go" then return "yellow" end
  end
  return "green"
end
function Net.Suggest() return Net.Switch(Net.Best) end

---------------------------------------------------------------------------
-- Wire (pure)
---------------------------------------------------------------------------
local FIELDS = { N = 9, A = 9, L = 4, E = 9, G = 7 }

function Net.Encode(kind, ...)
  local out = { C.PROTO, kind }
  for i = 1, select("#", ...) do out[#out + 1] = ns.Guild.Proto.Escape((select(i, ...))) end
  local s = table.concat(out, "\t")
  if #out ~= FIELDS[kind] or #s > 255 then return nil end
  return s
end

-- text -> { kind, n, session, ... } or nil. Never raises.
function Net.Decode(text)
  if IsSecret(text) or type(text) ~= "string" then return nil end
  if #text > 255 or text:sub(1, #C.PROTO + 1) ~= C.PROTO .. "\t" then return nil end
  local f = {}
  for x in (text .. "\t"):gmatch("([^\t]*)\t") do
    f[#f + 1] = ns.Guild.Proto.Unescape(x)
    if f[#f] == nil or #f > 9 then return nil end
  end
  local kind = f[2]
  if not FIELDS[kind] or #f ~= FIELDS[kind] then return nil end
  if not f[3]:match("^%d+$") or #f[3] > 6 or not f[4]:match("^%d+$") or #f[4] > 12 then return nil end
  for i = 5, #f do if #f[i] > 80 then return nil end end
  local m = { kind = kind, n = tonumber(f[3]), session = f[4] }
  if kind == "G" then
    m.name, m.guid, m.day = f[5], f[6], f[7]
    if m.name == "" or not m.guid:match("^Player%-[%x%-]+$") or not m.day:match("^%d%d%d%d%-%d%d%-%d%d$") then return nil end
  elseif kind ~= "L" then
    m.text, m.faction, m.rules, m.server, m.extra = f[5], f[6], f[7], f[8], f[9]
    if #m.faction > 20 or #m.rules > 40 or #m.server > 12 or #m.extra > 12 then return nil end
  end
  return m
end

---------------------------------------------------------------------------
-- What this client is
---------------------------------------------------------------------------
-- faction, ruleset (from the realm's internal name while the client still gives one), the server part of the own GUID
function Net.Self()
  local faction = clean(Call_(_G.UnitFactionGroup, "player"), 20) or "?"
  local realm = clean(Call_(_G.GetRealmName), 40) or ""
  local rules = realm:match("RPPvP") or realm:match("PvP") or realm:match("PvE") or realm:match("RP") or (realm == "" and "?" or realm)
  local guid = clean(Call_(_G.UnitGUID, "player"), 60)
  local server = guid and guid:match("^Player%-(%d+)%-")
  return faction, rules, server and #server <= 12 and server or "?"
end

-- the states a send counts for now
function Net.StatesNow()
  local out, gt = {}, GetTime()
  if inCombat() then out[#out + 1] = "combat" end
  if not Util.IsOpenWorld() then out[#out + 1] = "instance" end
  if reloadAt and gt - reloadAt < C.RELOAD_FOR then out[#out + 1] = "reload" end
  if zoneAt and gt - zoneAt < C.ZONE_FOR then out[#out + 1] = "zone" end
  if #out == 0 then out[1] = "calm" end
  return out
end
local function countState(list, field)
  local p = Net.DB()
  if not p then return end
  for _, s in ipairs(list) do
    local t = p.states[s]
    if not t then t = { sent = 0, ok = 0, no = 0 }; p.states[s] = t end
    t[field] = t[field] + 1
  end
end

-- true: neither guildmate nor friend; false: one of them; nil: the client names him too short to tell
function Net.IsStranger(short)
  if IsSecret(short) or type(short) ~= "string" then return nil end
  local G, F = ns.Guild, ns.Friends
  if G and G.IsGuildmate and G.IsGuildmate(short) then return false end
  if F and F.Vouch and F.Vouch(short) then return false end
  local first = (short:match("^(%S+)") or short):lower()
  local function same(n)
    n = Str(n)
    return n ~= nil and (n:match("^([^%s%-]+)") or n):lower() == first
  end
  local FL = _G.C_FriendList
  for i = 1, math.min(200, Num(Call_(FL and FL.GetNumFriends)) or 0) do
    local info = Call_(FL.GetFriendInfoByIndex, i)
    if not IsSecret(info) and type(info) == "table" and same(info.name) then return false end
  end
  local BN = _G.C_BattleNet
  for i = 1, math.min(200, Num(Call_(_G.BNGetNumFriends)) or 0) do
    local a = Call_(BN and BN.GetFriendAccountInfo, i)
    local g = not IsSecret(a) and type(a) == "table" and a.gameAccountInfo or nil
    if not IsSecret(g) and type(g) == "table" and same(g.characterName) then return false end
  end
  if True(Call_(_G.IsInGuild)) then
    -- the roster may name guildmates without surname: the same first name counts as one of them here
    for i = 1, math.min(1000, Num(Call_(_G.GetNumGuildMembers)) or 0) do
      if same((Call_(_G.GetGuildRosterInfo, i))) then return false end
    end
    if not short:find(" ", 1, true) then return nil end
  end
  return true
end

---------------------------------------------------------------------------
-- The channel
---------------------------------------------------------------------------
local function channelId(name)
  local f = api("GetChannelName")
  local id = f and Num(Call_(f, name))
  return id and id > 0 and id or nil
end
local function channelAt(i)
  local f = api("GetChannelName")
  if not f then return nil end
  local _, name = Call_(f, i)
  return clean(name, 60)
end
-- is the channel listed in a chat window? true, false or nil (the client cannot say)
local function shownInChat(name)
  local f = api("GetChatWindowChannels")
  if not f then return nil end
  for w = 1, math.min(20, Num(rawget(_G, "NUM_CHAT_WINDOWS")) or 10) do
    local list = { pcall(f, w) }
    if not list[1] then return nil end
    for i = 2, table.maxn(list) do
      local s = Str(list[i])
      if s and s:lower() == name:lower() then return true end
    end
  end
  return false
end

function Net.Channel()
  if joined then return joined, channelId(joined) end
end

-- joins (only a button gets here): the first name that gives a number wins; done(ok)
local function join(done)
  if joined and channelId(joined) then return done(true) end
  if joining then return end
  local fn = api("JoinTemporaryChannel") or api("JoinChannelByName")
  if not fn then return done(false, "noapi") end
  joining = true
  before = { a = channelAt(1), b = channelAt(2) }
  local function try(i)
    local name = C.NAMES[i]
    if not name then joining = false; return done(false, "nochannel") end
    joined = name        -- the notices of the name being tried count as ours
    Call_(fn, name)
    local function look(k)
      if channelId(name) then
        joining = false
        local p = Net.DB()
        if p then p.chan = { name = name, id = channelId(name), at = now(), before1 = before.a, before2 = before.b,
          after1 = channelAt(1), after2 = channelAt(2), shown = shownInChat(name) } end
        return done(true)
      end
      if k < C.JOIN_TRIES then return After(C.JOIN_WAIT, function() look(k + 1) end) end
      -- a join that is still on its way must not leave us in a second channel
      Call_(api("LeaveChannelByName"), name)
      joined = nil
      try(i + 1)
    end
    After(C.JOIN_WAIT, function() look(1) end)
  end
  try(1)
end

local function clearPassword()
  if pwOn and joined then
    pwOn = false
    Call_(api("SetChannelPassword"), joined, "")
  end
end
local function leave()
  clearPassword()
  local name = joined
  joined, joining = nil, false      -- first: the notice "you left" is not somebody else's doing
  if name then Call_(api("LeaveChannelByName"), name) end
end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------
-- way: "id" (the channel's number as text), "name", "yell"; returns accepted, code
local function send(text, way)
  local target
  if way ~= "yell" then
    local id = joined and channelId(joined)
    if not id then return false, "nochannel" end
    target = way == "name" and joined or tostring(id)
  end
  if not text then return false, "encode" end
  local ok, code = ns.Call.SendOne(C.PREFIX, text, way == "yell" and "YELL" or "CHANNEL", target)
  local p = Net.DB()
  if p then
    p.codes[way] = p.codes[way] or {}
    bump(p.codes[way], tostring(code), C.CODES)
  end
  return ok, tostring(code)
end

local function finish(x)
  if x.done then return end
  local res, why, info = x.judge(x, true)
  x.done = true
  if busy == x.step then busy = nil end
  store(x.step, res, why, info)
  changed()
end
-- something came in for x: is that enough for a result before the time is up?
local function check(x)
  if x.done or x.part then return end
  local res = x.judge(x, false)
  if res then finish(x) end
end

-- why it failed or stayed unclear when no answer came
local function silent(x)
  if not x.ok then return "no", "code", x.code end
  if x.refused then return "no", "refused", x.refused end
  if x.way ~= "yell" and heardAt and GetTime() - heardAt < C.ONEWAY then return "no", "oneway" end
  return "unclear", "noack"
end

local function newPing(step, judge)
  serial = serial + 1
  local x = { step = step, n = serial, judge = judge, acks = {}, sent = GetTime(), states = Net.StatesNow() }
  pending[serial] = x
  pending[serial - 20] = nil
  return x
end
local function ping(step, way, judge, text)
  local x = newPing(step, judge)
  local f, r, s = Net.Self()
  x.way = way
  x.ok, x.code = send((text or function(n) return Net.Encode("N", n, session, C.FAKE, f, r, s, way) end)(x.n), way)
  countState(x.states, "sent")
  if not x.ok then countState(x.states, "no"); x.counted = true end
  After(C.ANSWER, function()
    if x.ok and x.refused and not x.counted and #x.acks == 0 then countState(x.states, "no"); x.counted = true end
    finish(x)
  end)
  if not x.ok then finish(x) end
  return x
end

---------------------------------------------------------------------------
-- The judges: judge(x, final) -> res, why, info (nil: go on waiting)
---------------------------------------------------------------------------
local function answered(x)
  local a = x.acks[1]
  return a and ("%.2f s, %s, code %s"):format(a.dt, a.from, tostring(x.code))
end
local function plainJudge(x, final)
  if x.acks[1] then return "go", nil, answered(x) end
  if final then return silent(x) end
end

local function strangerJudge(x, final)
  for _, a in ipairs(x.acks) do if a.stranger then return "go", nil, a.from end end
  if not final then return nil end
  if x.acks[1] then return "unclear", "nostranger", ("%d"):format(#x.acks) end
  return silent(x)
end

-- how the other client saw my sender: my full name, whatever the text said
function Net.JudgeName(heard, name, surname)
  if heard == "?secret" then return "no", "secret" end
  local short = heard:match("^([^%-]+)") or heard
  short = short:lower()
  if heard:lower():find(C.FAKE:lower(), 1, true) then return "no", "textname", heard end
  if not name then return "unclear", "ownname", heard end
  local first = name:lower()
  if not surname then
    if short == first then return "unclear", "ownname", heard end
    return "no", "othername", heard
  end
  local full = first .. " " .. surname:lower()
  if short == full or heard:lower():sub(1, #full) == full:gsub(" ", "-") then return "go", nil, heard end
  if short == first then return "no", "firstname", heard end
  return "no", "othername", heard
end
local function nameJudge(x, final)
  local a = x.acks[1]
  if a then
    local n, s = Call_(_G.UnitName, "player")
    return Net.JudgeName(a.heardAs, Str(n), Str(s))
  end
  if final then return silent(x) end
end

local function sidesInfo()
  local p, list = Net.DB(), {}
  for k, v in pairs(p and p.sides or {}) do list[#list + 1] = k .. " " .. v end
  table.sort(list)
  return table.concat(list, ", ")
end
local function sideJudge(x, final)
  local mine = Net.Self()
  for _, a in ipairs(x.acks) do
    if mine ~= "?" and a.faction ~= "?" and a.faction ~= mine then return "go", nil, sidesInfo() end
  end
  if not final then return nil end
  if x.acks[1] then return "unclear", "oneside", sidesInfo() end
  return silent(x)
end

-- all four states confirmed: go; one of them refused and never confirmed: no
function Net.JudgeStates(states)
  local info, open_, bad = {}, {}, {}
  for _, s in ipairs(Net.STATES) do
    local t = states[s] or { sent = 0, ok = 0, no = 0 }
    info[#info + 1] = ("%s %d/%d"):format(s, t.ok, t.sent)
    if t.ok == 0 then
      if t.no > 0 then bad[#bad + 1] = s else open_[#open_ + 1] = s end
    end
  end
  info = table.concat(info, ", ")
  if #bad > 0 then return "no", "states", info, bad end
  if #open_ > 0 then return "unclear", "states", info, open_ end
  return "go", nil, info
end
function Net.StatesLeft()
  local p = Net.DB()
  local _, _, _, left = Net.JudgeStates(p and p.states or {})
  return left or {}
end
local function stateJudge(x, final)
  if not x.acks[1] and not final then return nil end
  local res, why, info = Net.JudgeStates(Net.DB().states)
  if res == "unclear" and not x.acks[1] then res, why = silent(x) end
  return res, why, info
end

---------------------------------------------------------------------------
-- The steps
---------------------------------------------------------------------------
local run = {}

run[1] = function() ping(1, "id", plainJudge) end

run[2] = function()
  -- the number decides (the feature sends that way); the name is only noted
  local byId
  local function both(x, final)
    local r, why, info = plainJudge(byId, final)
    if not r then return nil end
    if not final and not x.acks[1] and x.ok then return nil end
    local nr, nwhy, ninfo = plainJudge(x, true)
    return r, why, ("number: %s; name: %s %s"):format(info or why or r, nr, tostring(nr == "go" and "" or ninfo or nwhy))
  end
  byId = newPing(2, plainJudge)
  byId.part = true       -- no result of its own
  local f, r, s = Net.Self()
  byId.ok, byId.code = send(Net.Encode("N", byId.n, session, C.FAKE, f, r, s, "id"), "id")
  countState(byId.states, "sent")
  if not byId.ok then countState(byId.states, "no"); byId.counted = true end
  After(1, function()
    -- a refused name is no result yet: the answer to the number has its time
    local x = newPing(2, both)
    x.ok, x.code = send(Net.Encode("N", x.n, session, C.FAKE, f, r, s, "name"), "name")
    byId.other = x
    After(C.ANSWER, function() finish(x) end)
    check(x)
  end)
end

run[3] = function() ping(3, "id", strangerJudge) end
run[4] = function() ping(4, "id", nameJudge) end
run[5] = function() ping(5, "id", sideJudge) end

run[6] = function()
  local p = Net.DB()
  local c = p and p.chan or {}
  local info = ("/1 %s > %s, /2 %s > %s, chat window %s"):format(tostring(c.before1), tostring(c.after1), tostring(c.before2),
    tostring(c.after2), c.shown == nil and "?" or tostring(c.shown))
  busy = nil
  if not c.before1 and not c.before2 then store(6, "unclear", "nogeneral", info)
  elseif c.before1 ~= c.after1 or c.before2 ~= c.after2 then store(6, "no", "moved", info)
  elseif c.shown == true then store(6, "no", "shown", info)
  else store(6, "go", nil, info) end
end

run[7] = function() ping(7, "id", stateJudge) end

-- slowly faster, LOAD_MAX messages per session at most (the end message included), stops at the first refusal
run[8] = function()
  local r = { sent = 0, accepted = 0 }
  if inCombat() then busy = nil; store(8, "unclear", "combat"); return end
  if loadSent >= C.LOAD_MAX - 1 then busy = nil; store(8, "unclear", "cap"); return end
  loadRun = r
  local function over()
    loadRun = nil
    if r.bad and r.sent <= C.LOAD_FREE then
      -- refused at once: nothing to ask the other one about
      busy = nil
      store(8, "no", "code", ("%s at %d"):format(r.bad, r.sent))
    end
    local p = Net.DB()
    if p then p.throttle = { at = now(), sent = r.sent, accepted = r.accepted, code = r.bad, gap = r.gap } end
    changed()
    if r.bad and r.sent <= C.LOAD_FREE then return end
    After(C.ANSWER, function()
      if inCombat() or loadSent >= C.LOAD_MAX then busy = nil; store(8, "unclear", "combat"); return end
      loadSent = loadSent + 1
      local f, ru, s = Net.Self()
      ping(8, "id", function(x, final)
        local a = x.acks[1]
        local info = ("%d of %d sent, first refusal %s, gap %.1f s"):format(r.accepted, r.sent, tostring(r.bad or "-"), r.gap or 0)
        if a then
          local got = tonumber(a.extra) or 0
          if p then p.throttle.heard = got end
          if got < r.accepted then return "no", "lost", info .. (", heard %d"):format(got) end
          return "go", nil, info .. (", heard %d"):format(got)
        end
        if final then local re, why = silent(x); return re, why, info end
      end, function(n) return Net.Encode("E", n, session, C.FAKE, f, ru, s, r.accepted) end)
    end)
  end
  local function one()
    if r.stop or inCombat() or loadSent >= C.LOAD_MAX - 1 then return over() end
    loadSent, r.sent = loadSent + 1, r.sent + 1
    r.gap = Net.LoadGap(r.sent)
    local ok, code = send(Net.Encode("L", r.sent, session), "id")
    if not ok then r.bad = code; return over() end
    r.accepted = r.accepted + 1
    changed()
    After(Net.LoadGap(r.sent + 1), one)
  end
  one()
end

-- who owns the channel, and can the owner lock it?
local function judgeOwner()
  local info = "owner " .. tostring(owner or "?")
  if hostile then return "no", "taken", info .. ", " .. hostile end
  if pwTried and owner and ns.Guild.IsMe((ns.Guild.SenderName(owner))) then return "go", nil, info .. ", password without effect" end
  return "unclear", pwTried and "notowner" or "nopassword", info
end
run[9] = function()
  Call_(api("DisplayChannelOwner"), joined)
  After(3, function() busy = nil; store(9, judgeOwner()); changed() end)
end

-- the button "Set password (test)": sets one, takes it off again after PW_STAY seconds
function Net.Password()
  if not open or busy then return false end
  busy = 9
  changed()
  join(function(ok, why)
    local fn = api("SetChannelPassword")
    if not ok or not fn then busy = nil; store(9, "unclear", "join", ok and "noapi" or why); return changed() end
    Call_(api("DisplayChannelOwner"), joined)
    After(1, function()
      pwOn, pwTried = true, true
      Call_(fn, joined, C.PASSWORD)
      After(C.PW_STAY, function()
        clearPassword()
        After(2, function() busy = nil; store(9, judgeOwner()); changed() end)
      end)
    end)
  end)
  return true
end

-- my marks of one name against each other and against the other client's mark of the same day
function Net.JudgeGuid(marks, heard, day)
  local mine = marks and marks[day]
  if not mine then return "unclear", "nomark" end
  local days = 0
  for d, g in pairs(marks) do
    if d ~= day then
      days = days + 1
      if g ~= mine then return "no", "nextday", d end
    end
  end
  local info = days > 0 and "earlier day same" or "earlier day open"
  if not heard or heard.day ~= day then return "unclear", "second", info end
  if heard.guid ~= mine then return "no", "otherguid", info end
  return "go", nil, info
end
local function guidJudge(name)
  return function(x, final)
    local p = Net.DB()
    local res, why, info = Net.JudgeGuid(p.guids[name], p.heardGuids[name], Net.Day())
    if res ~= "unclear" then return res, why, info end
    local a = x.acks[1]
    if a and a.extra == "same" then return "go", nil, info end
    if a and a.extra == "diff" then return "no", "otherguid", info end
    if a then return "unclear", "second", info end
    if final then local r, w = silent(x); return r, w, info end
  end
end
run[10] = function()
  local n, s = Call_(_G.UnitName, "target")
  local isPlayer = True(Call_(_G.UnitIsPlayer, "target"))
  local guid = Call_(_G.UnitGUID, "target")
  busy = nil
  if IsSecret(guid) or IsSecret(n) then store(10, "no", "secret"); return end
  n, s, guid = clean(n, 40), clean(s, 40), clean(guid, 60)
  if not isPlayer or not n or not guid then store(10, "unclear", "target"); return end
  local name, p = s and (n .. " " .. s) or n, Net.DB()
  p.guids[name] = p.guids[name] or {}
  p.guids[name][Net.Day()] = guid
  trim(p.guids[name], C.MARK_DAYS, function(d) return d end)
  trim(p.guids, C.MARKS, function(k, v)
    local last = ""
    for d in pairs(v) do if d > last then last = d end end
    return last .. (k == name and "~" or "")
  end)
  busy = 10
  ping(10, "id", guidJudge(name), function(num) return Net.Encode("G", num, session, name, guid, Net.Day()) end)
end

-- step 1 once more on a later day; counts for step 1 of today as well
run[11] = function()
  ping(11, "id", function(x, final)
    local res, why, info = plainJudge(x, final)
    if not res then return nil end
    store(1, res, why, info)
    if res ~= "go" then return res, why, info end
    local p = Net.DB()
    for d, r in pairs(p.days) do
      if d < Net.Day() and r.s1 and r.s1.res == "go" then return "go", nil, d end
    end
    return "unclear", "firstday"
  end)
end

-- only measured, never part of a feature
run[12] = function() ping(12, "yell", plainJudge) end

-- a button was pressed: joins when needed, then runs the step; false while another one runs
function Net.Step(step)
  if not open or busy or not run[step] then return false end
  busy = step
  changed()
  if step == 12 then run[12](); changed(); return true end
  join(function(ok, why)
    if ok then
      run[step]()
    else
      busy = nil
      store(step, "no", "join", hostile or why)
      if step == 11 then store(1, "no", "join", hostile or why) end
    end
    changed()
  end)
  return true
end
function Net.Busy() return busy end
function Net.LoadCount() return loadSent end

---------------------------------------------------------------------------
-- Receiving
---------------------------------------------------------------------------
local function answer(m, sender, way, extra)
  if loadRun then return end    -- an answer in between would spoil the measurement
  local gt = GetTime()
  for i = #ackTimes, 1, -1 do if gt - ackTimes[i] >= 60 then table.remove(ackTimes, i) end end
  if #ackTimes >= C.ACK_MINUTE then return end
  ackTimes[#ackTimes + 1] = gt
  local f, r, s = Net.Self()
  send(Net.Encode("A", m.n, m.session, sender, f, r, s, extra or ""), way)
end

function Net.OnAddon(_, prefix, text, channel, sender)
  if IsSecret(prefix) or prefix ~= C.PREFIX or not open then return end
  if IsSecret(channel) or type(channel) ~= "string" then return end
  local way = channel == "YELL" and "yell" or channel == "CHANNEL" and joined and "id" or nil
  local m = way and Net.Decode(text)
  local p = Net.DB()
  if not m or not p then return end
  local from = "?secret"
  if not IsSecret(sender) then from = clean(sender) or "?" end
  if m.session == session and m.kind ~= "A" then return end      -- my own echo
  local e = p.senders[from]
  if not e then
    e = { heard = 0, acks = 0, at = 0 }
    p.senders[from] = e
  end
  e.at = now()
  trim(p.senders, C.SENDERS, function(k, v) return k == from and math.huge or v.at end)
  if m.kind == "N" or m.kind == "E" then e.textName = m.text end
  if m.faction then
    e.faction, e.rules, e.server = m.faction, m.rules, m.server
    bump(p.sides, m.faction .. "/" .. m.rules, C.SIDES)
  end
  if m.kind == "A" then
    local x = m.session == session and pending[m.n]
    if not x or not x.ok or #x.acks >= 10 then return end
    e.acks = e.acks + 1
    local short = from ~= "?secret" and ns.Guild.SenderName(from) or nil
    x.acks[#x.acks + 1] = { from = from, dt = GetTime() - x.sent, heardAs = m.text, faction = m.faction, rules = m.rules,
      extra = m.extra, stranger = short ~= nil and Net.IsStranger(short) == true }
    if not x.confirmed then x.confirmed = true; countState(x.states, "ok") end
    check(x)
    if x.other then check(x.other) end
    changed()
    return
  end
  e.heard = e.heard + 1
  if way == "id" then heardAt = GetTime() end
  if m.kind == "L" then
    local n = 0
    if m.n == 1 then loadHeard[m.session] = nil end      -- a new run: an aborted one before it does not count
    for _ in pairs(loadHeard) do n = n + 1 end
    if loadHeard[m.session] or n < C.SENDERS then loadHeard[m.session] = (loadHeard[m.session] or 0) + 1 end
    return
  end
  local extra
  if m.kind == "E" then extra = tostring(loadHeard[m.session] or 0); loadHeard[m.session] = nil end
  if m.kind == "G" then
    p.heardGuids[m.name] = { guid = m.guid, day = m.day, from = from }
    trim(p.heardGuids, C.MARKS, function(k, v) return v.day .. (k == m.name and "~" or "") end)
    local mine = p.guids[m.name] and p.guids[m.name][m.day]
    extra = mine and (mine == m.guid and "same" or "diff") or "none"
    if mine and m.day == Net.Day() then store(10, Net.JudgeGuid(p.guids[m.name], p.heardGuids[m.name], m.day)) end
  end
  answer(m, from, way, extra)
  changed()
end

---------------------------------------------------------------------------
-- Notices of the channel and later refusals
---------------------------------------------------------------------------
local FINE = { YOU_CHANGED = true, YOU_JOINED = true, YOU_LEFT = true, JOIN = true, LEAVE = true }
local TAKEN = { PLAYER_KICKED = true, PLAYER_BANNED = true, PASSWORD_CHANGED = true, WRONG_PASSWORD = true, BANNED = true }

local function log(kind, typ, who)
  local p = Net.DB()
  if not p then return end
  p.log[#p.log + 1] = { at = now(), kind = kind, type = typ, who = who }
  while #p.log > C.LOG do table.remove(p.log, 1) end
end
local function refusal(typ)
  for _, x in pairs(pending) do
    if not x.done and x.ok and not x.acks[1] then x.refused = x.refused or typ end
  end
  if loadRun then loadRun.bad = loadRun.bad or typ; loadRun.stop = true end
end
local function ours(...)
  local name = joined and joined:lower()
  if not name then return false end
  local any = false
  for i = 1, select("#", ...) do
    local s = Str((select(i, ...)))
    if s then
      any = true
      if s:lower():find(name, 1, true) then return true end
    end
  end
  return not any      -- a notice without any channel name while ours is in use
end

function Net.OnNotice(_, typ, _, _, chan, _, _, _, _, base)
  if not open or not ours(chan, base) then return end
  typ = clean(typ, 40)
  if not typ then return end
  log("notice", typ)
  if TAKEN[typ] then hostile = hostile or typ end
  if typ == "YOU_LEFT" and joined and not joining then
    -- we did not leave (leave() forgets the name first)
    hostile = hostile or typ
    refusal(typ)
  elseif not FINE[typ] then
    refusal(typ)
  end
  changed()
end
function Net.OnNoticeUser(_, typ, who, _, chan, by, _, _, _, base)
  if not open or not ours(chan, base) then return end
  typ = clean(typ, 40)
  if not typ then return end
  who, by = clean(who), clean(by)
  log("user", typ, who)
  if (typ == "CHANNEL_OWNER" or typ == "OWNER_CHANGED") and who then owner = who end
  if TAKEN[typ] then hostile = hostile or typ end
  changed()
end
-- the game's own words about the channel (it names it), or one of its known lines about refused chat
function Net.OnSystem(_, text)
  if not open or not joined then return end
  text = clean(text, 120)
  if not text then return end
  local hit = text:lower():find(joined:lower(), 1, true) ~= nil
  for _, g in ipairs({ "ERR_CHAT_THROTTLED", "ERR_CHAT_RESTRICTED" }) do
    if text == Str(rawget(_G, g)) then hit = true end
  end
  if not hit then return end
  log("system", text)
  refusal(text)
end

---------------------------------------------------------------------------
-- Open, close, events
---------------------------------------------------------------------------
-- The notices and the game's system lines are only listened to while the window is open. A frame of its own: so they can
-- be given back without taking them from the rest of the book.
local EVENTS = { CHAT_MSG_CHANNEL_NOTICE = "OnNotice", CHAT_MSG_CHANNEL_NOTICE_USER = "OnNoticeUser", CHAT_MSG_SYSTEM = "OnSystem" }
local frame
local function listen(on)
  if not frame then
    if not on then return end
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...)
      if not EVENTS[event] then return end
      local ok, err = pcall(Net[EVENTS[event]], event, ...)
      if not ok and ns.ReportError then ns.ReportError(err) end
    end)
  end
  for ev in pairs(EVENTS) do pcall(on and frame.RegisterEvent or frame.UnregisterEvent, frame, ev) end
end
function Net.IsOpen() return open end

-- /dn probe net: opens the window; nothing is joined or sent
function Net.Open()
  if not Net.DB() then return false end
  if not open then
    open = true
    listen(true)
    session = session or ("%d%04d"):format(now() % 1e6, math.random(0, 9999))
    local CI = _G.C_ChatInfo
    keep.prefix = tostring(Util.Safe(Call_(CI and CI.RegisterAddonMessagePrefix, C.PREFIX), "?"))
  end
  if ns.NetProbeUI then ns.NetProbeUI.Show() end
  changed()
  return true
end

-- the window closed: leaves the channel, forgets what was still running
function Net.Close()
  if not open then return end
  leave()
  listen(false)
  open, busy, loadRun, heardAt = false, nil, nil, nil
  hostile, owner, pwTried = nil, nil, false
  pending, loadHeard = {}, {}
  epoch = epoch + 1
  changed()
end

ns:On("READY", function() if ns.Store.DB().probe and ns.Store.DB().probe.net ~= nil then Net.DB() end end)
ns:RegisterEvent("CHAT_MSG_ADDON", Net.OnAddon)
ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", function() zoneAt = GetTime() end)
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, login, reload)
  if True(reload) then reloadAt = GetTime()
  elseif Util.False(login) then zoneAt = GetTime() end
end)
ns:RegisterEvent("PLAYER_LOGOUT", function()
  if keep then Net.DB() end      -- /dn probe may have built the table around it anew
  Net.Close()
end)
