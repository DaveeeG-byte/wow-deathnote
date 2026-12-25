-- DeathNote - API.lua (1.11.0 api)
-- The interface for other addons: the global table RevengeBookAPI (API.md in the repository describes it for them).
-- Read and listen only: nothing here changes the book, sends a message or shows anything.
--
-- Events (func(event, info), info = a fresh table per call):
--   AVENGED        a guildmate or friend took down somebody who killed one of the own chars (V, Bounty.lua). Hangs on
--                  AVENGED_HEARD, not on AVENGED: that one is the notice (switch announceHunt, a delay, silent when
--                  the hit list's notice says it already), the fact does not depend on it.
--   REVENGE_TAKEN  the player's own revenge (REVENGE, Store.lua), recognised or noted by hand
--   BOUNTY_PAID    a bounty was paid out: by the player (DEBT_PAID, Claim.lua) or to him (DEBT_RECEIVED, Debt.lua)
-- Never handed out: secret values, notes, suspicions. What the book does not know is nil.
--
-- Data, account-wide, additive (older versions leave the unknown table alone, no new DB version):
--   DeathNoteDB.api = { log = { { ev, key, by, t, at, target, victim, zone, src, conf, gold, payer, way, killTime } } }
--     newest first, at most LOG_MAX per event. It is the memory "at most once" (also after /reload) and what
--     GetAvengers answers from.

local ADDON, ns = ...
local Util = ns.Util
local IsSecret, Str, Num = Util.IsSecret, Util.Str, Util.Num

local A = { LOG_MAX = 100,       -- remembered per event
  HAND_SAME = 60,                -- a revenge noted by hand this soon after the last one on him is the same kill
  AUTO_SAME = 10,                -- the same for a recognised one (Attribution REVENGE_DEDUPE, which a /reload forgets)
  KILL_SAME = 120 }              -- one kill heard twice (Sync.lua BAG_DEDUPE)
ns.PublicAPI = A                 -- for tests

local EVENTS = { AVENGED = true, REVENGE_TAKEN = true, BOUNTY_PAID = true }
local SOURCES = { guild = "guild", friends = "friend", self = "self", realm = "realm" }
local CONFIDENCE = { certain = true, reported = true }

local function finite(v)
  v = Num(v)
  if v and v > -math.huge and v < math.huge then return v end
  return nil
end

---------------------------------------------------------------------------
-- Memory
---------------------------------------------------------------------------
local TEXTS = { "target", "victim", "zone", "payer", "way" }

local function sanitize(d)
  if type(d.api) ~= "table" or type(d.api.log) ~= "table" then d.api = nil; return end
  local out, n = {}, {}
  for _, r in ipairs(d.api.log) do
    if type(r) == "table" and EVENTS[r.ev] and Str(r.key) and Str(r.by) and finite(r.t) and CONFIDENCE[r.conf] then
      for _, f in ipairs(TEXTS) do r[f] = Str(r[f]) end
      r.at, r.gold, r.killTime = finite(r.at) or r.t, finite(r.gold), finite(r.killTime)
      if not SOURCES[r.src] then r.src = nil end
      n[r.ev] = (n[r.ev] or 0) + 1
      if n[r.ev] <= A.LOG_MAX then out[#out + 1] = r end
    end
  end
  d.api.log = out
end

-- The log, or nil. Before PLAYER_LOGIN (Store.Init) another addon may ask already: then it is read from the saved
-- table and never created (an empty DeathNoteDB with something in it would count as data of version 1).
local checked
local function log(create)
  local S = ns.Store
  local own = S and S.DB and S.DB()
  local d = own or _G.DeathNoteDB
  if type(d) ~= "table" then return nil end
  if checked ~= d then sanitize(d); checked = d end
  if create and own and not d.api then d.api = { log = {} } end
  return d.api and d.api.log
end

-- one kill, one event: the same event, target and avenger within `window` seconds (payments: also the same payer)
local function known(l, ev, key, by, t, window, payer)
  for i = 1, #l do
    local r = l[i]
    if r.ev == ev and r.key == key and r.by == by and r.payer == payer
      and math.abs((r.killTime or r.t) - t) < window then return true end
  end
  return false
end

---------------------------------------------------------------------------
-- What the others get
---------------------------------------------------------------------------
local function payload(r)
  return {
    id = table.concat({ r.ev, r.key, r.by, ("%d"):format(r.killTime or r.t), r.payer }, ":"),
    avenger = r.by, target = r.target, victim = r.victim, time = r.t, zone = r.zone,
    source = SOURCES[r.src], confidence = r.conf,
    gold = r.gold, payer = r.payer, way = r.way, killTime = r.killTime,
  }
end

local listeners = {}                                  -- event -> { { owner, func, gone } } in the order they came
local told = setmetatable({}, { __mode = "k" })       -- owner -> event -> true: his error was reported (once a session)

local function dispatch(r)
  local list = listeners[r.ev]
  if not list then return end
  -- a copy: a listener may register or unregister while it is called
  local now = {}
  for i = 1, #list do now[i] = list[i] end
  for i = 1, #now do
    local x = now[i]
    if not x.gone then
      local ok, err = pcall(x.func, r.ev, payload(r))
      if not ok then
        local e = told[x.owner]
        if not e then e = {}; told[x.owner] = e end
        if not e[r.ev] then
          e[r.ev] = true
          ns.ReportError(err)
        end
      end
    end
  end
end

local function publish(r, window)
  local l = log(true)
  if not l or known(l, r.ev, r.key, r.by, r.killTime or r.t, window, r.payer) then return end
  r.at = time()
  table.insert(l, 1, r)
  local n = 0
  for i = 1, #l do
    if l[i].ev == r.ev then
      n = n + 1
      if n > A.LOG_MAX then table.remove(l, i); break end
    end
  end
  dispatch(r)
end

---------------------------------------------------------------------------
-- From the book's events
---------------------------------------------------------------------------
-- "First Last" of a key; the own realm in the second part (an entry without surname) is no name
local function nameOf(key, e)
  if type(e) == "table" and Str(e.name) then return Str(Util.Display(e)) end
  local n, s = Util.SplitKey(key)
  if not n then return nil end
  if s and s ~= Util.OwnRealm() then return n .. " " .. s end
  return n
end

-- the own char he killed (or helped to kill) last; nil when no deed says it (an entry by hand, an imported one)
local function victimOf(e)
  local G = ns.Guild
  local best, at
  for _, d in ipairs(type(e.deaths) == "table" and e.deaths or {}) do
    if d.role == "kill" or d.role == "assist" then
      local me, t = Str(d.me), finite(d.t) or 0
      if me and (not at or t > at) and (me == Util.PlayerFullName() or (G and G.IsOwnChar and G.IsOwnChar(me))) then
        best, at = me, t
      end
    end
  end
  return best
end

local function entry(key)
  local S = ns.Store
  return S and S.Get and S.Get(key) or nil
end

ns:On("AVENGED_HEARD", function(key, by, t, src)
  key, by, t = Str(key), Str(by), finite(t)
  if not (key and by and t) then return end
  local e = entry(key)
  if not e then return end
  -- another book says so (its sender is checked, the kill itself nobody here saw): reported
  publish({ ev = "AVENGED", key = key, by = by, t = t, target = nameOf(key, e), victim = victimOf(e),
    src = Str(src), conf = "reported" }, A.KILL_SAME)
end)

-- "certain": the game itself credited the kill to the player (his killing blow, an honorable kill); a kill inferred
-- from the fight ("dies", "pvpkills") or noted by hand is "reported"
local SURE = { partykill = true, slain = true, honor = true }

ns:On("REVENGE", function(key)
  key = Str(key)
  local e = key and entry(key)
  local by, t = Util.PlayerFullName(), e and finite(e.lastRevenge)
  if not (e and by and t) then return end
  -- a mere suspicion is nobody to take revenge on
  if (finite(e.kills) or 0) <= 0 and (finite(e.assists) or 0) <= 0 and (finite(e.attacks) or 0) <= 0
    and e.manual ~= true then return end
  local l = type(e.revengeHandAt) == "table" and e.revengeHandAt or {}
  local hand = l[#l] == t and e.revengeAutoAt ~= t
  local how = ns.Attribution and Str(ns.Attribution.lastRevengeHow)
  publish({ ev = "REVENGE_TAKEN", key = key, by = by, t = t, target = nameOf(key, e), victim = victimOf(e),
    -- noted by hand: later and elsewhere, the place is not known
    zone = not hand and Str((Util.Zone())) or nil,
    src = "self", conf = (not hand and SURE[how]) and "certain" or "reported" }, hand and A.HAND_SAME or A.AUTO_SAME)
end)

-- x = a claim (the player paid) or an own record (he was paid); the kill time keeps "open again, paid" one payment
local function paid(x, by, payer, way, src, conf)
  if IsSecret(x) or type(x) ~= "table" then return end
  local key, kill = Str(x.key), finite(x.t)
  by, payer = Str(by), Str(payer)
  if not (key and kill and by and payer) then return end
  local e = entry(key)
  publish({ ev = "BOUNTY_PAID", key = key, by = by, t = time(), killTime = kill,
    target = nameOf(key, e or { name = x.name }), gold = finite(x.g), payer = payer, way = Str(way),
    src = x.via == "realm" and "realm" or src, conf = conf }, A.KILL_SAME)
end

ns:On("DEBT_PAID", function(x, how)
  if IsSecret(x) or type(x) ~= "table" then return end
  -- mail and trade: the game confirmed the gold; "hand" is the player's word
  how = Str(how)
  paid(x, x.by, Str(x.char) or Util.PlayerFullName(), how, "self", (how == "mail" or how == "trade") and "certain" or "reported")
end)
ns:On("DEBT_RECEIVED", function(x, how)
  if IsSecret(x) or type(x) ~= "table" then return end
  paid(x, x.char, x.owner, how, nil, "reported")
end)

---------------------------------------------------------------------------
-- The public table
---------------------------------------------------------------------------
local API = { API_VERSION = 1 }

local function badArgs(owner, event)
  if IsSecret(owner) or (type(owner) ~= "table" and not Str(owner)) then return "owner" end
  if not Str(event) or not EVENTS[event] then return "event" end
  return nil
end

local function remove(owner, event)
  local list = listeners[event]
  for i = 1, list and #list or 0 do
    if list[i].owner == owner then
      list[i].gone = true
      table.remove(list, i)
      return true
    end
  end
  return false
end

-- owner: a string or table of the caller; one function per owner and event (a second one takes its place).
-- Returns true, or false and which argument was wrong ("owner", "event", "func").
function API.RegisterCallback(owner, event, func)
  local bad = badArgs(owner, event)
  if bad then return false, bad end
  if IsSecret(func) or type(func) ~= "function" then return false, "func" end
  remove(owner, event)
  local list = listeners[event]
  if not list then list = {}; listeners[event] = list end
  list[#list + 1] = { owner = owner, func = func }
  return true
end

-- Returns true when something was registered.
function API.UnregisterCallback(owner, event)
  if badArgs(owner, event) then return false end
  return remove(owner, event)
end

-- The AVENGED events with time >= sinceTime (nil: all remembered), oldest first, fresh tables.
function API.GetAvengers(sinceTime)
  local since = finite(sinceTime) or -math.huge
  local out = {}
  for _, r in ipairs(log() or {}) do
    if r.ev == "AVENGED" and r.t >= since then out[#out + 1] = payload(r) end
  end
  table.sort(out, function(p, q) if p.time ~= q.time then return p.time < q.time end return p.id < q.id end)
  return out
end

_G.RevengeBookAPI = API
