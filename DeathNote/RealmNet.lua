-- DeathNote - RealmNet.lua (Most Wanted, the channel)
-- The one place that sends and listens for the realm part: a chat channel of our own for addon messages. Runs only while
-- Realm.Enabled(); switched off it leaves the channel at once and drops its events. No text, no screen.
--
-- Wire (prefix RevengeBookNet, one message, never split, fields split by tab and escaped as in Sync.lua):
--   <protocol digit><kind><level of the sender><H|A side of the sender>[><recipient>] TAB field TAB field ...
--   1D42H   Grimm Zorn   93-0000BBBB   r   60   Nacht   1700000000   1434   40   Morgen   9   000
-- Another digit or an unknown kind belongs to another version: dropped in silence. The side stands in the head because
-- a statement of the other side names a player of ours; should both sides ever share a channel, such messages are only
-- dropped and counted. The sender is the name the server gives the event, never one from the text. ><recipient> stands
-- only in a personal message that goes over the channel; everybody else drops it.
-- Kinds: D the statement "I was killed by X" (here); B b C Q R N (RealmBounty.lua); A W T (RealmHonor.lua).
--
-- The rule for the names of the channel, the same for every client: each login begins with the first name. A kick, a
-- ban, a password, a silenced channel or a full one: on to the next name, never back in the same round. Whoever did it
-- is muted. Never a password of our own.
--
-- Data (DeathNoteDB.realm.net): name, idx = the channel used last; times = { { t, kind, repeat }, ... } what was sent in
-- the last hour (the receivers go on counting over a /reload); runs = { { at, name, c = counters }, ... } newest first.

local ADDON, ns = ...
local Util = ns.Util
local Realm = ns.Realm
if type(Realm) ~= "table" then return end
local Call, IsSecret, Str, Num = Util.Call, Util.IsSecret, Util.Str, Util.Num

local Net = {}
ns.RealmNet = Net
Net.PREFIX = "RevengeBookNet"

local C = {
  PROTO = "1",
  -- no "-" allowed; none contains a name of the net probe (RevengeBookNet1..3), so test and use never meet
  NAMES = { "RevengeBookWanted1", "RevengeBookWanted2", "RevengeBookWanted3", "RevengeBookWanted4", "RevengeBookWanted5" },
  GENERAL_WAIT = 5, GENERAL_TRIES = 3,   -- the game's own channels are not there yet: wait this long, this often
  JOIN_WAIT = 3, JOIN_TRIES = 3, JOIN_GAP = 10,   -- seconds until the number is looked up; tries per name, their distance
  MOVE_DELAY = { 1, 8 },                 -- on to the next name after a random time
  ROUND_WAIT = 900, ROUNDS = 3,          -- all names failed: once more from the first, this often per session
  MSG_MAX = 255, FIELD_MAX = 200, FIELDS_MAX = 24,
  QUEUE_MAX = 60, QUEUE_TTL = 3600, TRIES = 3,
  SETTLE = 10,                           -- a refusal may come this long after result code 0
  WINDOW_SLACK = 2,                      -- own windows are longer than the receivers' by this (running times differ)
  THROTTLE_WAIT = 20, THROTTLE_MAX = 300,   -- after a throttle code, doubled each time
  HOLD = 60,                             -- lockdown or battleground: look again
  REFUSE_WAIT = 30, REFUSE_MAX = 3, REFUSE_MOVE = 6, BLOCK_WAIT = 900,
  LETTER_DELAY = 60, LETTER = 4,         -- first round of repetitions after the join; statements per round
  LEAVE_WAIT = 75,                       -- so long the last messages may take (a full minute's budget)
  LIVE_FOR = 1200,                       -- "live": somebody was heard in this time (longer than one round)
  BRAKE_FROM = 0.5, BRAKE_MAX = 16,      -- from this share of HEAR_ALL_PER_MIN on everybody sends less often
  MAX_SENDERS = 4000, RUNS = 5, WHISPER_NOTE = 5,
}
Net.C = C

local floor, max, min, random = math.floor, math.max, math.min, math.random
local kinds = {}         -- kind -> spec (stays over a switch off)
local running = false
local net                -- DeathNoteDB.realm.net while running
local epoch = 0          -- goes up at the stop: a timer of before does nothing
local frame
local idx, room, joinJob, tries, round = 1, nil, 0, 0, 1
local gaveUp, wasFull, bareLeft, lettering = nil, false, 0, false
local queue, serial, flights = {}, 0, {}
local lastSend, holdTill, throttleWait, token, armedAt = nil, 0, nil, 0, nil
local refusals, blocked, testedFrom = 0, false, nil
local echoWorks, lastHeard, lastState = false, nil, nil
local hears, nHears, total = {}, 0, nil
local loadMinute, loadNow, loadLast = 0, 0, 0
local strikes, stated = {}, {}
local whispered = {}     -- target -> GetTime of the last whisper
local counters = {}
local pump, tryJoin, shutDown      -- (below)
local leaving            -- the player stopped taking part: the last messages go out, then the channel is left

local function gt() return Num(Call(_G.GetTime)) or 0 end
local now = Realm.Now   -- one clock for the whole realm part
local function api(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end
local function safe(fn, ...)
  local ok, a, b = pcall(fn, ...)
  if not ok then
    if ns.ReportError then ns.ReportError(a) end
    return false
  end
  return true, a, b
end
local function After(sec, fn)
  local A = _G.C_Timer and _G.C_Timer.After
  local e = epoch
  if A then A(max(0, sec), function() if running and e == epoch then safe(fn) end end) end
end
local function count(what, n) counters[what] = (counters[what] or 0) + (n or 1) end
local function between(r) return r[1] + random() * (r[2] - r[1]) end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
function Net.State()
  if not Realm.Available() then return "off" end
  local j = Realm.Joined()
  if j == nil then return "asking" elseif not j or not running then return "off" end
  if gaveUp then return gaveUp end
  if not room then return "waiting" end
  if blocked then return "blocked" end
  if idx > 1 then return "moved" end
  if lastHeard and gt() - lastHeard <= C.LIVE_FOR then return "live" end
  return "alone"
end
local function notify()
  local s = Net.State()
  if s ~= lastState then lastState = s; ns:Fire("REALM_STATE", s) end
end

---------------------------------------------------------------------------
-- Fields and head (pure)
---------------------------------------------------------------------------
-- list of texts and numbers -> body, or nil. What the receiver would not take (control characters, "|", too long) is
-- refused here, else he would count it against an honest sender
local function pack(fields)
  if IsSecret(fields) or type(fields) ~= "table" or #fields > C.FIELDS_MAX then return nil end
  local out = {}
  for i = 1, #fields do
    local v = fields[i]
    if IsSecret(v) or (type(v) ~= "string" and type(v) ~= "number") then return nil end
    v = tostring(v)
    if #v > C.FIELD_MAX or v:find("[%c|]") then return nil end
    out[i] = ns.Guild.Proto.Escape(v)
  end
  return table.concat(out, "\t")
end
local function hexByte(h) return string.char(tonumber(h, 16)) end
-- as Sync.lua's Unescape, but longer fields: a guild name in Chinese has up to 72 bytes
local function unescape(s)
  if s:find("%", 1, true) then
    if s:gsub("%%%x%x", ""):find("%", 1, true) then return nil end
    s = s:gsub("%%(%x%x)", hexByte)
  end
  if #s > C.FIELD_MAX or s:find("[%c|]") then return nil end
  return s
end
local function unpackBody(body)
  local f = {}
  if body == "" then return f end
  for x in (body .. "\t"):gmatch("([^\t]*)\t") do
    x = unescape(x)
    if not x or #f >= C.FIELDS_MAX then return nil end
    f[#f + 1] = x
  end
  return f
end

local function headOf(kind, level, side, to)
  return C.PROTO .. kind .. ("%d"):format(level) .. side .. (to and (">" .. ns.Guild.Proto.Escape(to)) or "")
end

-- text -> { kind, level, side, to, body }, or nil and the reason: proto, kind (another version), broken
function Net.Parse(text)
  if IsSecret(text) or type(text) ~= "string" then return nil, "secret" end
  if text:sub(1, 1) ~= C.PROTO then return nil, "proto" end
  if not kinds[text:sub(2, 2)] then return nil, "kind" end
  if #text > C.MSG_MAX then return nil, "broken" end
  local head, body = text:match("^([^\t]*)\t(.*)$")
  local kind, level, side, to = (head or text):match("^%d(%a)(%d%d?%d?)([HA])(.*)$")
  level = tonumber(level)
  if not kind or level < 1 or level > Realm.C.LEVEL_MAX then return nil, "broken" end
  if to ~= "" then
    to = to:sub(1, 1) == ">" and unescape(to:sub(2)) or nil
    if not to or not Realm.SenderKey(to) then return nil, "broken" end
  else to = nil end
  return { kind = kind, level = level, side = side, to = to, body = body or "" }
end

local function mySide()
  local f = Str(Call(_G.UnitFactionGroup, "player"))
  return f == "Horde" and "H" or f == "Alliance" and "A" or nil
end
local function myLevel()
  local l = Num(Call(_G.UnitLevel, "player"))
  return l and l >= 1 and l <= Realm.C.LEVEL_MAX and floor(l) or nil
end
local function myKey() return (Realm.SenderKey(Util.PlayerFullName())) end

---------------------------------------------------------------------------
-- Kinds
---------------------------------------------------------------------------
-- spec = { decode(fields) -> tbl | nil, encode(tbl) -> fields | nil, handle(sender, tbl, meta), perMinute, perHour (per
-- sender; the own sending keeps to it too), whisper = may be personal }
-- meta = { level, side, whisper = it was for me alone, way = "CHANNEL" | "WHISPER" }
function Net.Register(kind, spec)
  if type(kind) ~= "string" or not kind:match("^%a$") or type(spec) ~= "table" then return false, "spec" end
  for _, f in ipairs({ "decode", "encode", "handle" }) do if type(spec[f]) ~= "function" then return false, "spec" end end
  if kinds[kind] then return false, "taken" end
  kinds[kind] = spec
  return true
end

---------------------------------------------------------------------------
-- The channel
---------------------------------------------------------------------------
local function channelId(name)
  local id = Num(Call(api("GetChannelName"), name))
  return id and id > 0 and id or nil
end
local function generalThere()
  local _, name = Call(api("GetChannelName"), 1)
  return Str(name) ~= nil
end
local function isOurs(s)
  s = Str(s)
  if not s then return nil end
  s = s:lower()
  for i = 1, #C.NAMES do if s:find(C.NAMES[i]:lower(), 1, true) then return i end end
end

-- is the channel listed in a chat window? true, false, nil (the client cannot say); hide = take it out
local function inWindows(name, hide)
  local list = api("GetChatWindowChannels")
  if not list then return nil end
  local remove = api("ChatFrame_RemoveChannel")
  local shown = false
  for w = 1, min(20, Num(rawget(_G, "NUM_CHAT_WINDOWS")) or 10) do
    local l = { pcall(list, w) }
    if not l[1] then return nil end
    for i = 2, table.maxn(l) do
      local s = Str(l[i])
      if s and s:lower() == name:lower() then
        shown = true
        local f = rawget(_G, "ChatFrame" .. w)
        if hide and remove and f then pcall(remove, f, name) end
      end
    end
  end
  return shown
end

-- The lines the game prints about our channel (joined, left, changed, kicked) and what somebody types into it stay out of
-- the chat; so does "no player named ..." about our own whisper. Everything else passes untouched.
function Net.Filter(_, event, a1, _, _, chan, _, _, _, _, base)
  if IsSecret(event) then return false end
  if event == "CHAT_MSG_SYSTEM" then
    local text = Str(a1)
    local fmt = text and Str(rawget(_G, "ERR_CHAT_PLAYER_NOT_FOUND_S"))
    if not fmt then return false end
    for to, at in pairs(whispered) do
      if gt() - at <= C.WHISPER_NOTE then
        local ok, line = pcall(string.format, fmt, to)
        if ok and line == text then return true end
      end
    end
    return false
  end
  return (isOurs(chan) or isOurs(base)) ~= nil
end
local hooked = false
local function hookChat()
  if hooked then return end
  hooked = true
  local util = rawget(_G, "ChatFrameUtil")
  local add = (type(util) == "table" and util.AddMessageEventFilter) or rawget(_G, "ChatFrame_AddMessageEventFilter")
  if type(add) ~= "function" then return end
  for _, ev in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN",
    "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL", "CHAT_MSG_SYSTEM" }) do pcall(add, ev, Net.Filter) end
end

-- what was on its way in the channel left behind waits again
local function takeBack(why)
  for i = #flights, 1, -1 do
    local e = flights[i].e
    if flights[i].way == "CHANNEL" then
      table.remove(flights, i)
      e.tries = e.tries + 1
      if e.tries >= C.TRIES then
        count("sendFailed")
        if e.done then safe(e.done, false, why) end
      else queue[#queue + 1] = e end
    end
  end
end

local function leaveRoom()
  local name = C.NAMES[idx]
  room = nil               -- first: the notice "you left" is not somebody else's doing
  joinJob = joinJob + 1    -- and a join on its way ends here
  Call(api("LeaveChannelByName"), name)
end

local function goTo(i, delay)
  idx, tries, bareLeft = i, 0, 0
  joinJob = joinJob + 1
  local job = joinJob
  After(delay, function() if job == joinJob then tryJoin() end end)
end

-- on to the next name; after the last one a pause, then once more from the first
local function advance(why)
  if leaving then return shutDown() end
  leaveRoom()
  takeBack(why)
  count("move." .. why)
  if why == "full" then wasFull = true end
  if idx < #C.NAMES then
    count("moves")
    goTo(idx + 1, between(C.MOVE_DELAY))
  else
    gaveUp = wasFull and "full" or "blocked"
    if round < C.ROUNDS then
      round = round + 1
      local job = joinJob
      After(C.ROUND_WAIT, function()
        if job == joinJob then gaveUp, wasFull = nil, false; goTo(1, between(C.MOVE_DELAY)); notify() end
      end)
    end
  end
  notify()
end

local letter   -- (below)
local function entered()
  local name = C.NAMES[idx]
  room, tries = name, 0
  net.name, net.idx = name, idx
  net.runs[1].name = name
  local shown = inWindows(name, true)
  if shown then shown = inWindows(name) end
  net.runs[1].shown = shown
  count("joins")
  if not lettering then lettering = true; After(C.LETTER_DELAY, letter) end
  notify()
  pump()
end

function tryJoin()
  if room then return end
  local name = C.NAMES[idx]
  if channelId(name) then return entered() end
  local fn = api("JoinTemporaryChannel") or api("JoinChannelByName")
  if not fn or not api("GetChannelName") then gaveUp = "blocked"; count("noapi"); return notify() end
  tries = tries + 1
  Call(fn, name)
  local job = joinJob
  After(C.JOIN_WAIT, function()
    if job ~= joinJob or room then return end
    if channelId(name) then return entered() end
    -- no word why: try again before going on, a slow server must not part us from the others
    if tries >= C.JOIN_TRIES then return advance("silent") end
    After(C.JOIN_GAP * tries, function() if job == joinJob then tryJoin() end end)
  end)
end

-- out without a kick (left by hand, a lost connection): once back to the same name, the second time on to the next.
-- gone = only the number is missing, no word from the game (a loading screen): back to the same name, however often
local function dropped(gone)
  if not room then return end
  if leaving then return shutDown() end
  room = nil
  count("left")
  takeBack("left")
  if not gone and bareLeft >= 1 then return advance("left") end
  local n = bareLeft + (gone and 0 or 1)
  goTo(idx, Realm.C.JOIN_DELAY)
  bareLeft = n
  notify()
end

---------------------------------------------------------------------------
-- Budget
---------------------------------------------------------------------------
-- everybody hears everybody: the fuller the channel, the less each one sends (square, so that the crowd settles)
local function tickLoad(add)
  local m = floor(gt() / 60)
  if m ~= loadMinute then
    loadLast = m == loadMinute + 1 and loadNow or 0
    loadMinute, loadNow = m, 0
  end
  loadNow = loadNow + (add or 0)
  return max(loadNow, loadLast)
end
function Net.Brake()
  local f = tickLoad() / (Realm.C.HEAR_ALL_PER_MIN * C.BRAKE_FROM)
  return f <= 1 and 1 or min(C.BRAKE_MAX, f * f)
end

-- seconds until one more message of this sort fits into the last `span` seconds
local function windowWait(at, span, limit, fits)
  local times, n = net.times, 0
  span = span + C.WINDOW_SLACK
  for i = #times, 1, -1 do
    local x = times[i]
    if x[1] > at - span and x[1] <= at + 5 and fits(x) then   -- (a clock set back must not lock us out)
      n = n + 1
      if n >= limit then return x[1] + span - at end
    end
  end
  return 0
end
local function all() return true end
local function isRepeat(x) return x[3] == true end
local function budgetWait(e)
  local at, R = now(), Realm.C
  local w = max(windowWait(at, 60, R.SEND_PER_MIN, all), windowWait(at, 3600, R.SEND_PER_HOUR, all))
  if e.rep then
    w = max(w, windowWait(at, 60, max(1, floor(R.SEND_PER_MIN / 2)), isRepeat),
      windowWait(at, 3600, max(1, floor(R.SEND_PER_HOUR / 2)), isRepeat))
  end
  local spec = kinds[e.kind]
  if spec.perMinute or spec.perHour then
    local function same(x) return x[2] == e.kind end
    if spec.perMinute then w = max(w, windowWait(at, 60, spec.perMinute, same)) end
    if spec.perHour then w = max(w, windowWait(at, 3600, spec.perHour, same)) end
  end
  return w
end
local function book(e)
  local times, at = net.times, now()
  while times[1] and (times[1][1] <= at - 3600 - C.WINDOW_SLACK or times[1][1] > at) do table.remove(times, 1) end
  times[#times + 1] = { at, e.kind, e.rep or nil }
end

---------------------------------------------------------------------------
-- Sending: one queue, one message at a time, one timer
---------------------------------------------------------------------------
local function leaveWhenDone()
  if leaving then After(0, function() if leaving and #queue == 0 and #flights == 0 then shutDown() end end) end
end
local function finish(e, ok, why)
  if not ok then count("sendFailed") end
  if e.done then safe(e.done, ok, why) end
  leaveWhenDone()
end
local function unqueue(e)
  for i = 1, #queue do if queue[i] == e then table.remove(queue, i); return end end
end

local function arm(sec)
  local at = gt() + max(0.1, sec)
  if armedAt and armedAt <= at then return end
  armedAt, token = at, token + 1
  local mine = token
  After(at - gt(), function() if mine == token then armedAt = nil; pump() end end)
end

local function arrived(fl)
  throttleWait = nil
  if fl.way == "CHANNEL" then
    refusals = 0
    if blocked then blocked = false; notify() end
  end
  finish(fl.e, true, fl.way)
end

-- The server does not let us send: first stay and listen (blocked), one message every C.BLOCK_WAIT finds out when it is
-- over. Only when that goes on (C.REFUSE_MOVE) it may be the channel itself: another name, once a session; refused there
-- too, it is us: back to the first one. A short trouble so never parts us from the others.
local function refused()
  count("refused")
  refusals = refusals + 1
  if refusals < C.REFUSE_MAX then holdTill = gt() + C.REFUSE_WAIT; return end
  if not testedFrom and refusals >= C.REFUSE_MOVE and idx < #C.NAMES then
    testedFrom, refusals, blocked = idx, 0, false
    holdTill = gt() + C.REFUSE_WAIT
    return advance("refused")
  end
  if leaving then return shutDown() end
  holdTill = gt() + C.BLOCK_WAIT
  local first = not blocked
  blocked = true
  if first and testedFrom and testedFrom < idx then
    leaveRoom()
    takeBack("refused")
    count("moves")
    local back = testedFrom
    testedFrom = #C.NAMES + 1   -- (tested: never again)
    goTo(back, between(C.MOVE_DELAY))
  end
  notify()
end
local function throttled()
  count("throttled")
  throttleWait = min(C.THROTTLE_MAX, throttleWait and throttleWait * 2 or C.THROTTLE_WAIT)
  holdTill = max(holdTill, gt() + throttleWait)
end

local function codeOf(name, fallback)
  local E = _G.Enum and _G.Enum.SendAddonMessageResult
  local v = E and E[name]
  return type(v) == "number" and v or fallback
end

local function transmit(e, id)
  local level, side = myLevel(), mySide()
  if not level or not side then holdTill = gt() + C.REFUSE_WAIT; return end
  local whisper = e.to and not e.byChannel
  local text = headOf(e.kind, level, side, e.to and not whisper and e.to or nil) .. (e.body ~= "" and "\t" .. e.body or "")
  lastSend = gt()
  if whisper then
    for to, at in pairs(whispered) do if lastSend - at > C.WHISPER_NOTE then whispered[to] = nil end end
    whispered[e.to] = lastSend
  end
  local ok, code = ns.Call.SendOne(Net.PREFIX, text, whisper and "WHISPER" or "CHANNEL", whisper and e.to or tostring(id))
  if not ok then
    if code == codeOf("AddonMessageThrottle", 3) or code == codeOf("ChannelThrottle", 8) then return throttled() end
    if code == codeOf("AddOnMessageLockdown", 11) then count("lockdown"); holdTill = gt() + C.HOLD; return end
    if code == codeOf("InvalidMessage", 2) then unqueue(e); return finish(e, false, "invalid") end
    if whisper then count("whisperRefused"); e.byChannel = true; return end
    e.tries = e.tries + 1
    if e.tries >= C.TRIES then unqueue(e); finish(e, false, "refused") end
    return refused()
  end
  unqueue(e)
  book(e)
  count(e.rep and "sentRepeat" or "sentNew")
  count("sent." .. e.kind)
  local fl = { e = e, text = text, way = whisper and "WHISPER" or "CHANNEL" }
  flights[#flights + 1] = fl
  After(C.SETTLE, function()
    for i = 1, #flights do
      if flights[i] == fl then
        table.remove(flights, i)
        -- the own echo came before and is missing now: not marked as sent, so the next round says it again
        if fl.way == "CHANNEL" and echoWorks then count("lost"); return finish(e, false, "lost") end
        return arrived(fl)
      end
    end
  end)
end

local function hold()
  local G = ns.Guild
  return G and G.HoldReason and G.HoldReason(false) or nil
end

function pump()
  if not running or #queue == 0 then return end
  local t = gt()
  for i = #queue, 1, -1 do
    if t - queue[i].at > C.QUEUE_TTL then finish(table.remove(queue, i), false, "stale") end
  end
  local why = hold()
  if why == "combat" then return end            -- PLAYER_REGEN_ENABLED goes on
  if why then return arm(C.HOLD) end
  local wait = max(holdTill - t, lastSend and lastSend + Realm.C.SEND_GAP * Net.Brake() - t or 0)
  if wait > 0 then return arm(wait) end
  local id = room and channelId(room)
  if room and not id then dropped(true) end
  local best, soon
  for i = 1, #queue do
    local e = queue[i]
    if id or (e.to and not e.byChannel) then
      local w = max(e.at - t, budgetWait(e))
      if w > 0 then soon = soon and min(soon, w) or w
      elseif not best or (not e.rep and best.rep) or ((e.rep == best.rep) and (e.at < best.at or (e.at == best.at and e.n < best.n))) then
        best = e
      end
    end
  end
  if best then
    transmit(best, id)
    if #queue > 0 then arm(max(Realm.C.SEND_GAP, holdTill - gt())) end
  elseif soon then arm(soon) end
end

-- opt = { prio = "new" | "repeat", to = full name (a whisper; over the channel when the client refuses it), delay =
-- seconds, done = function(ok, why) once it is known whether it went out (ok: why = "CHANNEL" | "WHISPER"), last = true: it
-- still goes out when the player stops taking part, present = true: when the game says that he is not there it ends as
-- done(false, "offline") instead of going over the channel }. True: it waits in the queue. False and the
-- reason: off, kind, way (this kind is never personal), to, encode, long, blocked or full (no channel), queue.
function Net.Send(kind, tbl, opt)
  if not running or not Realm.Enabled() then return false, "off" end
  local spec = type(kind) == "string" and kinds[kind]
  if not spec then return false, "kind" end
  opt = type(opt) == "table" and opt or {}
  local to
  if opt.to ~= nil then
    if not spec.whisper then return false, "way" end
    local key, full = Realm.SenderKey(opt.to)
    if not key or key == myKey() then return false, "to" end
    to = full
  end
  local ok, fields = safe(spec.encode, tbl)
  local body = ok and fields ~= nil and pack(fields) or nil
  if not body then return false, "encode" end
  if #headOf(kind, 100, "H", to) + 1 + #body > C.MSG_MAX then return false, "long" end
  if gaveUp and not to then return false, gaveUp end
  local rep = opt.prio == "repeat"
  if #queue >= C.QUEUE_MAX then
    -- a new message takes the place of the oldest repetition
    local old
    if not rep then for i = 1, #queue do if queue[i].rep then old = i; break end end end
    if not old then count("queueFull"); return false, "queue" end
    finish(table.remove(queue, old), false, "queue")
  end
  serial = serial + 1
  queue[#queue + 1] = { kind = kind, body = body, to = to, rep = rep, at = gt() + max(0, min(C.QUEUE_TTL, Num(opt.delay) or 0)),
    n = serial, tries = 0, last = opt.last == true or nil, present = opt.present == true or nil, done = type(opt.done) == "function" and opt.done or nil }
  arm(0)   -- never within the caller's own work
  return true
end

---------------------------------------------------------------------------
-- Hearing
---------------------------------------------------------------------------
-- was this player heard within the last `sec` seconds (this session)?
function Net.Heard(name, sec)
  local h = hears[Realm.SenderKey(name) or ""]
  return h ~= nil and h.at ~= nil and gt() - h.at <= sec
end
function Net.Mute(sender, why)
  local key = Realm.SenderKey(sender)
  if not key or key == myKey() or Realm.Muted(sender) then return false end
  Realm.Mute(sender, why)
  count("mutes")
  return true
end
local function strike(key, sender)
  strikes[key] = (strikes[key] or 0) + 1
  if strikes[key] >= Realm.C.STRIKES then strikes[key] = nil; Net.Mute(sender, "broken") end
end

-- counts one message in a minute and an hour that begin with the first one; false: over the limit
local function within(w, t, perMin, perHour)
  if t - w[1] >= 60 then w[1], w[2] = t, 0 end
  if t - w[3] >= 3600 then w[3], w[4] = t, 0 end
  w[2], w[4] = w[2] + 1, w[4] + 1
  return w[2] <= (perMin or w[2]) and w[4] <= (perHour or w[4])
end
local function windowsOf(key, t)
  local h = hears[key]
  if h then return h end
  if nHears >= C.MAX_SENDERS then
    for pass = 1, 2 do   -- whose hour is over goes first, then all (limits begin anew, muted ones stay muted)
      if nHears >= C.MAX_SENDERS then
        for k, x in pairs(hears) do if pass == 2 or t - x[3] >= 3600 then hears[k] = nil; nHears = nHears - 1 end end
      end
    end
  end
  h = { t, 0, t, 0 }
  hears[key] = h
  nHears = nHears + 1
  return h
end

-- returns nil when it was handed on, else the reason it was dropped for
local function hear(text, way, sender, chan)
  if way == "CHANNEL" then
    if not room then return "room" end
    local name = Str(chan)
    if name and not name:lower():find(room:lower(), 1, true) then return "room" end
    if not Realm.Muted(sender) then tickLoad(1) end   -- (who is muted brakes nobody)
  end
  if IsSecret(sender) or IsSecret(text) then return "secret" end
  local key = Realm.SenderKey(sender)
  if not key then return "sender" end
  if key == myKey() then
    if way == "CHANNEL" then
      echoWorks = true
      for i = 1, #flights do
        if flights[i].text == text and flights[i].way == way then arrived(table.remove(flights, i)); break end
      end
    end
    return "echo"
  end
  if leaving then return "leaving" end
  if Realm.Muted(sender) then return "muted" end
  local t = gt()
  local h = windowsOf(key, t)
  if not within(h, t, Realm.C.HEAR_PER_MIN, Realm.C.HEAR_PER_HOUR) then Net.Mute(sender, "flood"); return "flood" end
  local m, why = Net.Parse(text)
  if not m then
    if why == "broken" then strike(key, sender) end
    return why
  end
  if m.side ~= mySide() then return "side" end
  local spec = kinds[m.kind]
  if (way == "WHISPER" or m.to) and not spec.whisper then return "way" end
  if m.to and Realm.SenderKey(m.to) ~= myKey() then return "other" end
  if way == "CHANNEL" then
    -- too much from all together: nobody's fault, so nobody is muted; the next round says it again
    total = total or { t, 0, t, 0 }
    if not within(total, t, Realm.C.HEAR_ALL_PER_MIN) then return "all" end
  end
  if spec.perMinute or spec.perHour then
    h.k = h.k or {}
    local k = h.k[m.kind] or { t, 0, t, 0 }
    h.k[m.kind] = k
    if not within(k, t, spec.perMinute, spec.perHour) then return "cap" end
  end
  local fields = unpackBody(m.body)
  local ok, tbl
  if fields then ok, tbl = pcall(spec.decode, fields) end
  if not ok or type(tbl) ~= "table" then strike(key, sender); return "broken" end
  if way == "CHANNEL" then lastHeard = t; Realm.NoteHeard() end
  h.at = t
  count("heard." .. m.kind)
  local H = ns.RealmHonor
  if H and H.Seen then safe(H.Seen, key) end   -- (a thank you may wait for him)
  safe(spec.handle, sender, tbl, { level = m.level, side = m.side, whisper = way == "WHISPER" or m.to ~= nil, way = way })
  notify()
end

local function onAddon(prefix, text, way, sender, _, _, _, chan)
  if IsSecret(prefix) or prefix ~= Net.PREFIX then return end
  way = Str(way)
  if way ~= "CHANNEL" and way ~= "WHISPER" then return end
  local why = hear(text, way, sender, chan)
  if why then count("drop." .. why) end
end

---------------------------------------------------------------------------
-- Notices of the channel, late refusals
---------------------------------------------------------------------------
-- the names of the notices are the game's (NetProbe.lua logs them); "full" was never seen, so anything with FULL counts
local FINE = { YOU_CHANGED = true, YOU_JOINED = true, JOIN = true, LEAVE = true, PLAYER_ALREADY_MEMBER = true }
local TAKEN = { PLAYER_KICKED = true, PLAYER_BANNED = true, PASSWORD_CHANGED = true, WRONG_PASSWORD = true, BANNED = true,
  MODERATION_ON = true, MUTED = true }

local function onWay()
  for i = 1, #flights do if flights[i].way == "CHANNEL" then return true end end
  return false
end
local function lateRefusal(slow)
  if not onWay() then return end
  count("late")
  takeBack("refused")
  if slow then throttled() else refused() end
  arm(max(0, holdTill - gt()))
end

local function onNotice(user, typ, who, _, chan, by, _, _, _, base)
  if gaveUp then return end
  typ = Str(typ)
  if not typ or FINE[typ] then return end
  local a, b = Str(chan), Str(base)
  if a or b then
    local name = C.NAMES[idx]:lower()
    if not ((a and a:lower():find(name, 1, true)) or (b and b:lower():find(name, 1, true))) then return end
  elseif user or typ == "YOU_LEFT" or TAKEN[typ] then return end   -- names no channel: only good as an answer to a send
  if TAKEN[typ] then
    -- a join of ours that was refused names nobody
    local actor = user and (Str(by) or (typ ~= "PLAYER_KICKED" and typ ~= "PLAYER_BANNED" and Str(who))) or nil
    if actor then Net.Mute(actor, "channel") end
    return advance("taken")
  end
  if user then return end                       -- owner, moderator ...: no harm
  if typ == "YOU_LEFT" then return dropped() end
  if typ:find("FULL", 1, true) then if not room then advance("full") end return end
  lateRefusal(typ:find("THROTTLE", 1, true) ~= nil)
end

local function onSystem(text)
  text = Str(text)
  if not text or #flights == 0 then return end
  if text == Str(rawget(_G, "ERR_CHAT_THROTTLED")) then return lateRefusal(true) end
  if text == Str(rawget(_G, "ERR_CHAT_RESTRICTED")) or (room and text:lower():find(room:lower(), 1, true)) then
    return lateRefusal(false)
  end
  local fmt = Str(rawget(_G, "ERR_CHAT_PLAYER_NOT_FOUND_S"))
  if not fmt then return end
  for i = #flights, 1, -1 do   -- the newest one to this name
    local e = flights[i].e
    if flights[i].way == "WHISPER" then
      local ok, line = pcall(string.format, fmt, e.to)
      if ok and line == text then
        table.remove(flights, i)
        count("whisperRefused")
        if e.present then return finish(e, false, "offline") end
        e.byChannel = true
        queue[#queue + 1] = e
        return arm(0)
      end
    end
  end
end

---------------------------------------------------------------------------
-- D: "I was killed by X"
---------------------------------------------------------------------------
local CLASS = { WARRIOR = "w", PALADIN = "p", HUNTER = "h", ROGUE = "r", PRIEST = "i", SHAMAN = "s", MAGE = "m", WARLOCK = "k",
  DRUID = "d", DEATHKNIGHT = "t", MONK = "o", DEMONHUNTER = "n", EVOKER = "e" }
local CLASS_OF = {}
for token_, c in pairs(CLASS) do CLASS_OF[c] = token_ end

local function int(v) return type(v) == "number" and not IsSecret(v) and v >= 0 and v < 2 ^ 40 and v == floor(v) and ("%d"):format(v) or nil end
function Net.EncodeDeed(d)
  if IsSecret(d) or type(d) ~= "table" then return nil end
  local name, t = Str(d.name), int(d.t)
  local level, map, vl, vk = int(d.level), int(d.map), int(d.vl), int(d.vk)
  local fe, cr, rp = int(d.fe), int(d.cr), int(d.rp or 0)
  if not (name and t and level and map and vl and vk and fe and cr and rp) or #fe + #cr + #rp ~= 3 then return nil end
  local guid = Str(d.guid)
  local f = { name, guid and guid:match("^Player%-(.+)$") or "", CLASS[Str(d.class) or ""] or "", level, Str(d.guild) or "", t, map,
    vl, Str(d.vg) or "", vk, fe .. cr .. rp }
  -- the longest names of all: the GUID is an extra
  if #f[1] + #f[2] + #f[5] + #f[9] > 210 then f[2] = "" end
  return f
end
local function digits(s, n) return s:match("^%d+$") and #s <= n and tonumber(s) or nil end
-- further fields at the end (a later version) are left alone; Realm.Hear checks the values
function Net.DecodeDeed(f)
  if #f < 11 then return nil end
  local fe, cr, rp = f[11]:match("^(%d)(%d)(%d)$")
  local d = { key = Realm.SenderKey(f[1]), name = f[1], guid = f[2] ~= "" and ("Player-" .. f[2]) or nil, level = digits(f[4], 3), guild = f[5],
    t = digits(f[6], 12), map = digits(f[7], 6), vl = digits(f[8], 3), vg = f[9], vk = digits(f[10], 2), fe = tonumber(fe),
    cr = tonumber(cr), rp = tonumber(rp) }
  if f[3] ~= "" then d.class = CLASS_OF[f[3]] end   -- (an unknown letter: a class of a later version)
  if not (d.level and d.t and d.map and d.vl and d.vk and d.fe) then return nil end
  return d
end
Net.Register("D", {
  encode = Net.EncodeDeed, decode = Net.DecodeDeed,
  handle = function(sender, d, meta)
    local ok, why = Realm.Hear(sender, d, { level = meta.level, live = d.rp == 0 })
    count(ok and "deed.ok" or "deed." .. tostring(why))
  end,
})

local function sayDeed(d, opt)
  local id = d.key .. "\t" .. d.t
  if stated[id] then return false end
  opt.done = function(ok)
    stated[id] = nil
    if ok then Realm.MarkSent(d.key, d.t) end
  end
  if not Net.Send("D", d, opt) then return false end
  stated[id] = true
  return true
end

-- a round of repetitions: the own statements of the last 14 days, those not said for the longest time first. No
-- questions, no answers; the crowd stretches the rounds (Net.Brake).
function letter()
  local f, R = Net.Brake(), Realm.C
  if room then
    Realm.Listening()
    local list, at, n = Realm.OwnDeeds(), now(), 0
    table.sort(list, function(a, b)
      local x, y = a.sent or 0, b.sent or 0
      if x ~= y then return x < y end
      if a.t ~= b.t then return a.t > b.t end
      return a.key < b.key
    end)
    for i = 1, #list do
      if n >= max(1, floor(C.LETTER / f)) then break end
      local sent = list[i].sent
      if not (sent and sent <= at and at - sent < R.REPEAT_EVERY / 2) and sayDeed(list[i], { prio = "repeat" }) then n = n + 1 end
    end
    count("letters")
  end
  notify()
  After((R.REPEAT_EVERY + (random() * 2 - 1) * R.REPEAT_JITTER) * f, letter)
end

local function onOwnDeed(d)
  if not running or IsSecret(d) or type(d) ~= "table" then return end
  sayDeed(d, { prio = "new", delay = between(Realm.C.FRESH_DELAY) })
end

---------------------------------------------------------------------------
-- Counters and repair
---------------------------------------------------------------------------
-- flat, numbers and texts: joins, moves, move.<why>, left (out without a kick), sentNew, sentRepeat, sent.<kind>, sendFailed, refused, late,
-- throttled, lost, lockdown, whisperRefused, queueFull, heard.<kind>, deed.<ok or reason of Realm.Hear>, drop.<why>,
-- mutes, letters; and now: queue, load (heard per minute), brake, name, idx, state
function Net.Counters()
  local out = {}
  for k, n in pairs(counters) do out[k] = n end
  out.queue, out.load, out.brake, out.state = #queue, tickLoad(), Net.Brake(), Net.State()
  out.name, out.idx = room, idx
  return out
end

function Net.Sanitize(n, at)
  if type(n) ~= "table" then n = {} end
  if type(n.name) ~= "string" then n.name = nil end
  if type(n.idx) ~= "number" or not C.NAMES[n.idx] then n.idx = nil end
  local times, runs = {}, {}
  for _, x in ipairs(type(n.times) == "table" and n.times or {}) do
    if type(x) == "table" and type(x[1]) == "number" and x[1] <= at and x[1] > at - 3600 - C.WINDOW_SLACK and type(x[2]) == "string"
      and #times < Realm.C.SEND_PER_HOUR then times[#times + 1] = { x[1], x[2], x[3] == true or nil } end
  end
  table.sort(times, function(a, b) return a[1] < b[1] end)
  for _, r in ipairs(type(n.runs) == "table" and n.runs or {}) do
    if type(r) == "table" and type(r.at) == "number" and type(r.c) == "table" and #runs < C.RUNS then
      local c = {}
      for k, v in pairs(r.c) do if type(k) == "string" and type(v) == "number" then c[k] = v end end
      runs[#runs + 1] = { at = r.at, name = type(r.name) == "string" and r.name or nil, shown = r.shown == true or nil, c = c }
    end
  end
  n.times, n.runs = times, runs
  return n
end

---------------------------------------------------------------------------
-- Start and stop
---------------------------------------------------------------------------
local EVENTS = {
  CHAT_MSG_ADDON = onAddon,
  CHAT_MSG_CHANNEL_NOTICE = function(...) onNotice(false, ...) end,
  CHAT_MSG_CHANNEL_NOTICE_USER = function(...) onNotice(true, ...) end,
  CHAT_MSG_SYSTEM = onSystem,
  PLAYER_REGEN_ENABLED = function() pump() end,
  PLAYER_ENTERING_WORLD = function() pump() end,
}

local function startUp(r)
  running, leaving = true, nil
  epoch = epoch + 1
  net = Net.Sanitize(r.net, now())
  r.net = net
  idx, room, tries, round, gaveUp, wasFull, bareLeft, lettering = 1, nil, 0, 1, nil, false, 0, false
  queue, flights, lastSend, holdTill, throttleWait, armedAt = {}, {}, nil, 0, nil, nil
  refusals, blocked, testedFrom, echoWorks, lastHeard = 0, false, nil, false, nil
  hears, nHears, total, strikes, stated, counters, whispered = {}, 0, nil, {}, {}, {}, {}
  lastState = "waiting"
  table.insert(net.runs, 1, { at = now(), c = counters })
  while #net.runs > C.RUNS do table.remove(net.runs) end
  -- an own frame: only so can the events be given back without taking them from the rest of the book
  if not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...) if running and EVENTS[event] then safe(EVENTS[event], ...) end end)
  end
  for ev in pairs(EVENTS) do pcall(frame.RegisterEvent, frame, ev) end
  local CI = _G.C_ChatInfo
  Call(CI and CI.RegisterAddonMessagePrefix, Net.PREFIX)
  hookChat()
  -- after a /reload the client still stands in the channel: stay there
  for i = 1, #C.NAMES do if channelId(C.NAMES[i]) then idx = i; break end end
  joinJob = joinJob + 1
  local job, waits = joinJob, 0
  local function begin()
    if job ~= joinJob then return end
    -- General and Trade first, so that they keep their numbers
    if not generalThere() and waits < C.GENERAL_TRIES then waits = waits + 1; return After(C.GENERAL_WAIT, begin) end
    -- still in the channel: this was a /reload, who was heard before it still counts (a new login begins with nobody)
    local at = not lastHeard and channelId(C.NAMES[idx]) and Realm.LastHeard()
    if at then lastHeard = gt() - max(0, now() - at) end
    tryJoin()
  end
  After(Realm.C.JOIN_DELAY, begin)
end

local function giveUp(list) for i = 1, #list do if list[i].done then safe(list[i].done, false, "off") end end end

function shutDown()
  leaving = nil
  local left = queue
  for i = 1, #flights do left[#left + 1] = flights[i].e end
  leaveRoom()
  for i = 1, #C.NAMES do if channelId(C.NAMES[i]) then Call(api("LeaveChannelByName"), C.NAMES[i]) end end
  running = false
  epoch = epoch + 1
  for ev in pairs(EVENTS) do pcall(frame.UnregisterEvent, frame, ev) end
  queue, flights, stated, gaveUp, net, armedAt = {}, {}, {}, nil, nil, nil
  giveUp(left)
end

-- The player stopped taking part. What must still be said (opt.last: his bounties are taken back) goes out first, within
-- the budget; nothing is heard any more, everything else is dropped. Without such a message, or without a way to send
-- it, the channel is left at once.
local function depart()
  local keep, drop = {}, {}
  for i = 1, #queue do local l = queue[i].last and keep or drop; l[#l + 1] = queue[i] end
  if #keep == 0 or not room or blocked then return shutDown() end
  queue = keep
  local mine = {}
  leaving = mine
  giveUp(drop)
  After(C.LEAVE_WAIT, function() if leaving == mine then shutDown() end end)
end

local function sync()
  local db = ns.Store and ns.Store.DB and ns.Store.DB()
  local r = type(db) == "table" and db.realm
  local want = type(r) == "table" and Realm.Enabled()
  if want then
    leaving = nil   -- (back before the last message went out: he never left)
    if not running then startUp(r) end
  elseif running and not leaving then depart() end
end
ns:On("READY", sync)
ns:On("REALM_STATE", sync)
ns:On("REALM_OWN_DEED", onOwnDeed)
