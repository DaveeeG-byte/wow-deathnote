-- DeathNote - Realm.lua (Most Wanted, core)
-- Every client works out the list of the wanted players in its reach by itself, from one kind of statement only:
-- "I was killed by X". The sender is the victim; nobody passes on what others said, nobody can put a name on the list.
-- Data and rules only: no channel (RealmNet.lua), no screen (RealmUI.lua). In: Realm.Hear (and the own deaths, bus
-- event DEATH_RECORDED). Out: Realm.OwnDeed / Realm.OwnDeeds (what the channel sends) and the reading functions.
--
-- One switch: Realm.GATE (off in the code) or the hidden command "/dn realm beta on". Off: no table in DeathNoteDB, no
-- handler on DEATH_RECORDED, no event, nothing heard.
--
-- Heads before weight: only victims, their guilds and the days decide the tier (C.T1, C.T2). The weight of a deed orders
-- the list, it never lifts anybody into it.
--
-- Events (ns:Fire): REALM_STATE(state), REALM_LIST_CHANGED() (at most once per C.LIST_GAP seconds, never in combat),
-- REALM_TIER(key, old, new), REALM_OWN_DEED(deed) (a new own statement, for the channel to send), REALM_LEAVING() (the
-- player stops taking part; fired while everything still runs).
--
-- Data (DeathNoteDB.realm, language-neutral; an older version leaves the table alone). For the account: v, beta, join,
-- joinT (one person decides once) and net (RealmNet.lua). Everything else belongs to one side of the game: a list of the
-- Horde names players of the Alliance, so a character of the Alliance must never see it.
--   side  = "H" | "A": the side whose data lies here; other = the same fields (PER_SIDE) of the other side, put away.
--           They change places when a character of the other side logs in (sided).
--   heard = when somebody else was heard last (so that a /reload does not forget it)
--   own[killer]     = { { t, name, class, level, guild, guid, map, vl, vg, vk, fe, cr, me = <victim key>, sent }, ... }
--   killers[killer] = { name, class, level, lt, guild, guid, last, p = <a GUID named by one victim only>,
--                       q = { guild = { [victim] = other word or "" }, class = ... }: guild and class are what most victims
--                       name, q holds only those who said something else in their newest deed (see vote),
--                       days = { [day] = newest time }, seen = { [day] = time }, served = { times },
--                       (days: when the deeds were; seen: on which days this client learned of them, see newcomer)
--                       victims = { [victim] = { g = <guild in lower case or "">, l = <level gap>, t1, w1, map1, ... } } }
--                     the deeds of a victim lie flat in the array part, three numbers each, oldest first (a table per
--                     deed would cost several times the memory)
--   tiers[killer]   = { { t, tier }, ... } oldest first: what this client knew at a time (Realm.Tier(key, t))
--   hidden[killer]  = true
--   listened[day]   = true: a day on which this client was in the channel

local ADDON, ns = ...
local Util = ns.Util
local Call, IsSecret, Str, Num = Util.Call, Util.IsSecret, Util.Str, Util.Num

local Realm = {}
ns.Realm = Realm

Realm.GATE = false   -- the one switch of the whole realm part

local C = {
  WINDOW_DAYS = 14,
  T1 = { victims = 5, guilds = 3, days = 2 },    -- wanted
  T2 = { victims = 10, guilds = 5, days = 3 },   -- most wanted
  GUILD = { victims = 5, guilds = 3 },           -- so many victims must name his guild before it is shown (guildOfKiller)
  PER_PAIR_DAY = 1, KILLERS_PER_VICTIM_DAY = 6,  -- (the day counter holds at most 7)
  W_MIN = 0.25, W_MAX = 2.0, REPEAT_HALF = 0.5,
  -- the factors of a deed's weight (Realm.Weight)
  W_GREY = 1.5, W_LOW = 1.25, GAP_LOW = 5, W_FEW_KILLS = 1.25, FEW_KILLS = 2, W_FEUD = 0.5, W_CROWD = 0.75, W_MASS = 0.25,
  MAX_KILLERS = 500, MAX_VICTIMS = 20, MAX_ROWS = 50, CLOCK_SLACK = 600, LIST_GAP = 5,
  MAX_DEEDS = 5,            -- deeds kept per killer and victim (the newest; each further one weighs half anyway)
  EVICT = 20,               -- killers that go at once when the store is full
  LOUD = 12,                -- a victim who names n killers, more than LOUD of them, counts LOUD / n when it is decided who
                            -- goes: all his words together never more than LOUD, however many he names
  WANTED_KEEP = 400,        -- so many wanted players never give way to a watched one; the rest of the places stays open
  START_STEP = 8,           -- killers looked through per frame at the start
  MAX_SENDERS = 12000,      -- senders remembered (level, killers per day), this session
  MAX_TIERS = 600, TIER_LOG = 10,   -- histories (more than MAX_KILLERS: whoever is wanted keeps his), changes in each
  MAX_HIDDEN = 200, MAPS = 3,
  DAY_SHIFT = 14400,        -- a day of the list begins at 04:00 UTC, the same for every client
  LEVEL_MAX = 100, LEVEL_FREE = 3, LEVEL_PER_HOUR = 6,   -- a sender's level: rises at most this fast
  -- a day counts only once the client heard something new on a further day (Realm.lua, newcomer): a deed heard this
  -- soon belongs to its own day; who has not listened for so many days learns the past at once
  FRESH_MAX = 900, NEWCOMER_DAYS = 7,
  MIN_VICTIM_LEVEL = 10,    -- a victim below this level at the deed says nothing (throwaway characters)
  STRIKES = 5,              -- broken messages of one sender before he is muted for the session
  NAME_MAX = 48, GUILD_MAX = 96, MAP_MAX = 99999,        -- bytes, bytes, map id
  SERVE = 0.8, SERVE_GAP = 60, SERVE_MAX = 10,           -- each witnessed revenge: score x 0.8
  CROWD_WINDOW = 20, CROWD_FOES = 3, CROWD_HITTERS = 2, MASS_FOES = 10, MASS_FOES_GROUP = 5, MASS_GROUP = 6,
  FEUD_TIME = 86400,
  -- the channel (RealmNet.lua)
  SEND_GAP = 2, SEND_PER_MIN = 8, SEND_PER_HOUR = 50, HEAR_PER_MIN = 10, HEAR_PER_HOUR = 60, HEAR_ALL_PER_MIN = 120,
  FRESH_DELAY = { 5, 60 }, REPEAT_EVERY = 900, REPEAT_JITTER = 180, JOIN_DELAY = 10,
  -- the bounty (RealmBounty.lua)
  BOUNTY_OPEN_MAX = 3, BOUNTY_DAYS = 7, DEBT_BLOCK_DAYS = 7, UNPAID_SHOOTERS = 3,
  BOUNTY = {
    UNPAID_DAYS = 7,          -- days after the kill before "not paid" may be said
    CLAIM_DAYS = 14,          -- a kill older than this is not claimed any more
    KEEP_DAYS = 30,           -- claims, records, what was heard about payments
    HEARD_DAYS = 21,          -- a bounty heard is remembered this long after its posting (to check N and R)
    SKEW = 60,                -- a kill this much before the posting or after the end still counts (the server's clock)
    SAME = 60,                -- one kill told twice
    PER_TARGET = 10, HEARD_MAX = 300, POSTERS_MAX = 150, SHOOTERS_MAX = 6, WAS_MAX = 3,
    CLAIMS_PER_BOUNTY = 10, CLAIMS_MAX = 60, CLAIMS_PER_SHOOTER = 3, EARNED_MAX = 50, ENDED_MAX = 50,
    CLAIM_GAP = 600, CLAIM_GAP_LONG = 4 * 3600, CLAIM_DAY_MAX = 6,   -- a claim sent again (as Claim.lua)
    NEAR = 1200,              -- a poster heard within this time is in reach (a bit longer than one round)
    CLAIM_GAP_SILENT = 3600,  -- a claim sent while nothing was heard of the poster: again after this time
    RECEIPT_GAP = 540,        -- a repeated claim is answered at most this often (a bit under CLAIM_GAP)
    NONE_GAP = 3600, NONE_HOUR = 6,   -- "no bounty": to one player at most this often, and so many an hour in all
    END_GAP = 7200,           -- the taking back is repeated this often until the bounty would have run out
    WORD_GAP = 86400, WORD_DAYS = 7,   -- R (for WORD_DAYS days) and N are repeated once a day
    ROUND_MAX = 6,            -- messages per round of repeats
    CLAIM_ROUND = 2,          -- of these claims sent again
    LEVEL_GAP = 20,           -- "not paid" by somebody this far below the target does not count
    LETTER_SAME = 10,         -- two clicks on one letter (as long as the inbox holds as many letters as before)
    LETTER_BLIND = 1,         -- the same for a client that does not count the letters
    REMIND = { 1, 3 },        -- days
    START_STEP = 12,          -- targets and posters looked through per frame at the start
  },
  -- the board of the avengers (RealmHonor.lua)
  HONOR = {
    POINTS = { 1, 2 },          -- a wanted, a most wanted player
    HALF = 0.5, HALF_DAYS = 7,  -- the same person again within these days: half as much, a quarter ...
    WEEK_DAYS = 7,              -- "week" = the last 7 days, as the guild's week (GuildLog.lua)
    HEAR_DAYS = 7,              -- A and W older than this are not taken
    SETTLE_DAYS = 14,           -- after this the points of a kill stand for good (a payment may still confirm it until then)
    KEEP_DAYS = 21,             -- a settled kill is kept this long (it still halves later ones)
    ALL_DAYS = 180,             -- an avenger without a kill for this long goes
    SAME = 120,                 -- the avenger's and the witness's time of one kill differ at most by this
    CLAIMS_PER_DAY = 6,         -- kills of one avenger per day
    SAME_TARGET = 3,            -- of these on the same target (one counts: the first one that is confirmed)
    WITNESS_PER_DAY = 20,       -- W of one person per day
    WITNESSES = 4,              -- persons kept per kill
    MAX_CLAIMS = 48,            -- per avenger: CLAIMS_PER_DAY on the 8 days that HEAR_DAYS can touch, so none that may
                                -- still come again is ever dropped
    START_STEP = 10,            -- avengers looked through per frame at the start
    MAX_AVENGERS = 150, MAX_LOOSE = 300, EVICT = 10, MAX_ROWS = 50,
    MAX_OWN = 60, LETTER = 6, LETTER_GAP = 21600,   -- own statements kept; said again per login, not within 6 hours
    THANKS_PER_DAY = 10, THANKS_PER_CATCH = 20, MAX_THANKS = 100, THANKS_DAYS = 14,
    THANKS_GAP = 1800, THANKS_TRIES = 6, THANKS_ROUND = 4,   -- a thank you to somebody who may not be there: again
                                -- this far apart, this often by the clock (then only when he is heard), so many at a time
    THANKS_NEAR = 60,           -- heard within this time: he is there
    THANKS_SEEN = 120,          -- he is heard: tried again, but not sooner than this after the last time
    FRESH = 900,                -- somebody else's kill confirmed this soon is news (REALM_HONOR_CATCH fresh)
    FRESH_MINE = 86400,         -- the own kill confirmed this soon after it: the moment opens
    PER_MIN = 8, PER_HOUR = 30, THANKS_PER_MIN = 3, THANKS_PER_HOUR = 10,   -- received per sender (RealmNet)
  },
}
Realm.C = C

local floor, max, min, huge = math.floor, math.max, math.min, math.huge
local DAY = 86400
local WINDOW = C.WINDOW_DAYS * DAY
local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true,
  WARLOCK = true, DRUID = true, DEATHKNIGHT = true, MONK = true, DEMONHUNTER = true, EVOKER = true }

local function finite(v) return type(v) == "number" and not IsSecret(v) and v == v and v > -huge and v < huge end
-- a whole number within lo..hi, else nil
local function int(v, lo, hi)
  if not finite(v) or v < lo or v > hi or v ~= floor(v) then return nil end
  return v
end
local function dayOf(t) return floor((t - C.DAY_SHIFT) / DAY) end
Realm.DayOf = dayOf

-- the server's clock where the client has it, so that a PC with a wrong clock still agrees with the others
local function now()
  local s = Num(Call(rawget(_G, "GetServerTime")))
  if s and s > 1e9 then return floor(s) end
  return time()
end
Realm.Now = now
local function inCombat() return Util.True(Call(_G.InCombatLockdown)) end

---------------------------------------------------------------------------
-- Names (no free text: letters only)
---------------------------------------------------------------------------
local function utf8ok(s)
  if not s:find("[\128-\255]") then return true end
  local i, n = 1, #s
  while i <= n do
    local b = s:byte(i)
    local more = (b < 128 and 0) or (b >= 194 and b < 224 and 1) or (b >= 224 and b < 240 and 2) or (b >= 240 and b < 245 and 3)
    if not more or i + more > n then return false end
    for j = i + 1, i + more do
      local c = s:byte(j)
      if c < 128 or c > 191 then return false end
    end
    i = i + more + 1
  end
  return true
end

local function goodName(s) return #s <= C.NAME_MAX and not s:find("[%c%d%s]") and not s:find("[^%w'\128-\255]") and utf8ok(s) end

-- "Name Surname" -> key, or nil (only a full name says who somebody is)
local function keyOfFull(full)
  full = Str(full)
  if not full or #full > 2 * C.NAME_MAX + 1 then return nil end
  local n, s = full:match("^(%S+) (%S+)$")
  if not n or not goodName(n) or not goodName(s) then return nil end
  return (Util.KeyFor(n, s))
end

-- the key of a sender as the server names him ("Name Surname" or "Name Surname-Realm"), and his full name; nil without
-- a surname. The realm is cut off: it is never part of a key.
function Realm.SenderKey(sender)
  sender = Str(sender)
  if not sender or #sender > 200 then return nil end
  local full = sender:match("^([^%-]+)")
  local key = keyOfFull(full)
  if key then return key, full end
end

-- a guild name as sent ("" = none), nil when it cannot be one
local function guildOK(g)
  if type(g) ~= "string" or IsSecret(g) then return nil end
  if g == "" then return g end
  if #g > C.GUILD_MAX or g:find("[^%a '%-\128-\255]") or g:find("^ ") or g:find(" $") or g:find("  ", 1, true)
    or not utf8ok(g) then return nil end
  return g
end
local function guidOK(g)
  if type(g) ~= "string" or IsSecret(g) then return nil end
  return #g <= 40 and g:match("^Player%-%w+%-%w+$") or nil
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local rd                -- DeathNoteDB.realm while the realm part runs
local job               -- the start is still looking through the table (Realm.Init)
local lateDeaths = {}   -- own deaths meanwhile
local started = false   -- handlers registered (once per session)
local nKillers, nTiers = 0, 0
local agg = {}          -- killer -> { tier, victims, guilds, days, score, low, till }: valid while now < till
local sLevel = {}       -- sender -> minute * 1000 + level at its last change
local sDays = {}        -- sender -> killers per day, one octal digit per day (digit 0 = the day after `anchor`)
local nSenders, anchor = 0, nil
local reports, nReports = {}, 0   -- others with an accepted statement (Realm.Stats)
local muted, strikes = {}, {}
local counters = {}
local list, listed, listTill = nil, {}, 0   -- the built list (Realm.List), its rows by key
local dirty = true
local waiting, afterFight = false, false     -- REALM_LIST_CHANGED on its way / held back by a fight
local lastFire

local markedDay, newDay, isNew   -- (Realm.Listening, newcomer)
local function resetRuntime()
  nKillers, nTiers, agg, sLevel, sDays, nSenders, anchor = 0, 0, {}, {}, {}, 0, nil
  muted, strikes, counters = {}, {}, {}
  reports, nReports = {}, 0
  markedDay, newDay, isNew = nil, nil, nil
  list, listed, listTill, dirty, waiting, afterFight, lastFire = nil, {}, 0, true, false, false, nil
end

local function saved()
  local d = ns.Store and ns.Store.DB and ns.Store.DB()
  local r = type(d) == "table" and d.realm
  return type(r) == "table" and r or nil, d
end

-- "H", "A", or nil while the client does not say
function Realm.Side()
  local f = Str(Call(_G.UnitFactionGroup, "player"))
  return f == "Horde" and "H" or f == "Alliance" and "A" or nil
end
local PER_SIDE = { "own", "killers", "tiers", "hidden", "listened", "heard", "bounty", "honor" }
local noSide = false    -- the side is not known yet: the realm part stays off, whose data it is cannot be told
-- puts the data of the logged-in character's side in place
local function sided(r)
  local side = Realm.Side()
  noSide = side == nil
  if noSide then return false end
  if r.side ~= "H" and r.side ~= "A" then r.side = side
  elseif r.side ~= side then
    local was, away = type(r.other) == "table" and r.other or {}, {}
    for _, f in ipairs(PER_SIDE) do away[f], r[f] = r[f], was[f] end
    r.side, r.other = side, next(away) ~= nil and away or nil
  end
  return true
end

---------------------------------------------------------------------------
-- The switch
---------------------------------------------------------------------------
function Realm.Available()
  if Realm.GATE == true then return true end
  local r = saved()
  return r ~= nil and r.beta == true
end
function Realm.Joined()
  local r = saved()
  if r and type(r.join) == "boolean" then return r.join end
  return nil
end
function Realm.Enabled() return not noSide and Realm.Available() and Realm.Joined() == true end

local function state()
  if not Realm.Available() then return "off" end
  local j = Realm.Joined()
  if j == nil then return "asking" elseif not j then return "off" end
  local N = ns.RealmNet
  local s = N and N.State and Call(N.State)
  return type(s) == "string" and s or "waiting"
end

local function ensure()
  local r, d = saved()
  if not r and d then r = { v = 1 }; d.realm = r end
  if r then sided(r) end
  return r
end

local start   -- (below)
function Realm.SetBeta(on)
  if not on and not saved() then return end
  local r = ensure()
  if not r then return end
  if not on and Realm.GATE ~= true and Realm.Enabled() then ns:Fire("REALM_LEAVING") end
  r.beta = on and true or nil
  start()
  ns:Fire("REALM_STATE", state())
end
function Realm.SetJoin(on)
  if not Realm.Available() then return false end
  local r = ensure()
  if not r then return false end
  -- last chance to send something (RealmBounty takes the own bounties back, RealmNet leaves after that)
  if not on and Realm.Enabled() then ns:Fire("REALM_LEAVING") end
  r.join, r.joinT = on and true or false, now()
  start()
  ns:Fire("REALM_STATE", state())
  return true
end

-- "/dn realm beta on|off" (hidden: measuring before the release); true when it was a command of the realm part
function Realm.Slash(rest)
  local v = type(rest) == "string" and rest:lower():match("^beta%s+(%a+)%s*$")
  if v ~= "on" and v ~= "off" then return false end
  Realm.SetBeta(v == "on")
  Util.Print("Realm beta: ", Realm.Available() and ns.L.WORD_ON or ns.L.WORD_OFF)
  return true
end

---------------------------------------------------------------------------
-- Weight and tier (pure)
---------------------------------------------------------------------------
local function clampW(w) return max(C.W_MIN, min(C.W_MAX, w)) end

-- the weight of a deed; prior = older deeds on the same victim (each halves it)
function Realm.Weight(deed, prior)
  local w = 1
  local gap = deed.level > 0 and deed.level - deed.vl or 0
  if gap > 0 and ns.Ledger and deed.vl <= ns.Ledger.GreyLevel(deed.level) then w = w * C.W_GREY
  elseif gap >= C.GAP_LOW then w = w * C.W_LOW end
  if deed.vk <= C.FEW_KILLS then w = w * C.W_FEW_KILLS end
  if deed.fe == 1 then w = w * C.W_FEUD end
  if deed.cr == 2 then w = w * C.W_MASS elseif deed.cr == 1 then w = w * C.W_CROWD end
  return clampW(w * C.REPEAT_HALF ^ (prior or 0))
end

local function tierOf(victims, guilds, days)
  local a, b = C.T1, C.T2
  if victims >= b.victims and guilds >= b.guilds and days >= b.days then return 2 end
  if victims >= a.victims and guilds >= a.guilds and days >= a.days then return 1 end
  return 0
end

local seenGuild, gen = {}, 0
-- heads of a killer at a time: victims, guilds, days that count for the tier, days of the deeds (all victims without a
-- guild are one guild). Days that count: never more than those on which this client learned of the deeds.
local function heads(k, at)
  gen = gen + 1
  if gen % 1000 == 0 then seenGuild = {} end
  local from, nv, ng, nd, nl = at - WINDOW, 0, 0, 0, 0
  for _, v in pairs(k.victims) do
    if v[#v - 2] > from then
      nv = nv + 1
      if seenGuild[v.g] ~= gen then seenGuild[v.g] = gen; ng = ng + 1 end
    end
  end
  for _, t in pairs(k.days) do if t > from then nd = nd + 1 end end
  for _, t in pairs(k.seen) do if t > from then nl = nl + 1 end end
  return nv, ng, min(nd, nl), nd
end

local function score(k, at)
  local from, sum, low, till = at - WINDOW, 0, 0, huge
  for _, v in pairs(k.victims) do
    local nth = 0
    for i = 1, #v, 3 do
      local t = v[i]
      if t > from then
        sum = sum + clampW(v[i + 1] * C.REPEAT_HALF ^ nth)
        nth = nth + 1
        if t < till then till = t end
      end
    end
    if nth > 0 and v.l and v.l >= C.GAP_LOW then low = low + 1 end
  end
  for _, t in pairs(k.days) do if t > from and t < till then till = t end end
  for _, t in pairs(k.seen) do if t > from and t < till then till = t end end
  local served = 0
  for i = 1, #(k.served or "") do
    local t = k.served[i]
    if t > from then served = served + 1; if t < till then till = t end end
  end
  return sum * C.SERVE ^ served, low, served, till + WINDOW
end

---------------------------------------------------------------------------
-- Tier history
---------------------------------------------------------------------------
local function lastTier(r, key)
  local l = r.tiers[key]
  return l and l[#l] and l[#l].tier or 0
end

local function capTiers(r)
  if nTiers <= C.MAX_TIERS then return end
  local all = {}
  for key, l in pairs(r.tiers) do all[#all + 1] = { key, l[#l].tier > 0 and 1 or 0, l[#l].t } end
  table.sort(all, function(a, b)
    if a[2] ~= b[2] then return a[2] < b[2] end
    if a[3] ~= b[3] then return a[3] < b[3] end
    return a[1] < b[1]
  end)
  for i = 1, #all - C.MAX_TIERS + C.EVICT do r.tiers[all[i][1]] = nil; nTiers = nTiers - 1 end
end

-- writes a change of tier into the history; returns the old tier when it changed
local function noteTier(r, key, tier, t)
  local old = lastTier(r, key)
  if old == tier then return nil end
  local l = r.tiers[key]
  if not l then l = {}; r.tiers[key] = l; nTiers = nTiers + 1 end
  local before = l[#l]
  l[#l + 1] = { t = before and max(before.t, t) or t, tier = tier }
  while #l > C.TIER_LOG do table.remove(l, 1) end
  capTiers(r)
  return old
end

-- a tier that sank because deeds ran out sank when they did, not when somebody looked (login after days)
local function replay(r, key, k, at)
  if lastTier(r, key) == 0 then return end
  local ends = {}
  for _, v in pairs(k.victims) do local e = v[#v - 2] + WINDOW; if e <= at then ends[#ends + 1] = e end end
  for _, t in pairs(k.days) do if t + WINDOW <= at then ends[#ends + 1] = t + WINDOW end end
  for _, t in pairs(k.seen) do if t + WINDOW <= at then ends[#ends + 1] = t + WINDOW end end
  table.sort(ends)
  for i = 1, #ends do
    local tier = tierOf(heads(k, ends[i]))
    if tier < lastTier(r, key) then noteTier(r, key, tier, ends[i]) end
  end
end

---------------------------------------------------------------------------
-- Senders: level and killers per day (this session; rebuilt from the data at the start)
---------------------------------------------------------------------------
local DIGITS = C.WINDOW_DAYS + 2
local POW = {}
for i = 0, DIGITS do POW[i] = 8 ^ i end

local function setAnchor(at)
  local d = dayOf(at)
  if d == anchor then return end
  if anchor then
    local by = d - anchor
    for s, x in pairs(sDays) do
      if by >= DIGITS or -by >= DIGITS then x = 0
      elseif by > 0 then x = (x % POW[DIGITS - by]) * POW[by]
      else x = floor(x / POW[-by]) end
      sDays[s] = x
    end
  end
  anchor = d
end
local function killersOn(s, day)
  local p = anchor + 1 - day
  if p < 0 or p >= DIGITS then return 0 end
  return floor((sDays[s] or 0) / POW[p]) % 8
end
local function countKiller(s, day, by)
  local p = anchor + 1 - day
  if p < 0 or p >= DIGITS then return end
  local n = killersOn(s, day) + by
  if n >= 0 and n <= 7 then sDays[s] = (sDays[s] or 0) + by * POW[p] end
end
local dropOwnSide   -- (below)
local function addReport(s)
  if not reports[s] and nReports < C.MAX_SENDERS then reports[s] = true; nReports = nReports + 1 end
end
local function addSender(s)
  if sDays[s] then return end
  if rd and rd.killers[s] then dropOwnSide(s) end   -- he speaks on my side: no killer of my side
  if nSenders >= C.MAX_SENDERS then
    -- full: half of them is forgotten in one go (their deeds stay, only their counters start again)
    local n = 0
    for k in pairs(sDays) do
      n = n + 1
      if n % 2 == 0 then sDays[k], sLevel[k] = nil, nil; nSenders = nSenders - 1 end
    end
  end
  sDays[s] = 0
  nSenders = nSenders + 1
end

-- false when a character cannot have this level now (it sank, or rose faster than anybody levels)
local function levelFits(s, level, at)
  local x = sLevel[s]
  local minute = floor(at / 60)
  if not x then sLevel[s] = minute * 1000 + level; return true end
  local old, m0 = x % 1000, floor(x / 1000)
  if level == old then return true end
  if level < old or level - old > C.LEVEL_FREE + max(0, minute - m0) / 60 * C.LEVEL_PER_HOUR then return false end
  sLevel[s] = minute * 1000 + level
  return true
end

local function levelOK(key, level, at)
  level = int(level, 1, C.LEVEL_MAX)
  if not level or muted[key] then return false end
  addSender(key)
  if levelFits(key, level, at) then return true end
  muted[key] = "level"
  return false
end
-- The same check for the other kinds of messages (RealmBounty, RealmHonor): one memory for all of them. false when no
-- level was named, or when the character cannot have it: then he is muted for the session. at: nil = now.
function Realm.LevelOK(sender, level, at)
  local key = Realm.SenderKey(sender)
  return key ~= nil and levelOK(key, level, finite(at) and at or now())
end

function Realm.Mute(sender, why)
  local key = Realm.SenderKey(sender)
  if key and not muted[key] then muted[key] = Str(why) or "mute" end
end
function Realm.Muted(sender)
  local key = Realm.SenderKey(sender)
  return key and muted[key] or nil
end

---------------------------------------------------------------------------
-- Days
---------------------------------------------------------------------------
-- The time of a deed is the sender's own word: five liars could fill two days in one evening. So a day counts for the
-- tier only as far as this client learned something new about the killer on as many different days. Whoever has not
-- listened for C.NEWCOMER_DAYS days (new, or back from a break) cannot tell and takes the days as they are told: else
-- his list would be empty on the first evening.
local function newcomer(day)
  if newDay ~= day then
    newDay, isNew = day, true
    for i = 1, C.NEWCOMER_DAYS do if rd.listened[day - i] then isNew = false; break end end
  end
  return isNew
end
-- the client is in the channel now (RealmNet says so with every round of repetitions; hearing somebody does, too)
function Realm.Listening(at)
  if not rd then return end
  local day = dayOf(finite(at) and at or now())
  if markedDay == day then return end
  markedDay = day
  rd.listened[day] = true
  for d in pairs(rd.listened) do if d <= day - 2 * C.NEWCOMER_DAYS or d > day then rd.listened[d] = nil end end
end

local SEEN_MAX = max(C.T1.days, C.T2.days)   -- more never matter
-- a new deed of the time t about k, heard now
local function learn(k, t, at)
  local seen, today = k.seen, dayOf(at)
  local d, x = today, at
  if at - t <= C.FRESH_MAX or newcomer(today) then d, x = dayOf(t), t end
  if seen[d] then seen[d] = max(seen[d], x); return end
  seen[d] = x
  local n, old = 0, nil
  for q, u in pairs(seen) do
    n = n + 1
    if not old or u < seen[old] or (u == seen[old] and q < old) then old = q end
  end
  if n > SEEN_MAX then seen[old] = nil end
end

---------------------------------------------------------------------------
-- Killers
---------------------------------------------------------------------------
local pendingTier = {}   -- REALM_TIER waits until the data is in order again
local function fireTiers()
  while #pendingTier > 0 do
    local e = table.remove(pendingTier, 1)
    ns:Fire("REALM_TIER", e[1], e[2], e[3])
  end
end

local function forgetVictim(k, vk)
  k.victims[vk] = nil
  for _, said in pairs(k.q or {}) do said[vk] = nil end
end
local function dropVictim(k, vk)
  local v = k.victims[vk]
  for i = 1, #v, 3 do countKiller(vk, dayOf(v[i]), -1) end
  forgetVictim(k, vk)
end

local function dropKiller(key, at)
  local k = rd.killers[key]
  for vk in pairs(k.victims) do dropVictim(k, vk) end
  rd.killers[key], agg[key] = nil, nil
  nKillers = nKillers - 1
  local old = noteTier(rd, key, 0, at)
  if old then pendingTier[#pendingTier + 1] = { key, old, 0 }; dirty = true end
end

-- takes what is older than the window out of a killer; true when nothing is left
local function expire(k, at)
  local from = at - WINDOW
  for vk, v in pairs(k.victims) do
    while v[1] and v[1] <= from do table.remove(v, 1); table.remove(v, 1); table.remove(v, 1) end
    if not v[1] then forgetVictim(k, vk) end
  end
  for d, t in pairs(k.days) do if t <= from then k.days[d] = nil end end
  for d, t in pairs(k.seen) do if t <= from then k.seen[d] = nil end end
  if k.served then
    for i = #k.served, 1, -1 do if k.served[i] <= from then table.remove(k.served, i) end end
    if #k.served == 0 then k.served = nil end
  end
  return next(k.victims) == nil
end

local function compute(k, at, a)
  a = a or {}
  local counted
  a.victims, a.guilds, counted, a.days = heads(k, at)
  a.score, a.low, a.served, a.till = score(k, at)
  a.tier = tierOf(a.victims, a.guilds, counted)
  return a
end

-- the figures of a killer, fresh; nil when he is gone
local function figures(key, at)
  local k = rd.killers[key]
  if not k then return nil end
  local a = agg[key]
  if a and at < a.till then return a end
  local was = lastTier(rd, key)
  if not a or a.till <= at then
    replay(rd, key, k, at)
    if expire(k, at) then
      -- the replay wrote the way down already
      if was > 0 then pendingTier[#pendingTier + 1] = { key, was, 0 }; dirty = true end
      dropKiller(key, at)
      return nil
    end
  end
  a = compute(k, at, a)
  agg[key] = a
  noteTier(rd, key, a.tier, at)
  if a.tier ~= was then pendingTier[#pendingTier + 1] = { key, was, a.tier } end
  if a.tier > 0 or was > 0 then dirty = true end
  return a
end

-- Full: the killers with the fewest independent victims go first (guilds, then victims; among those with one victim the
-- ones of a victim who fills the store with many such, then the oldest). A victim who names more than C.LOUD killers
-- counts the less, the more he names: a dozen characters who invent hundreds of names never stand above the one honest
-- victim of a real killer. Whoever is wanted never goes for one who is only watched, as long as the wanted ones leave
-- room (C.WANTED_KEEP; the strongest of them keep that right).
local function evict(at)
  local all, names, singles, rank, sorted, wanted = {}, {}, {}, {}, {}, {}
  local killers = rd.killers
  for key in pairs(killers) do all[#all + 1] = key end
  for i = 1, #all do
    local a, only = figures(all[i], at), nil
    if a then
      for vk in pairs(killers[all[i]].victims) do names[vk] = (names[vk] or 0) + 1; only = vk end
      if a.victims == 1 then singles[only] = (singles[only] or 0) + 1 end
    end
  end
  if nKillers < C.MAX_KILLERS then return end
  local from, span = at - WINDOW, WINDOW + 1
  local base = 20 * C.MAX_VICTIMS + 1
  local band = base * base * 100 * span
  local weight, loud = {}, false   -- in whole numbers, so that the order of the victims does not matter
  for vk, n in pairs(names) do
    if n > C.LOUD then weight[vk] = max(1, floor(20 * C.LOUD / n + 0.5)); loud = true end
  end
  local best, mark = {}, {}
  -- one number per killer (sorting numbers is several times cheaper than a comparison in Lua)
  for i = 1, #all do
    local key = all[i]
    local k = killers[key]
    if k then
      local a = agg[key]
      local guilds, victims = a.guilds * 20, a.victims * 20
      if loud then
        guilds, victims = 0, 0   -- (of a guild the quietest victim counts)
        for vk, v in pairs(k.victims) do
          local w, g = weight[vk] or 20, v.g
          victims = victims + w
          if mark[g] ~= i then mark[g], best[g] = i, w; guilds = guilds + w
          elseif w > best[g] then guilds = guilds + w - best[g]; best[g] = w end
        end
      end
      local crowd = a.victims == 1 and singles[next(k.victims)] or 0
      local x = ((guilds * base + victims) * 100 + 99 - min(crowd, 99)) * span + max(0, k.last - from)
      rank[i] = x
      if a.tier > 0 then wanted[#wanted + 1] = x end
    end
  end
  local weak = -1
  if #wanted > C.WANTED_KEEP then table.sort(wanted); weak = wanted[#wanted - C.WANTED_KEEP] end
  for i = 1, #all do
    local x = rank[i]
    if x then
      if x > weak and agg[all[i]].tier > 0 then x = x + band; rank[i] = x end
      sorted[#sorted + 1] = x
    end
  end
  table.sort(sorted)
  local n = min(#sorted, nKillers - C.MAX_KILLERS + C.EVICT)
  local limit = sorted[n]
  for pass = 1, 2 do   -- those below the limit first, then as many at the limit as are left
    for i = 1, #all do
      local x = rank[i]
      if n > 0 and x and ((pass == 1 and x < limit) or (pass == 2 and x == limit)) then dropKiller(all[i], at); n = n - 1 end
    end
  end
end

-- 21st victim: the biggest guild among the victims loses its oldest one, so that one guild can never push the others
-- out. Returns the victim that goes (may be the new one).
local function surplus(k, vk, g, t)
  local n, big = { [g] = 1 }, 1
  for _, v in pairs(k.victims) do n[v.g] = (n[v.g] or 0) + 1; big = max(big, n[v.g]) end
  local out, ot
  if n[g] == big then out, ot = vk, t end
  for key, v in pairs(k.victims) do
    local vt = v[#v - 2]
    if n[v.g] == big and (not ot or vt < ot or (vt == ot and key < out)) then out, ot = key, vt end
  end
  return out
end

-- What a victim says about the killer in his newest deed (field = guild | class, "" = nothing). The word of most victims
-- stands in k[field]; its time never matters, so whoever speaks last (or ahead of the clock) does not win.
local function word(k, field, vk)
  local said = k.q and k.q[field]
  return said and said[vk] or k[field] or ""
end
local function vote(k, field, value, vk)
  value = value or ""
  if word(k, field, vk) == value then return end
  local all, n = {}, {}
  for key in pairs(k.victims) do
    local w = key == vk and value or word(k, field, key)
    all[key] = w
    if w ~= "" then n[w] = (n[w] or 0) + 1 end
  end
  local best = n[k[field] or ""] and k[field] or nil   -- (a draw: who is there stays)
  for w, c in pairs(n) do
    if not best or c > n[best] or (c == n[best] and best ~= k[field] and w < best) then best = w end
  end
  local other
  for key, w in pairs(all) do if w ~= (best or "") then other = other or {}; other[key] = w end end
  k[field] = best
  k.q = k.q or {}
  k.q[field] = other
  if next(k.q) == nil then k.q = nil end
end
-- the class: from two victims on; the guild is a free text, so it is shown only when enough independent victims name it
-- (C.GUILD) and more than half of those who name one at all: who did not see it says nothing against it. Else nil
local function classOf(k)
  local n = 0
  for vk in pairs(k.victims) do if word(k, "class", vk) == k.class then n = n + 1 end end
  return n >= 2 and k.class or nil
end
local function guildOfKiller(k)
  if not k.guild then return nil end
  local n, all, ng, seen = 0, 0, 0, {}
  for vk, v in pairs(k.victims) do
    local w = word(k, "guild", vk)
    if w ~= "" then all = all + 1 end
    if w == k.guild then
      n = n + 1
      if not seen[v.g] then seen[v.g] = true; ng = ng + 1 end
    end
  end
  return n >= C.GUILD.victims and ng >= C.GUILD.guilds and n * 2 > all and k.guild or nil
end

-- the GUID is kept only when two different victims name the same, and stays then
local function agree(k, field, value, vk)
  if value == nil or k[field] == value then return end
  k.p = k.p or {}
  local p = k.p[field]
  if p and p[1] == value and p[2] ~= vk then
    k[field] = value
    k.p[field] = nil
    if next(k.p) == nil then k.p = nil end
  elseif not p or p[2] ~= vk or p[1] ~= value then
    k.p[field] = { value, vk }
  end
end

---------------------------------------------------------------------------
-- REALM_LIST_CHANGED: bundled, never in combat
---------------------------------------------------------------------------
local function fireList()
  waiting = false
  if not Realm.Enabled() then return end
  if inCombat() then afterFight = true; return end
  lastFire = Num(Call(_G.GetTime)) or 0
  ns:Fire("REALM_LIST_CHANGED")
end
local function announce()
  if waiting or afterFight then return end
  local After = _G.C_Timer and _G.C_Timer.After
  if not After then return fireList() end
  waiting = true
  local gt = Num(Call(_G.GetTime)) or 0
  After(lastFire and max(0, min(C.LIST_GAP, lastFire + C.LIST_GAP - gt)) or 0, fireList)
end
dropOwnSide = function(key)
  dropKiller(key, now())
  fireTiers()
  if dirty then announce() end
end

---------------------------------------------------------------------------
-- Hearing
---------------------------------------------------------------------------
local function count(what) counters[what] = (counters[what] or 0) + 1 end

local function strike(vk)
  strikes[vk] = (strikes[vk] or 0) + 1
  if strikes[vk] >= C.STRIKES then muted[vk] = "broken"; strikes[vk] = nil end
end

local function myKey() return keyOfFull(Util.PlayerFullName()) end

-- The guild a sender claims, in lower case. It is his own word; checked where the client can: a guildmate counts as one
-- whatever he claims, and whoever claims MY guild though its roster proves that he is not in it counts as without a
-- guild. In doubt (no roster yet, first names only) his word stands: a lie gains nothing there, he could as well name
-- any other guild, but an honest guildmate would lose his.
local function guildOf(full, vg)
  vg = vg:lower()
  local G = ns.Guild
  local mine = G and G.Name and Str(Call(G.Name))
  if not mine then return vg end
  mine = mine:lower()
  -- (true: from the roster read last; a message of the channel never makes the client read it in a fight)
  if Util.True(Call(G.IsGuildmate, full, true)) then return mine end
  if vg == mine and Util.True(Call(G.SurelyNoMate, full, true)) then return "" end
  return vg
end

-- A killer is of the other side. Named here is somebody this client knows to be of mine: myself, an own character, a
-- sender heard in the channel, a guildmate, a friend (the full name each time).
local function ownSide(key, full)
  if key == myKey() or sDays[key] then return true end
  local G, F = ns.Guild, ns.Friends
  if G and (Util.True(Call(G.IsOwnChar, full)) or Util.True(Call(G.IsGuildmate, full, true))) then return true end
  local f = F and F.FriendOf and Call(F.FriendOf, full)
  return type(f) == "table" and Str(f.surname) ~= nil
end

-- the fields of a statement, or nil and the reason
local function check(deed)
  if type(deed) ~= "table" or IsSecret(deed) then return nil, "broken" end
  local key = keyOfFull(deed.name)
  if not key then return nil, "name" end
  if deed.key ~= nil and Str(deed.key) ~= key then return nil, "key" end
  local class = Str(deed.class)
  if class and not CLASSES[class] then return nil, "broken" end
  if deed.guid ~= nil and not guidOK(deed.guid) then return nil, "broken" end
  local d = { key = key, name = deed.name, class = class, guid = deed.guid, guild = guildOK(deed.guild), vg = guildOK(deed.vg),
    t = int(deed.t, 0, 2 ^ 40), level = int(deed.level, 0, C.LEVEL_MAX), vl = int(deed.vl, 1, C.LEVEL_MAX),
    map = int(deed.map, 0, C.MAP_MAX), vk = int(deed.vk, 0, 99), fe = int(deed.fe, 0, 1), cr = int(deed.cr, 0, 2) }
  if not (d.guild and d.vg and d.t and d.level and d.vl and d.map and d.vk and d.fe and d.cr) then return nil, "broken" end
  return d
end

-- somebody else was heard (RealmNet: a message of any kind); one number in the data
function Realm.NoteHeard(at)
  local r = rd or Realm.Enabled() and saved()
  if r then r.heard = finite(at) and floor(at) or now() end
end
function Realm.LastHeard()
  local r = rd or saved()
  return r and r.heard or nil
end

local STRIKE = { broken = true, name = true, key = true, self = true }

local function hear(sender, deed, meta)
  local vk, full = Realm.SenderKey(sender)
  if not vk then return false, "sender" end
  if muted[vk] then return false, "muted" end
  local own = Util.True(meta.own)
  if (vk == myKey()) ~= own then return false, own and "sender" or "echo" end
  local at = finite(meta.now) and floor(meta.now) or now()
  if not own then Realm.NoteHeard(at) end
  setAnchor(at)
  if not own then
    if not levelOK(vk, meta.level, at) then return false, "level" end
    Realm.Listening(at)
  end
  local d, why = check(deed)
  if d and d.key == vk then d, why = nil, "self" end
  if not d then
    if STRIKE[why] and not own then strike(vk) end
    return false, why
  end
  -- he was of a higher level at the deed than he is now: impossible
  if not own and d.vl > sLevel[vk] % 1000 then muted[vk] = "level"; return false, "level" end
  if d.vl < C.MIN_VICTIM_LEVEL then return false, "young" end
  if d.t > at + C.CLOCK_SLACK then return false, "future" end
  if d.t <= at - WINDOW then return false, "old" end
  if not own and ownSide(d.key, (d.key:gsub("%-", " ", 1))) then return false, "side" end
  local day = dayOf(d.t)
  figures(d.key, at)   -- what ran out goes first (and into the history at its own time)
  local k = rd.killers[d.key]
  local v = k and k.victims[vk]
  if v then
    for i = 1, #v, 3 do
      if v[i] == d.t then return false, "known" end
      if dayOf(v[i]) == day then return false, "day" end
    end
    if #v >= 3 * C.MAX_DEEDS and d.t < v[1] then return false, "full" end
  end
  addSender(vk)
  if killersOn(vk, day) >= C.KILLERS_PER_VICTIM_DAY then return false, "killers" end
  local g = own and d.vg:lower() or guildOf(full, d.vg)   -- (the roster check may not find the player himself: names without surname)
  if k and not v then
    local n = 0
    for _ in pairs(k.victims) do n = n + 1 end
    if n >= C.MAX_VICTIMS then
      local out = surplus(k, vk, g, d.t)
      if out == vk then return false, "victims" end
      dropVictim(k, out)
    end
  end
  if not k then
    if nKillers >= C.MAX_KILLERS then evict(at) end
    k = { name = (d.key:gsub("%-", " ", 1)), level = d.level, lt = min(d.t, at), last = min(d.t, at), victims = {}, days = {}, seen = {} }
    rd.killers[d.key] = k
    nKillers = nKillers + 1
  end
  if not v then v = { g = g }; k.victims[vk] = v end
  -- oldest first; the oldest one gives way
  local pos = #v + 1
  while pos > 1 and v[pos - 3] > d.t do pos = pos - 3 end
  if pos > #v then
    v.g, v.l = g, d.level > 0 and d.level - d.vl or nil   -- guild and gap of the newest deed
    vote(k, "class", d.class, vk)
    vote(k, "guild", d.guild, vk)
  end
  table.insert(v, pos, d.map)
  table.insert(v, pos, Realm.Weight(d, 0))
  table.insert(v, pos, d.t)
  if #v > 3 * C.MAX_DEEDS then
    countKiller(vk, dayOf(v[1]), -1)
    table.remove(v, 1); table.remove(v, 1); table.remove(v, 1)
  end
  countKiller(vk, day, 1)
  if not own then addReport(vk) end
  k.days[day] = max(k.days[day] or 0, d.t)
  learn(k, d.t, at)
  -- (a time ahead of my clock counts as now: it must not make anybody the newest)
  k.last = max(k.last, min(d.t, at))
  if d.level > 0 and min(d.t, at) >= (k.lt or 0) then k.level, k.lt = d.level, min(d.t, at) end
  if not k.guid then agree(k, "guid", d.guid, vk) end
  local a = agg[d.key]
  if a then a.till = min(a.till, at) end
  figures(d.key, at)
  if dirty then announce() end
  return true
end

-- One statement "I was killed by X", from the channel or an own one (meta.own). sender = the name the server gives.
-- Returns true, or false and the reason (counted): off (also while the start runs), sender, muted, echo, level, broken,
-- name, key, self, side (the killer is of my own side), young (the victim's level), future, old, known (this very deed is here already), day, full, killers,
-- victims.
function Realm.Hear(sender, deed, meta)
  if not rd or not Realm.Enabled() then return false, "off" end
  local ok, why = hear(sender, deed, type(meta) == "table" and not IsSecret(meta) and meta or {})
  count(ok and "ok" or why)
  fireTiers()
  return ok, why
end

function Realm.Counters()
  local out = {}
  for k, n in pairs(counters) do out[k] = n end
  return out
end

---------------------------------------------------------------------------
-- Own deaths
---------------------------------------------------------------------------
-- my own kills of the last 14 days (killing blows, the rap sheet keeps the newest 60), and whether I had killed him in
-- the 24 hours before; without a rap sheet a figure that changes no weight
local function myKills(key, t)
  local Lg = ns.Ledger
  if not (Lg and Lg.Enabled and Lg.Enabled()) then return C.FEW_KILLS + 1, 0 end
  local n, fe = 0, 0
  for _, row in ipairs(Lg.Log()) do
    if finite(row.t) and row.t <= t then
      if row.t > t - WINDOW and not (type(row.f) == "string" and row.f:find("o", 1, true)) then n = n + 1 end
      if row.key == key and t - row.t <= C.FEUD_TIME then fe = 1 end
    end
  end
  return min(99, n), fe
end

-- 0 alone against him, 1 several, 2 a battle: from the players in the recap, the hostile players in sight and my group
local function crowd(journal)
  local T, Lg = ns.Tracker, ns.Ledger
  local foes = T and T.Recent and #T.Recent(C.CROWD_WINDOW) or 0
  local group = Lg and Lg.GroupSize and Num(Lg.GroupSize()) or 0
  local cand = journal.candidates
  local hitters = not IsSecret(cand) and type(cand) == "table" and #cand or 0
  if foes >= C.MASS_FOES or (foes >= C.MASS_FOES_GROUP and group >= C.MASS_GROUP) then return 2 end
  if foes >= C.CROWD_FOES or hitters >= C.CROWD_HITTERS then return 1 end
  return 0
end

-- The statement for an own death (DEATH_RECORDED: journal, key), or nil and the reason. Only a sure killing blow from the
-- death recap, in the open world, outside a duel, by a player of the other side known by full name and GUID. What was
-- entered by hand, a suspicion, an assist, an attack without a death: never. Writes nothing.
function Realm.OwnDeed(journal, key)
  if IsSecret(journal) or type(journal) ~= "table" then return nil, "journal" end
  key = Str(key)
  if not key or Str(journal.killerKey) ~= key then return nil, "killer" end
  if Str(journal.kind) ~= "pvp" or not Util.True(journal.sure) or Str(journal.source) ~= "recap" then return nil, "unsure" end
  if not Util.True(journal.counted) then return nil, "place" end
  local t = Num(journal.t)
  if not finite(t) then return nil, "time" end
  local e = ns.Store.Get(key)
  if type(e) ~= "table" or not Str(e.surname) or keyOfFull(Util.Display(e)) ~= key then return nil, "name" end
  if not guidOK(e.guid) then return nil, "guid" end
  local deed
  for _, x in ipairs(e.deaths) do if x.t == t then deed = x; break end end
  if not deed or deed.role ~= "kill" or deed.source ~= "recap" then return nil, "unsure" end
  local his = ns.Attribution and ns.Attribution.FactionOf(e)
  local mine = Str(Call(_G.UnitFactionGroup, "player"))
  if not his or not mine or his == mine then return nil, "faction" end
  local me = Str(journal.me)
  if not me or not keyOfFull(me) or keyOfFull(me) ~= myKey() then return nil, "me" end
  local vl = int(journal.myLevel, 1, C.LEVEL_MAX)
  if not vl then return nil, "level" end
  if vl < C.MIN_VICTIM_LEVEL then return nil, "young" end
  local class = Str(e.class)
  local vk, fe = myKills(key, t)
  return {
    key = key, name = Util.Display(e), guid = e.guid, class = CLASSES[class or ""] and class or nil,
    level = int(deed.theirLevel, 1, C.LEVEL_MAX) or int(e.level, 1, C.LEVEL_MAX) or 0, guild = guildOK(deed.guild) or "",
    t = floor(t) + (now() - time()), map = int(journal.mapID, 0, C.MAP_MAX) or 0, vl = vl,
    vg = guildOK(Str(Call(_G.GetGuildInfo, "player"))) or "", vk = vk, fe = fe, cr = crowd(journal), rp = 0,
  }
end

local function copyDeed(x, rp)
  return { key = x.key, name = x.name, guid = x.guid, class = x.class, level = x.level, guild = x.guild, t = x.t, map = x.map,
    vl = x.vl, vg = x.vg, vk = x.vk, fe = x.fe, cr = x.cr, rp = rp, sent = x.sent }
end

-- my own statements of the last 14 days, newest first: only those of the character that is logged in (he is the sender)
function Realm.OwnDeeds(at)
  local out, me = {}, myKey()
  if not rd or not me or not Realm.Enabled() then return out end
  at = finite(at) and at or now()
  for _, l in pairs(rd.own) do
    for _, x in ipairs(l) do if x.me == me and x.t > at - WINDOW and x.vl >= C.MIN_VICTIM_LEVEL then out[#out + 1] = copyDeed(x, 1) end end
  end
  table.sort(out, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
  return out
end

-- the channel sent the statement about `key` of the time t
function Realm.MarkSent(key, t, at)
  for _, x in ipairs(rd and rd.own[key] or {}) do if x.t == t then x.sent = finite(at) and at or now() end end
end

local function onDeath(journal, key)
  if not Realm.Enabled() then return end
  if job then lateDeaths[#lateDeaths + 1] = { journal, key }; return end
  if not rd then return end
  local d, why = Realm.OwnDeed(journal, key)
  if not d then count("own-" .. why); return end
  local me = myKey()
  local ok, reason = Realm.Hear(Util.PlayerFullName(), d, { own = true })
  -- the rules of the receivers hold for me too: a second death by him today goes nowhere
  if not ok then count("own-" .. reason); return end
  local x = copyDeed(d)
  x.me, x.sent, x.rp = me, nil, nil
  local l = rd.own[key] or {}
  rd.own[key] = l
  table.insert(l, 1, x)
  local from = now() - WINDOW
  for k, o in pairs(rd.own) do
    for i = #o, 1, -1 do if o[i].t <= from then table.remove(o, i) end end
    if #o == 0 then rd.own[k] = nil end
  end
  ns:Fire("REALM_OWN_DEED", copyDeed(d, 0))
end

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------
-- The tier of a player: 0 watched (or unknown), 1 wanted, 2 most wanted. With t: what this client knew at that time (a
-- deed heard later, with a time before t, changes nothing about it).
function Realm.Tier(key, t)
  key = Str(key)
  if not rd or not key or not Realm.Enabled() then return 0 end
  local a = figures(key, now())
  fireTiers()
  if t == nil then return a and a.tier or 0 end
  if not finite(t) then return 0 end
  local l, tier = rd.tiers[key], 0
  for i = 1, #(l or "") do if l[i].t <= t then tier = l[i].tier end end
  return tier
end

-- a witnessed revenge ("served"): his score sinks by a fifth, so his place within the tier does. The tier stays: it
-- hangs on heads alone, else two friends could wash a killer clean by killing him.
function Realm.Serve(key, t)
  key = Str(key)
  local k = rd and key and Realm.Enabled() and rd.killers[key]
  local at = now()
  t = t == nil and at or t
  if not k or not finite(t) or t > at + C.CLOCK_SLACK or t <= at - WINDOW then return false end
  local l = k.served or {}
  for i = 1, #l do if math.abs(l[i] - t) < C.SERVE_GAP then return false end end
  if #l >= C.SERVE_MAX then return false end
  l[#l + 1] = t
  k.served = l
  if agg[key] then agg[key].till = min(agg[key].till, at) end
  figures(key, at)
  fireTiers()
  if dirty then announce() end
  return true
end

function Realm.Hidden(key) return rd ~= nil and type(key) == "string" and rd.hidden[key] == true end
function Realm.Hide(key, on)
  key = Str(key)
  if not rd or not key then return false end
  if on then
    local n = 0
    for _ in pairs(rd.hidden) do n = n + 1 end
    if n >= C.MAX_HIDDEN and not rd.hidden[key] then return false end
  end
  rd.hidden[key] = on and true or nil
  announce()
  return true
end

local function mapsOf(k, from)
  local n, out = {}, {}
  for _, v in pairs(k.victims) do
    for i = 1, #v, 3 do
      local m = v[i + 2]
      if v[i] > from and m > 0 then
        if not n[m] then out[#out + 1] = m end
        n[m] = (n[m] or 0) + 1
      end
    end
  end
  table.sort(out, function(a, b) if n[a] ~= n[b] then return n[a] > n[b] end return a < b end)
  return out, n
end

-- the order: tier, then score, then the latest deed. Built only when asked and changed, never in combat (the last one
-- stays until the fight is over)
local function build(at)
  if inCombat() or (list and not dirty and at < listTill) then return end
  local keys, out, till = {}, {}, huge
  for key in pairs(rd.killers) do keys[#keys + 1] = key end
  for i = 1, #keys do
    local a = figures(keys[i], at)
    if a and a.tier > 0 then
      out[#out + 1] = { key = keys[i], a = a, last = rd.killers[keys[i]].last }
      till = min(till, a.till)
    end
  end
  table.sort(out, function(x, y)
    if x.a.tier ~= y.a.tier then return x.a.tier > y.a.tier end
    if x.a.score ~= y.a.score then return x.a.score > y.a.score end
    if x.last ~= y.last then return x.last > y.last end
    return x.key < y.key
  end)
  list, listed, listTill, dirty = out, {}, till, false
  for i = 1, #out do out[i].place = i; listed[out[i].key] = out[i] end
end

local function rowOf(key, a, place)
  local k = rd.killers[key]
  local e = ns.Store.Get(key)
  local maps = mapsOf(k, now() - WINDOW)
  for i = #maps, C.MAPS + 1, -1 do maps[i] = nil end
  -- guild: what this client saw itself (just now, else in the book), else what enough victims name
  local T = ns.Tracker
  local seen = T and T.Get and T.Get(key)
  local guild = seen and Str(seen.guild) or e and Str(e.guild) or guildOfKiller(k) or ""
  -- guid: the own book's, else the one two victims named alike; nil when nobody knows it
  return { key = key, name = k.name, guid = (e and guidOK(e.guid)) or k.guid, class = (e and Str(e.class)) or classOf(k), level = k.level, guild = guild,
    tier = a.tier, place = place, victims = a.victims, guilds = a.guilds, days = a.days, low = a.low, score = a.score,
    last = k.last, maps = maps, killedMe = e ~= nil and (tonumber(e.kills) or 0) > 0, hidden = rd.hidden[key] == true,
    served = a.served }
end

-- one row, only for wanted and most wanted players (place is missing only when no list was built before a fight)
function Realm.Get(key)
  if Realm.Tier(key) < 1 then return nil end
  build(now())
  fireTiers()
  local a = agg[key]
  if not a or a.tier < 1 then return nil end
  return rowOf(key, a, listed[key] and listed[key].place)
end

-- filter: zone = mapID (its whole zone), killedMe, bounty, minLevel, maxLevel, hidden = true (only the ones hidden for me; without it they
-- are left out)
function Realm.List(filter)
  local out = {}
  if not rd or not Realm.Enabled() then return out end
  filter = type(filter) == "table" and filter or {}
  build(now())
  fireTiers()
  local from = now() - WINDOW
  local B = ns.RealmBounty
  -- a deed in a cave or a part of a zone belongs to the zone (without the client's word: the same map only)
  local zones, up = {}, ns.Call and ns.Call.ZoneMap
  local function zoneOf(m)
    if not up then return m end
    if not zones[m] then zones[m] = up(m) end
    return zones[m]
  end
  for i = 1, #(list or "") do
    local x = list[i]
    local k = rd.killers[x.key]
    if k and x.a.tier > 0 and (rd.hidden[x.key] == true) == (filter.hidden == true) then
      local e = ns.Store.Get(x.key)
      local fits = true
      if filter.killedMe and not (e and (tonumber(e.kills) or 0) > 0) then fits = false end
      if fits and filter.minLevel and k.level < filter.minLevel then fits = false end
      if fits and filter.maxLevel and (k.level > filter.maxLevel or k.level == 0) then fits = false end
      if fits and filter.bounty and not (B and B.Has and Util.True(Call(B.Has, x.key))) then fits = false end
      if fits and filter.zone then
        local _, n = mapsOf(k, from)
        fits = n[filter.zone] ~= nil
        if not fits then
          for m in pairs(n) do if zoneOf(m) == zoneOf(filter.zone) then fits = true; break end end
        end
      end
      if fits then
        out[#out + 1] = rowOf(x.key, x.a, x.place)
        if #out >= C.MAX_ROWS then break end
      end
    end
  end
  return out
end

-- wanted, most wanted (hidden ones count: hiding is a matter of the view)
function Realm.Count()
  if not rd or not Realm.Enabled() then return 0, 0 end
  build(now())
  fireTiers()
  local one, two = 0, 0
  for i = 1, #(list or "") do
    if list[i].a.tier == 2 then two = two + 1 elseif list[i].a.tier == 1 then one = one + 1 end
  end
  return one, two
end

-- senders = the others whose statements were taken (of the last 14 days, and of this session)
function Realm.Stats()
  return { senders = nReports, last = Realm.LastHeard(), state = state(), starting = job ~= nil }
end

-- the sentence under a name: language key, victims, guilds, days
function Realm.Why(row)
  if type(row) ~= "table" then return nil end
  return (row.low or 0) * 2 > row.victims and "REALM_WHY_LOW" or "REALM_WHY", row.victims, row.guilds, row.days
end

---------------------------------------------------------------------------
-- Start and repair
---------------------------------------------------------------------------
local function sub(t, k) if type(t[k]) ~= "table" then t[k] = {} end return t[k] end

local function cleanVictim(v, at)
  if type(v) ~= "table" then return false end
  local g = guildOK(v.g)
  if not g or (v.l ~= nil and not int(v.l, -C.LEVEL_MAX, C.LEVEL_MAX)) then return false end
  local n, prev = #v, 0
  if n < 3 or n % 3 ~= 0 or n > 3 * C.MAX_DEEDS then return false end
  for i = 1, n, 3 do
    local t, w = v[i], v[i + 1]
    if not int(t, prev, at + C.CLOCK_SLACK) or not finite(w) or w < C.W_MIN or w > C.W_MAX or not int(v[i + 2], 0, C.MAP_MAX) then
      return false
    end
    prev = t
  end
  for f in pairs(v) do if f ~= "g" and f ~= "l" and not int(f, 1, n) then v[f] = nil end end
  return true
end

local function cleanKiller(key, k, at)
  if type(key) ~= "string" or type(k) ~= "table" or keyOfFull(k.name) ~= key or type(k.victims) ~= "table" then return false end
  if k.class ~= nil and not (type(k.class) == "string" and CLASSES[k.class]) then k.class = nil end
  k.level = int(k.level, 0, C.LEVEL_MAX) or 0
  if k.guild ~= nil then k.guild = guildOK(k.guild) end
  if k.guild == "" then k.guild = nil end
  if k.guid ~= nil then k.guid = guidOK(k.guid) end
  k.p = nil   -- half-known values start again
  local n, last, days = 0, 0, {}
  for vk, v in pairs(k.victims) do
    if type(vk) ~= "string" or n >= C.MAX_VICTIMS or not cleanVictim(v, at) then k.victims[vk] = nil
    else
      n = n + 1
      for i = 1, #v, 3 do
        local d = dayOf(v[i])
        days[d] = max(days[d] or 0, v[i])
        last = max(last, v[i])
      end
    end
  end
  if n == 0 then return false end
  local q = type(k.q) == "table" and k.q or {}
  k.q = nil
  for _, f in ipairs({ "guild", "class" }) do
    for vk, w in pairs(type(q[f]) == "table" and q[f] or {}) do
      if k.victims[vk] and (w == "" or (f == "guild" and guildOK(w)) or (f == "class" and type(w) == "string" and CLASSES[w])) then
        k.q = k.q or {}
        k.q[f] = k.q[f] or {}
        k.q[f][vk] = w
      end
    end
  end
  -- days of victims that had to make room are kept, when they can be true
  if type(k.days) == "table" then
    for d, t in pairs(k.days) do
      if int(t, 1, at + C.CLOCK_SLACK) and dayOf(t) == d and not days[d] and t > at - 2 * WINDOW then days[d] = t end
    end
  end
  k.days, k.last = days, min(last, at)
  -- the newest C.T2.days of them; a table without them takes the days of the deeds
  local seen, order = {}, {}
  for d, t in pairs(type(k.seen) == "table" and k.seen or days) do
    if int(t, 1, at + C.CLOCK_SLACK) and dayOf(t) == d then order[#order + 1] = t; seen[t] = d end
  end
  table.sort(order)
  k.seen = {}
  for i = max(1, #order - SEEN_MAX + 1), #order do k.seen[seen[order[i]]] = order[i] end
  k.lt = int(k.lt, 0, k.last) or k.last
  if k.served ~= nil then
    local s = {}
    if type(k.served) == "table" then
      for _, t in ipairs(k.served) do if #s < C.SERVE_MAX and int(t, 1, at + C.CLOCK_SLACK) then s[#s + 1] = t end end
    end
    k.served = #s > 0 and s or nil
  end
  return true
end

local function cleanTiers(l, at)
  if type(l) ~= "table" or #l == 0 or #l > C.TIER_LOG then return false end
  local prev = 0
  for i = 1, #l do
    local x = l[i]
    if type(x) ~= "table" or not int(x.t, prev, at + C.CLOCK_SLACK) or not int(x.tier, 0, 2) then return false end
    prev = x.t
  end
  return l[#l].tier > 0 or prev > at - WINDOW
end

local function cleanHead(r, at)
  r.v = 1
  if r.beta ~= true then r.beta = nil end
  if type(r.join) ~= "boolean" then r.join = nil end
  if r.joinT ~= nil and not finite(r.joinT) then r.joinT = nil end
  r.heard = int(r.heard, at - WINDOW + 1, at + C.CLOCK_SLACK)
  local tiers, own, hidden = sub(r, "tiers"), sub(r, "own"), sub(r, "hidden")
  sub(r, "killers")
  for d, v in pairs(sub(r, "listened")) do
    if v ~= true or not int(d, dayOf(at) - 2 * C.NEWCOMER_DAYS, dayOf(at)) then r.listened[d] = nil end
  end
  for key, l in pairs(tiers) do if type(key) ~= "string" or not cleanTiers(l, at) then tiers[key] = nil end end
  for key, l in pairs(own) do
    if type(key) ~= "string" or type(l) ~= "table" then own[key] = nil
    else
      for i = #l, 1, -1 do
        local x = l[i]
        local d = type(x) == "table" and check(x)
        if not d or d.key ~= key or type(x.me) ~= "string" or d.t <= at - WINDOW or d.t > at + C.CLOCK_SLACK then
          table.remove(l, i)
        elseif x.sent ~= nil and not finite(x.sent) then x.sent = nil end
      end
      if #l == 0 then own[key] = nil end
    end
  end
  local n = 0
  for key, v in pairs(hidden) do
    n = n + 1
    if type(key) ~= "string" or v ~= true or n > C.MAX_HIDDEN then hidden[key] = nil end
  end
end
-- one killer; deeds that ran out while the player was away take the tier down at the time they ran out
local function cleanOne(r, key, at)
  local k = r.killers[key]
  if not cleanKiller(key, k, at) then r.killers[key] = nil; return nil end
  replay(r, key, k, at)
  if expire(k, at) then r.killers[key] = nil; return nil end
  return k
end
local function cleanTail(r, at)
  for key, l in pairs(r.tiers) do
    if l[#l].tier > 0 and not r.killers[key] then noteTier(r, key, 0, at) end
  end
end

-- repairs the table in place: broken, too old and too many entries go
function Realm.Sanitize(r, at)
  cleanHead(r, at)
  for key in pairs(r.killers) do cleanOne(r, key, at) end
  cleanTail(r, at)
  return r
end

-- The start. A full table takes far more than a frame to look through, so it goes in pieces of C.START_STEP killers, one
-- per frame; until the last one the realm part knows nobody, and an own death waits. atOnce = true: all in one go.
local waitStart = {}
-- fn runs once the start is through (at once when it is not running), in a frame of its own: the other parts of the
-- realm part begin their pieces after the last one of the list
function Realm.WhenStarted(fn)
  if job then waitStart[#waitStart + 1] = fn else fn() end
end
function Realm.Init(d, atOnce)
  resetRuntime()
  rd, job = nil, nil
  local r = type(d) == "table" and d.realm
  if type(r) ~= "table" or not sided(r) or not Realm.Enabled() then return end
  local at = now()
  cleanHead(r, at)
  setAnchor(at)
  local keys, ready = {}, {}
  for key in pairs(r.killers) do keys[#keys + 1] = key end
  local mineToo = { [myKey() or ""] = true }   -- my characters: their statements are no reports of others
  for _, l in pairs(r.own) do for _, x in ipairs(l) do mineToo[x.me] = true end end
  local me, i = {}, 0
  job = me
  local After = _G.C_Timer and _G.C_Timer.After
  local function step()
    if job ~= me then return end   -- another start or the switch came in between
    for _ = 1, atOnce and #keys or C.START_STEP do
      i = i + 1
      local key = keys[i]
      if key == nil then break end
      local k = cleanOne(r, key, at)
      if k then
        nKillers = nKillers + 1
        for vk, v in pairs(k.victims) do
          addSender(vk)
          if not mineToo[vk] then addReport(vk) end
          for j = 1, #v, 3 do countKiller(vk, dayOf(v[j]), 1) end
        end
        ready[key] = compute(k, at)
      end
    end
    if i < #keys then
      if After then return After(0, step) end
      return step()
    end
    job = nil
    cleanTail(r, at)
    rd, agg = r, ready
    for _ in pairs(r.tiers) do nTiers = nTiers + 1 end
    for key, a in pairs(ready) do noteTier(r, key, a.tier, at) end
    local mine = myKey()
    for key in pairs(ready) do if sDays[key] or key == mine then dropKiller(key, at) end end   -- (of my own side, see hear)
    if nKillers > C.MAX_KILLERS then evict(at) end
    pendingTier = {}   -- no change of tier is reported at the start
    local late = lateDeaths
    lateDeaths = {}
    for n = 1, #late do onDeath(late[n][1], late[n][2]) end
    if next(r.killers) then announce() end
    local list_ = waitStart
    waitStart = {}
    for n = 1, #list_ do
      -- (not in the frame of the announcement)
      if After and not atOnce then After(0, function() After(0, list_[n]) end) else list_[n]() end
    end
  end
  step()
end

local asks = 0
start = function()
  -- the client did not name the side yet: ask again, a dozen times
  if noSide and Realm.Available() and asks < 12 and _G.C_Timer and _G.C_Timer.After then
    asks = asks + 1
    _G.C_Timer.After(5, function()
      local r = noSide and saved()
      if r and sided(r) then start(); ns:Fire("REALM_STATE", state()) elseif r then start() end
    end)
  end
  if not Realm.Enabled() then rd, job = nil, nil; return end
  if not started then
    started = true
    ns:On("DEATH_RECORDED", onDeath)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
      if afterFight then afterFight = false; announce() end
    end)
  end
  if not rd and not job then Realm.Init(ns.Store.DB()) end
end

ns:On("READY", function()
  rd, job = nil, nil
  local r = saved()
  if r then sided(r) end   -- (also while switched off: own debts are read from it)
  start()
end)
