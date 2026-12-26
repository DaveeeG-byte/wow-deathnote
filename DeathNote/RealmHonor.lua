-- DeathNote - RealmHonor.lua (Most Wanted, the board of the avengers)
-- Who took down wanted players in my reach. Everybody speaks only for himself and every client works out the board by
-- itself. Data, rules and messages only: no screen (RealmUI.lua), no text.
--
-- Messages (RealmNet.Register, all fields are texts without free words):
--   A  "I killed X"               name, time, map, class, rank tier (0 = none), rank path ("-" = none)
--   W  "I saw how Y killed X"     name of X, name of Y, time, map
--   T  "thank you for X"          name of the avenger, name of X, time (one click; a whisper to the avenger)
-- A goes out after an own killing blow of the rap sheet (OWN_KILL, never a mate's one, never the honour line's guess;
-- with the rap sheet switched off after the PARTY_KILL itself),
-- W after GROUP_KILL (a mate's killing blow I proved to have taken part in), both only on somebody who was wanted here.
--
-- What counts is decided on receipt: X was wanted for the RECEIVER at the time of the kill, and somebody else stands
-- behind it: a witness, or the poster of a paid bounty (REALM_CLAIM_SETTLED). Without one a kill stays "open": the
-- avenger sees it himself, the board never shows it. The same target counts once a day for an avenger; every further
-- confirmation by the same person within C.HALF_DAYS is worth half.
--
-- Events (ns:Fire): REALM_HONOR_CHANGED() (at most once per Realm.C.LIST_GAP seconds, never in combat),
-- REALM_HONOR_CATCH(info) (a kill was confirmed: { avenger, by, key, t, tier, mine, fresh = it is news: my own
-- kill within C.FRESH_MINE, somebody else's only soon after it }), REALM_THANKS(info)
-- (somebody thanked me: { from, by, key, t }).
--
-- Data (DeathNoteDB.realm.honor, account-wide, language-neutral; an older version leaves it alone):
--   av[avenger] = { class, tier, path, last, op, on, om, od,   (o*: points, catches, most wanted, paid ones, settled)
--                   c = { { k = <target>, t, m = <map>, g = <1|2: his tier>, w = { [person] = 1 witness | 2 poster },
--                           sv = <counted as served>, v = <points, settled> }, ... } }  oldest first
--   loose       = { { k, s = <shooter>, p = <person>, h = 1|2, t }, ... }  confirmations without the avenger's own word
--   own         = { { kind = "A"|"W", k, s = <shooter, W only>, t, m, me, sent }, ... }  what I said (all own chars)
--   got, said   = { { p = <person>, k, t, at, me }, ... }  thanks to me, thanks by me
--                  (wait = true: still on its way out; not kept over a /reload, which empties the queue. late = true:
--                  he was not there; tried again: tl = last time, n = how often)

local ADDON, ns = ...
local Util = ns.Util
local Realm = ns.Realm
if type(Realm) ~= "table" then return end
local Call, IsSecret, Str, Num = Util.Call, Util.IsSecret, Util.Str, Util.Num

local Honor = {}
ns.RealmHonor = Honor

local C = Realm.C.HONOR
Honor.C = C

local DAY = 86400
local floor, max, min, abs, huge = math.floor, math.max, math.min, math.abs, math.huge
local PATHS = { r = true, e = true, j = true, s = true }
local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true, MAGE = true,
  WARLOCK = true, DRUID = true, DEATHKNIGHT = true, MONK = true, DEMONHUNTER = true, EVOKER = true }

local function finite(v) return type(v) == "number" and not IsSecret(v) and v == v and v > -huge and v < huge end
local function int(v, lo, hi)
  if not finite(v) or v < lo or v > hi or v ~= floor(v) then return nil end
  return v
end
local now = Realm.Now   -- one clock for the whole realm part
local dayOf = Realm.DayOf
local function weekOf(t) return floor((dayOf(t) + 3) / 7) end   -- the calendar week, from Monday 04:00 UTC
Honor.WeekOf = weekOf

-- a full name as a text field -> key; nil when it is anything else (a realm behind it, too)
local function keyOf(name)
  local key, full = Realm.SenderKey(name)
  if not key or full ~= name then return nil end
  return key
end
local function nameOf(key) return (key:gsub("%-", " ", 1)) end
local sound = {}   -- keys looked at while the table is repaired (the same few hundred names come thousands of times)
local function isKey(key)
  if type(key) ~= "string" or IsSecret(key) then return false end
  local x = sound[key]
  if x == nil then x = keyOf(nameOf(key)) == key; sound[key] = x end
  return x
end
-- a key or a full name -> key
local function anyKey(v)
  v = Str(v)
  if not v then return nil end
  if v:find(" ", 1, true) then return (Realm.SenderKey(v)) end
  return keyOf(nameOf(v)) == v and v or nil
end
local function myName() return Str(Util.PlayerFullName()) end
local function myKey() local n = myName(); return n and keyOf(n) or nil end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local hd                  -- DeathNoteDB.realm.honor while the realm part runs
local job                 -- the start is still looking through the avengers (Honor.Init)
local started, wired, lettered = false, false, false
local sums = {}           -- avenger -> figures (sumOf), valid while now < till
local lists, listTill = {}, 0   -- the built board per span
local first               -- { avenger, claim } of the first confirmed kill of this calendar week
local saw, thanked = {}, {}     -- { day, n = { person -> number } }: W and T of today (this session)
local strikes, counters = {}, {}
local waiting, afterFight, lastFire = false, false, nil

local function count(what) counters[what] = (counters[what] or 0) + 1 end
function Honor.Counters()
  local out = {}
  for k, n in pairs(counters) do out[k] = n end
  return out
end

local function ready() return hd ~= nil and Realm.Enabled() and not Realm.Stats().starting end
local function inCombat() return Util.True(Call(_G.InCombatLockdown)) end

local function fire()
  waiting = false
  if not hd or not Realm.Enabled() then return end
  if inCombat() then afterFight = true; return end
  lastFire = Num(Call(_G.GetTime)) or 0
  ns:Fire("REALM_HONOR_CHANGED")
end
local function changed(ak)
  if ak then sums[ak] = nil end
  listTill = 0
  if waiting or afterFight then return end
  local After = _G.C_Timer and _G.C_Timer.After
  if not After then return fire() end
  waiting = true
  local gap, gt = Realm.C.LIST_GAP, Num(Call(_G.GetTime)) or 0
  After(lastFire and max(0, min(gap, lastFire + gap - gt)) or 0, fire)
end

-- one more of a person's messages today; false when he had his share
local function within(tab, person, day, most)
  if tab.day ~= day then tab.day, tab.n = day, {} end
  local n = tab.n[person] or 0
  if n >= most then return false end
  tab.n[person] = n + 1
  return true
end

---------------------------------------------------------------------------
-- Points
---------------------------------------------------------------------------
-- the points of every kill of an avenger, by its place in the list: a number, or false for one that does not count
-- (nobody confirmed it, or another one on the same target that day does)
local function values(av)
  local out, uses, hit = {}, {}, {}
  for i, c in ipairs(av.c) do
    local id = c.k .. dayOf(c.t)
    out[i] = false
    if next(c.w) and not hit[id] then
      hit[id] = true
      local least
      for p in pairs(c.w) do
        local l, n = uses[p] or {}, 0
        uses[p] = l
        for j = 1, #l do if l[j] > c.t - C.HALF_DAYS * DAY then n = n + 1 end end
        l[#l + 1] = c.t
        least = min(least or n, n)
      end
      out[i] = c.v or C.POINTS[c.g] * C.HALF ^ least
    end
  end
  return out
end
Honor.Values = values   -- for tests

local function close(av, c, v)
  if c.v or not v then return end
  c.v = v
  av.op, av.on = (av.op or 0) + v, (av.on or 0) + 1
  if c.g == 2 then av.om = (av.om or 0) + 1 end
  for _, how in pairs(c.w) do if how == 2 then av.od = (av.od or 0) + 1; break end end
end
-- what is old enough stands for good, what is older goes; true while anything of the avenger is left
local function settle(av, at)
  local c1 = av.c[1]
  if c1 and c1.t <= at - C.SETTLE_DAYS * DAY then
    local v = values(av)
    for i = #av.c, 1, -1 do
      local c = av.c[i]
      if c.t <= at - C.SETTLE_DAYS * DAY then
        close(av, c, v[i])
        if not c.v or c.t <= at - C.KEEP_DAYS * DAY then table.remove(av.c, i) end
      end
    end
  end
  return #av.c > 0 or ((av.on or 0) > 0 and av.last > at - C.ALL_DAYS * DAY)
end

local function newSum(p, n, m, d) return { points = p or 0, catches = n or 0, most = m or 0, paid = d or 0, targets = {}, nt = 0 } end
local function add(s, c, v)
  s.points, s.catches = s.points + v, s.catches + 1
  if c.g == 2 then s.most = s.most + 1 end
  for _, how in pairs(c.w) do if how == 2 then s.paid = s.paid + 1; break end end
  if not s.targets[c.k] then s.targets[c.k] = true; s.nt = s.nt + 1 end
end

-- { week, all, open, first (his first confirmed kill of this calendar week), till }
local function sumOf(ak, at, av)   -- av: only while the start runs (hd is not there yet)
  local x = sums[ak]
  if x and at < x.till then return x end
  av = av or hd.av[ak]
  if not av then return nil end
  if not settle(av, at) then hd.av[ak], sums[ak] = nil, nil; return nil end
  local v = values(av)
  x = { week = newSum(), all = newSum(av.op, av.on, av.om, av.od), open = 0, till = av.last + C.ALL_DAYS * DAY }
  local w = weekOf(at)
  for i, c in ipairs(av.c) do
    if v[i] then
      if not c.v then add(x.all, c, v[i]) end
      if c.t > at - C.WEEK_DAYS * DAY then add(x.week, c, v[i]); x.till = min(x.till, c.t + C.WEEK_DAYS * DAY) end
      if not x.first and weekOf(c.t) == w then x.first = c end
    elseif not next(c.w) then x.open = x.open + 1 end
    x.till = min(x.till, c.t + (c.v and C.KEEP_DAYS or C.SETTLE_DAYS) * DAY)
  end
  x.till = min(x.till, ((w + 1) * 7 - 3) * DAY + Realm.C.DAY_SHIFT)
  sums[ak] = x
  return x
end

---------------------------------------------------------------------------
-- Room
---------------------------------------------------------------------------
-- full: those nobody ever confirmed go first, then the fewest points, then the longest silence
local function makeRoom(at, keep)   -- keep: my own char
  local n, all = 0, {}
  for _ in pairs(hd.av) do n = n + 1 end
  if n < C.MAX_AVENGERS then return end
  for ak in pairs(hd.av) do
    local s = sumOf(ak, at)
    if s and ak ~= keep then all[#all + 1] = { ak, s.all.points, hd.av[ak].last } end
  end
  table.sort(all, function(a, b)
    if a[2] ~= b[2] then return a[2] < b[2] end
    if a[3] ~= b[3] then return a[3] < b[3] end
    return a[1] < b[1]
  end)
  for i = 1, #all - C.MAX_AVENGERS + C.EVICT do hd.av[all[i][1]], sums[all[i][1]] = nil, nil end
end

local function addLoose(x)
  local l = hd.loose
  if #l >= C.MAX_LOOSE then
    -- whoever filled it with the most loses his oldest one
    local n, big = {}, 0
    for i = 1, #l do n[l[i].p] = (n[l[i].p] or 0) + 1; big = max(big, n[l[i].p]) end
    for i = 1, #l do if n[l[i].p] == big then table.remove(l, i); break end end
  end
  l[#l + 1] = x
end

---------------------------------------------------------------------------
-- A kill gets a confirmation
---------------------------------------------------------------------------
local function indexOf(av, c) for i = 1, #av.c do if av.c[i] == c then return i end end end

-- after a change of c.w: the first time a kill of that day on that target counts, his place on the list sinks and it is
-- told
local function confirmed(ak, av, c, at)
  local v = values(av)
  if not v[indexOf(av, c)] then return end
  for _, o in ipairs(av.c) do if o.sv and o.k == c.k and dayOf(o.t) == dayOf(c.t) then return end end
  c.sv = true
  Realm.Serve(c.k, c.t)
  local mine = ak == myKey()
  count("caught")
  -- fresh: my own kill counts from now on, and I learn it now. A letter with the gold takes an hour, so mine has longer
  -- (C.FRESH_MINE), but a kill of days ago is no news. This place is passed once per kill (c.sv)
  ns:Fire("REALM_HONOR_CATCH", { avenger = ak, by = nameOf(ak), key = c.k, t = c.t, tier = c.g, mine = mine,
    fresh = at - c.t <= (mine and C.FRESH_MINE or C.FRESH) })
  -- my own killer: the interface for other addons hears of it (API.lua, source "realm"), in the clock of the book
  local e = not mine and ns.Store.Get(c.k)
  if e and finite(e.kills) and e.kills > 0 then
    ns:Fire("AVENGED_HEARD", c.k, nameOf(ak), c.t - (now() - time()), "realm")
  end
end

local function nearest(av, key, t)
  local best
  for _, c in ipairs(av and av.c or {}) do
    if c.k == key and abs(c.t - t) <= C.SAME and (not best or abs(c.t - t) < abs(best.t - t)) then best = c end
  end
  return best
end

-- somebody stands behind shooter's kill: how = 1 a witness, 2 the poster who paid
local function confirm(key, sk, person, how, t, at)
  local av = hd.av[sk]
  local c = nearest(av, key, t)
  if c then
    if c.v then return false, "old" end
    if c.w[person] and c.w[person] >= how then return false, "known" end
    if not c.w[person] then
      local n = 0
      for _ in pairs(c.w) do n = n + 1 end
      if n >= C.WITNESSES then return false, "full" end
    end
    c.w[person] = how
    changed(sk)
    confirmed(sk, av, c, at)
    return true
  end
  for _, x in ipairs(hd.loose) do
    if x.k == key and x.s == sk and x.p == person and abs(x.t - t) <= C.SAME then
      if x.h >= how then return false, "known" end
      x.h = how
      return true
    end
  end
  addLoose({ k = key, s = sk, p = person, h = how, t = t })
  return true
end

---------------------------------------------------------------------------
-- Hearing: every rule is checked here, for the own statements too
---------------------------------------------------------------------------
local function timeOf(t, at, days)
  t = int(t, 1, 2 ^ 40)
  if not t then return nil, "broken" end
  if t > at + Realm.C.CLOCK_SLACK then return nil, "future" end
  if t <= at - days * DAY then return nil, "old" end
  return t
end

local hearing = {}

function hearing.A(who, d, at)
  local key = keyOf(Str(d.name))
  local map, tier = int(d.map, 0, Realm.C.MAP_MAX), int(d.rank, 0, 10)
  local class, path = Str(d.class), Str(d.path)
  if not key then return false, "name" end
  if not map or not tier or (class and not CLASSES[class]) or (path and not PATHS[path]) then return false, "broken" end
  if key == who then return false, "self" end
  local t, why = timeOf(d.t, at, C.HEAR_DAYS)
  if not t then return false, why end
  local g = Realm.Tier(key, t)
  if g < 1 then return false, "tier" end
  local av = hd.av[who]
  if av and not settle(av, at) then hd.av[who], sums[who], av = nil, nil, nil end
  local n, same = 0, 0
  for _, c in ipairs(av and av.c or {}) do
    if c.k == key and abs(c.t - t) <= C.SAME then
      -- said again: only his rank may be newer
      av.class, av.tier, av.path = class or av.class, tier > 0 and tier or nil, tier > 0 and path or nil
      return false, "known"
    end
    if dayOf(c.t) == dayOf(t) then
      n = n + 1
      if c.k == key then same = same + 1 end
    end
  end
  if same >= C.SAME_TARGET then return false, "day" end
  if n >= C.CLAIMS_PER_DAY then return false, "flood" end
  if not av then
    makeRoom(at, myKey())
    av = { c = {}, last = t }
    hd.av[who] = av
  end
  if #av.c >= C.MAX_CLAIMS then
    close(av, av.c[1], values(av)[1])   -- the oldest one stands from now on
    table.remove(av.c, 1)
  end
  av.class, av.tier, av.path = class, tier > 0 and tier or nil, tier > 0 and path or nil
  av.last = max(av.last, t)
  local c = { k = key, t = t, m = map, g = g, w = {} }
  local pos = #av.c + 1
  while pos > 1 and av.c[pos - 1].t > t do pos = pos - 1 end
  table.insert(av.c, pos, c)
  local kept = 0
  for i = #hd.loose, 1, -1 do
    local x = hd.loose[i]
    if x.k == key and x.s == who and abs(x.t - t) <= C.SAME then
      if kept < C.WITNESSES then c.w[x.p] = max(x.h, c.w[x.p] or 0); kept = kept + 1 end
      table.remove(hd.loose, i)
    end
  end
  changed(who)
  if kept > 0 then confirmed(who, av, c, at) end
  return true
end

function hearing.W(who, d, at)
  local key, sk = keyOf(Str(d.name)), keyOf(Str(d.by))
  if not key or not sk then return false, "name" end
  if not int(d.map, 0, Realm.C.MAP_MAX) then return false, "broken" end
  if sk == who or key == who or key == sk then return false, "self" end
  local t, why = timeOf(d.t, at, C.HEAR_DAYS)
  if not t then return false, why end
  if Realm.Tier(key, t) < 1 then return false, "tier" end
  if not within(saw, who, dayOf(at), C.WITNESS_PER_DAY) then return false, "flood" end
  return confirm(key, sk, who, 1, t, at)
end

function hearing.T(who, d, at, own)
  if own then return false, "echo" end
  local to, key = keyOf(Str(d.to)), keyOf(Str(d.name))
  if not to or not key then return false, "name" end
  local me = myKey()
  if to ~= me then return false, "notme" end
  local t, why = timeOf(d.t, at, C.THANKS_DAYS)
  if not t then return false, why end
  if not within(thanked, who, dayOf(at), C.THANKS_PER_DAY) then return false, "flood" end
  local c = nearest(hd.av[me], key, t)
  if not c then return false, "claim" end
  local n = 0
  for _, x in ipairs(hd.got) do
    if x.me == me and x.k == key and x.t == c.t then
      if x.p == who then return false, "known" end
      n = n + 1
    end
  end
  if n >= C.THANKS_PER_CATCH then return false, "full" end
  table.insert(hd.got, 1, { p = who, k = key, t = c.t, at = at, me = me })
  while #hd.got > C.MAX_THANKS do table.remove(hd.got) end
  ns:Fire("REALM_THANKS", { from = who, by = nameOf(who), key = key, t = c.t })
  changed()
  return true
end

local STRIKE = { broken = true, name = true, self = true }

local function hear(kind, sender, d, meta)
  local who = Realm.SenderKey(sender)
  if not who then return false, "sender" end
  if Realm.Muted(sender) then return false, "muted" end
  local own = Util.True(meta.own)
  if (who == myKey()) ~= own then return false, own and "sender" or "echo" end
  if not own and not Realm.LevelOK(sender, meta.level, meta.now) then return false, "level" end
  local ok, why
  if IsSecret(d) or type(d) ~= "table" then ok, why = false, "broken"
  else ok, why = hearing[kind](who, d, finite(meta.now) and floor(meta.now) or now(), own) end
  if not ok and STRIKE[why] and not own then
    strikes[who] = (strikes[who] or 0) + 1
    if strikes[who] >= Realm.C.STRIKES then strikes[who] = nil; Realm.Mute(sender, "broken") end
  end
  return ok, why
end

-- One message (kind "A", "W", "T") from the channel, or an own one (meta.own). sender = the name the server gives.
-- Returns true, or false and the reason (counted as "<kind>-<reason>"): off, sender, muted, echo, level, name, broken,
-- self, future, old, tier (not wanted here at that time), known, day, flood, full, notme, claim (T: no such kill).
function Honor.Hear(kind, sender, d, meta)
  if not hearing[kind] or not ready() then return false, "off" end
  local ok, why = hear(kind, sender, d, type(meta) == "table" and not IsSecret(meta) and meta or {})
  count(kind .. "-" .. (ok and "ok" or why))
  return ok, why
end

-- A settled bounty: x = { key, shooter, owner, t (time of the kill), confirmed = true }. It counts only when both sides
-- said so (the poster's receipt and the shooter's word that the gold came): the shooter alone could confirm himself.
local function onSettled(x)
  if not ready() or IsSecret(x) or type(x) ~= "table" or not Util.True(x.confirmed) then return end
  local key, sk, owner = anyKey(x.key), anyKey(x.shooter), anyKey(x.owner)
  local at = now()
  local t = timeOf(x.t, at, C.SETTLE_DAYS)
  if not (key and sk and owner and t) or owner == sk or key == sk or key == owner then return end
  if Realm.Tier(key, t) < 1 then return end
  local ok, why = confirm(key, sk, owner, 2, t, at)
  count("paid-" .. (ok and "ok" or why))
end

---------------------------------------------------------------------------
-- The wire
---------------------------------------------------------------------------
-- a text of digits only ("0x10", " 5", "1e9" are none)
local function digits(s, most)
  s = Str(s)
  return s and #s <= (most or 10) and s:find("^%d+$") and tonumber(s) or nil
end
local function num(v) return int(v, 0, 2 ^ 40) and ("%d"):format(v) or nil end
local function fields(...)
  local out = { ... }
  for i = 1, select("#", ...) do if type(out[i]) ~= "string" then return nil end end
  return out
end
local encode, decode = {}, {}
function encode.A(d) return fields(d.name, num(d.t), num(d.map), d.class or "-", num(d.rank), d.path or "-") end
function decode.A(f)
  return { name = Str(f[1]), t = digits(f[2]), map = digits(f[3], 5), class = Str(f[4]) ~= "-" and Str(f[4]) or nil,
    rank = digits(f[5], 2), path = Str(f[6]) ~= "-" and Str(f[6]) or nil }
end
function encode.W(d) return fields(d.name, d.by, num(d.t), num(d.map)) end
function decode.W(f) return { name = Str(f[1]), by = Str(f[2]), t = digits(f[3]), map = digits(f[4], 5) } end
function encode.T(d) return fields(d.to, d.name, num(d.t)) end
function decode.T(f) return { to = Str(f[1]), name = Str(f[2]), t = digits(f[3]) } end
Honor.Encode, Honor.Decode = encode, decode   -- for tests

local function wire()
  local N = ns.RealmNet
  if wired or not (N and N.Register) then return end
  wired = true
  for _, kind in ipairs({ "A", "W", "T" }) do
    local T = kind == "T"
    N.Register(kind, {
      encode = encode[kind],
      decode = function(f) if IsSecret(f) or type(f) ~= "table" then return nil end return decode[kind](f) end,
      handle = function(sender, d, meta) Honor.Hear(kind, sender, d, meta) end,
      perMinute = T and C.THANKS_PER_MIN or C.PER_MIN, perHour = T and C.THANKS_PER_HOUR or C.PER_HOUR, whisper = T,
    })
  end
end

-- what I say about myself: my rank as the ranking with guild and friends shares it (its switch holds here too)
local function card()
  local Rk = ns.Ranking
  local c = Rk and Rk.Card and Rk.Card()
  if type(c) ~= "table" then return 0, nil end
  return int(c.tier, 1, 10) or 0, PATHS[c.path or ""] and c.path or nil
end
local function myClass()
  local _, class = Call(_G.UnitClass, "player")
  class = Str(class)
  return class and CLASSES[class] and class or nil
end

local function wording(x)
  if x.kind == "W" then return { name = nameOf(x.k), by = nameOf(x.s), t = x.t, map = x.m } end
  local rank, path = card()
  return { name = nameOf(x.k), t = x.t, map = x.m, class = myClass(), rank = rank, path = path }
end

local function say(x, again)
  local N = ns.RealmNet
  if not (N and N.Send) then return end
  local span = again and { 0, Realm.C.REPEAT_JITTER } or Realm.C.FRESH_DELAY
  local ok = N.Send(x.kind, wording(x), { prio = again and "repeat" or "new",
    delay = span[1] + math.random() * (span[2] - span[1]) })
  if ok then x.sent = now(); count(x.kind .. "-sent") end
end

-- books an own statement by the receivers' rules (wanted here at that time, the day's share ...), keeps it and sends it
local function state(x)
  local me = myKey()
  if not me then return false end
  local ok, why = Honor.Hear(x.kind, myName(), wording(x), { own = true })
  if not ok then return false, why end
  x.me = me
  table.insert(hd.own, 1, x)
  while #hd.own > C.MAX_OWN do table.remove(hd.own) end
  say(x)
  return true
end

-- the own statements of the last days, newest first (only the logged-in char's: he is the sender)
function Honor.OwnStatements()
  local out, me, at = {}, myKey(), now()
  if not ready() or not me then return out end
  for _, x in ipairs(hd.own) do
    if x.me == me and x.t > at - C.HEAR_DAYS * DAY then
      out[#out + 1] = { kind = x.kind, key = x.k, shooter = x.s, t = x.t, map = x.m, sent = x.sent }
    end
  end
  return out
end

-- once a session, when the channel stands: the newest own statements again, for those who were offline
local LIVE = { live = true, alone = true, moved = true }
local function letter()
  local N = ns.RealmNet
  if lettered or not ready() or not (N and N.State and LIVE[Str(Call(N.State)) or ""]) then return end
  lettered = true
  local me, at, n = myKey(), now(), 0
  for _, x in ipairs(hd.own) do
    if n >= C.LETTER then break end
    if x.me == me and x.t > at - C.HEAR_DAYS * DAY and not (x.sent and x.sent <= at and at - x.sent < C.LETTER_GAP) then
      n = n + 1
      say(x, true)
    end
  end
end

---------------------------------------------------------------------------
-- Own kills and what I saw
---------------------------------------------------------------------------
local function serverTime(t) return floor(t) + (now() - time()) end

local function onOwnKill(key, row)
  if not ready() or IsSecret(row) or type(row) ~= "table" then return end
  local f, name, t = row.f, Str(row.name), Num(row.t)
  if IsSecret(f) or type(f) ~= "string" or f:find("[om]") then return count("own-unsure") end
  key = Str(key)
  if not key or not name or not t or keyOf(name) ~= key then return count("own-name") end
  local ok, why = state({ kind = "A", k = key, t = serverTime(t), m = int(row.mapID, 0, Realm.C.MAP_MAX) or 0 })
  if not ok then count("own-" .. tostring(why)) end
end

-- The rap sheet is switched off, so there is no OWN_KILL: the same sure killing blow as RealmBounty.lua takes it (mine or
-- my pet's, open world, no duel), on somebody who is wanted here.
local function onPartyKill(_, attacker, target)
  local Lg = ns.Ledger
  if not ready() or (Lg and Lg.Enabled and Lg.Enabled()) then return end
  attacker, target = Str(attacker), Str(target)
  if not attacker or not target or not target:find("^Player%-") then return end
  if attacker ~= Str(Call(_G.UnitGUID, "player")) and attacker ~= Str(Call(_G.UnitGUID, "pet")) then return end
  if not Util.IsOpenWorld() then return end
  local A, G = ns.Attribution, ns.Guild
  if A and A.DuelFoe and A.DuelFoe(target) then return end
  local key = G and G.KeyOfGUID and G.KeyOfGUID(target, function(k) return Realm.Tier(k) > 0 end)
  if not key then return count("own-name") end
  local _, _, map = Util.Zone()
  local ok, why = state({ kind = "A", k = key, t = now(), m = int(map, 0, Realm.C.MAP_MAX) or 0 })
  if not ok then count("own-" .. tostring(why)) end
end

-- the full name of a group member, only while his token still shows the GUID
local function mateName(guid, unit)
  local function at(u)
    if Str(Call(_G.UnitGUID, u)) ~= guid then return nil end
    local n, s = Call(_G.UnitName, u)
    n, s = Str(n), Str(s)
    if not n then return nil end
    return s and (n .. " " .. s) or n
  end
  unit = Str(unit)
  local n = unit and at(unit)
  for i = 1, n and 0 or 4 do n = n or at("party" .. i) end
  for i = 1, n and 0 or 40 do n = n or at("raid" .. i) end
  return n
end

local function onGroupKill(info, guid, unit, t)
  guid, t = Str(guid), Num(t)
  if not ready() or IsSecret(info) or type(info) ~= "table" or not guid or not t then return end
  local n, s = Str(info.name), Str(info.surname)
  if n and not s then   -- the book may know the surname behind this GUID
    local g = Str(info.guid)
    local k = g and ns.Store.ByGUID(g)
    local e = k and ns.Store.Get(k)
    s = type(e) == "table" and Str(e.name) == n and Str(e.surname) or nil
  end
  local key = n and s and keyOf(n .. " " .. s)
  local mate = mateName(guid, unit)
  local sk = mate and keyOf(mate)
  if not key or not sk then return count("saw-name") end
  local _, _, map = Util.Zone()
  local ok, why = state({ kind = "W", k = key, s = sk, t = serverTime(t), m = int(map, 0, Realm.C.MAP_MAX) or 0 })
  if not ok then count("saw-" .. tostring(why)) end
end

---------------------------------------------------------------------------
-- Reading (fresh tables)
---------------------------------------------------------------------------
-- badges as ids: first_of_week, most_wanted, paid (a poster paid for it), three_targets (week only), catches_10,
-- catches_25, catches_50 (only the highest)
local function badges(s, isFirst)
  local out = {}
  if isFirst then out[#out + 1] = "first_of_week" end
  if s.most > 0 then out[#out + 1] = "most_wanted" end
  if s.paid > 0 then out[#out + 1] = "paid" end
  if s.nt >= 3 then out[#out + 1] = "three_targets" end
  for _, n in ipairs({ 50, 25, 10 }) do if s.catches >= n then out[#out + 1] = "catches_" .. n; break end end
  return out
end

local function rowOf(ak, span, place, at)
  local av, x = hd.av[ak], sumOf(ak, at)
  if not x then return nil end
  local s, me = x[span], ak == myKey()
  local isFirst = first ~= nil and first[1] == ak
  local tier, path = av.tier, av.path
  if me then
    local c = ns.Ledger and ns.Ledger.RankCard and ns.Ledger.RankCard()
    tier, path = c and c.tier or nil, c and c.path or nil
  end
  return { key = ak, name = nameOf(ak), class = av.class, points = floor(s.points * 100 + 0.5) / 100, catches = s.catches,
    rankTier = tier, rankPath = path, firstOfWeek = isFirst, badges = badges(s, isFirst), place = place, me = me, last = av.last }
end

-- both boards in one go; never in combat (the last ones stay)
local function build(at)
  if (lists.week and at < listTill) or (inCombat() and lists.week) then return end
  local out, keys = { week = {}, all = {} }, {}
  first, listTill = nil, huge
  for ak in pairs(hd.av) do keys[#keys + 1] = ak end
  for _, ak in ipairs(keys) do
    local x = sumOf(ak, at)
    if x then
      listTill = min(listTill, x.till)
      if x.first and (not first or x.first.t < first[2].t or (x.first.t == first[2].t and ak < first[1])) then
        first = { ak, x.first }
      end
      for span, l in pairs(out) do if x[span].catches > 0 then l[#l + 1] = { ak, x[span], hd.av[ak].last } end end
    end
  end
  for _, l in pairs(out) do
    table.sort(l, function(a, b)
      if a[2].points ~= b[2].points then return a[2].points > b[2].points end
      if a[2].catches ~= b[2].catches then return a[2].catches > b[2].catches end
      if a[3] ~= b[3] then return a[3] < b[3] end   -- the one who had it first
      return a[1] < b[1]
    end)
  end
  lists = out
end

-- the board: "week" (the last 7 days) or "all"; at most C.MAX_ROWS rows, only confirmed kills
function Honor.List(span)
  local out = {}
  if not ready() then return out end
  span = span == "all" and "all" or "week"
  local at = now()
  build(at)
  for i, x in ipairs(lists[span]) do
    if #out >= C.MAX_ROWS then break end
    out[#out + 1] = hd.av[x[1]] and rowOf(x[1], span, i, at) or nil
  end
  return out
end

-- my own row, also without a place; open = my kills nobody has confirmed yet; thanks = how many I got for the kept kills
function Honor.Mine(span)
  local me = myKey()
  if not ready() or not me then return nil end
  span = span == "all" and "all" or "week"
  local at = now()
  build(at)
  local place
  for i, x in ipairs(lists[span]) do if x[1] == me then place = i; break end end
  local row = hd.av[me] and rowOf(me, span, place, at)
    or { key = me, name = nameOf(me), class = myClass(), points = 0, catches = 0, badges = {}, firstOfWeek = false, me = true }
  local x = sumOf(me, at)
  row.open = x and x.open or 0
  row.thanks = 0
  for _, g in ipairs(hd.got) do if g.me == me then row.thanks = row.thanks + 1 end end
  return row
end

-- nil: not thanked; false: thanked, but it may not have reached him yet; true: it did
local function said(me, person, key, t)
  for _, x in ipairs(hd.said) do
    if x.me == me and x.p == person and x.k == key and x.t == t then return not (x.wait or x.late) end
  end
  return nil
end

-- the kept kills of an avenger, newest first: { key, name, t, map, tier, points, witnesses, paid, thanked,
-- thanksWaiting = thanked, but it did not reach him yet, open }.
-- Of others only confirmed ones, of mine also the open ones. name only while the target is wanted (whoever fell off the
-- list stands nowhere with his name); key and t are for Honor.Thank.
function Honor.Catches(who)
  local out, ak, me = {}, anyKey(who), myKey()
  local at = now()
  if not ready() or not ak or not sumOf(ak, at) then return out end
  local av = hd.av[ak]
  local v = values(av)
  for i = #av.c, 1, -1 do
    local c = av.c[i]
    if v[i] or ak == me then
      local n, paid = 0, false
      for _, how in pairs(c.w) do if how == 2 then paid = true else n = n + 1 end end
      out[#out + 1] = { key = c.k, name = Realm.Tier(c.k) > 0 and nameOf(c.k) or nil, t = c.t, map = c.m, tier = c.g,
        points = v[i] or 0, witnesses = n, paid = paid, open = next(c.w) == nil,
        thanked = me ~= nil and said(me, ak, c.k, c.t) ~= nil, thanksWaiting = me ~= nil and said(me, ak, c.k, c.t) == false }
    end
  end
  return out
end

-- who says that shooter (key or full name) killed key at t: { { key, name }, ... } without the shooter himself; for the
-- bounty (RealmBounty.lua). Only witnesses, never a poster.
function Honor.Witnesses(key, shooter, t)
  local out = {}
  key, shooter = anyKey(key), anyKey(shooter)
  if not ready() or not key or not shooter or not finite(t) then return out end
  local c = nearest(hd.av[shooter], key, t)
  local seen = {}
  local function put(p) if not seen[p] then seen[p] = true; out[#out + 1] = { key = p, name = nameOf(p) } end end
  for p, how in pairs(c and c.w or {}) do if how == 1 then put(p) end end
  for _, x in ipairs(hd.loose) do
    if x.k == key and x.s == shooter and x.h == 1 and abs(x.t - t) <= C.SAME then put(x.p) end
  end
  table.sort(out, function(a, b) return a.key < b.key end)
  return out
end

-- the first confirmed kill of this calendar week in my reach: { avenger, by, key, t }, or nil
function Honor.FirstOfWeek()
  if not ready() then return nil end
  build(now())
  return first and { avenger = first[1], by = nameOf(first[1]), key = first[2].k, t = first[2].t } or nil
end

---------------------------------------------------------------------------
-- Thanks
---------------------------------------------------------------------------
function Honor.CanThank(who, key, t)
  if not ready() then return false, "off" end
  local ak, me = anyKey(who), myKey()
  key = anyKey(key)
  if not ak or not me or not key or not finite(t) then return false, "name" end
  if ak == me then return false, "self" end
  local at = now()
  local av = sumOf(ak, at) and hd.av[ak]
  local c = nearest(av or nil, key, t)
  if not c or not values(av)[indexOf(av, c)] then return false, "claim" end
  if c.t <= at - C.THANKS_DAYS * DAY then return false, "old" end
  if said(me, ak, key, c.t) ~= nil then return false, "known" end
  local n = 0
  for _, x in ipairs(hd.said) do if x.me == me and dayOf(x.at) == dayOf(at) then n = n + 1 end end
  if n >= C.THANKS_PER_DAY then return false, "flood" end
  return true, nil, ak, key, c.t, me, at
end
local sending = {}      -- thanks on their way (this session)
local thanksArmed = false
local armThanks         -- (below)
-- A thank you is one message, and nobody answers it. A whisper the game took without saying that he is not there has
-- arrived. One that had to go over the channel has when he was heard lately (seen: just now); else it stays "late" and is
-- tried again, as after the game's word that he is offline. He drops what he has already.
local function sayThanks(x, again, seen, failed)
  local N = ns.RealmNet
  if not (N and N.Send) then return false, "off" end
  local function done(ok, why)
    sending[x] = nil
    if ok and (why == "WHISPER" or seen or not N.Heard or N.Heard(nameOf(x.p), C.THANKS_NEAR)) then x.wait, x.late = nil, nil
    elseif ok or why == "offline" or x.late then
      if ok or why == "offline" then x.n = (x.n or 0) + 1 end
      x.wait, x.late, x.tl = nil, true, now()
      armThanks(C.THANKS_GAP)
    else
      for i, y in ipairs(hd and hd.said or {}) do if y == x then table.remove(hd.said, i); break end end
      if type(failed) == "function" then failed() end
    end
    changed()
  end
  local ok, why = N.Send("T", { to = nameOf(x.p), name = nameOf(x.k), t = x.t },
    { prio = again and "repeat" or "new", to = nameOf(x.p), done = done, present = true })
  if ok then sending[x] = true end
  return ok, why
end
-- the late ones that are due, those not tried for the longest time first; person = only to him, he was heard
local function thanksRound(person)
  local me, at, due = myKey(), now(), {}
  local again = false
  if not ready() or not me then return hd ~= nil or job ~= nil end
  for _, x in ipairs(hd.said) do
    if x.late and x.me == me and x.t > at - C.THANKS_DAYS * DAY then
      if (x.n or 0) < C.THANKS_TRIES then again = true end
      local gap = person and C.THANKS_SEEN or C.THANKS_GAP
      if not sending[x] and (person == x.p or (not person and (x.n or 0) < C.THANKS_TRIES))
        and not (x.tl and x.tl <= at and at - x.tl < gap - 5) then due[#due + 1] = x end
    end
  end
  table.sort(due, function(a, b) return (a.tl or 0) < (b.tl or 0) end)
  for i = 1, min(#due, C.THANKS_ROUND) do sayThanks(due[i], true, person ~= nil) end
  return again
end
armThanks = function(sec)
  local After = _G.C_Timer and _G.C_Timer.After
  if thanksArmed or not After then return end
  thanksArmed = true
  After(sec, function()
    thanksArmed = false
    if not Realm.Enabled() then return end
    if thanksRound() then armThanks(C.THANKS_GAP) end
  end)
end
-- somebody was heard in the channel (RealmNet.lua)
function Honor.Seen(key)
  if not hd then return end
  for _, x in ipairs(hd.said) do if x.late and x.p == key then thanksRound(key); return end end
end

-- one click on somebody's confirmed kill; true, or false and the reason (of CanThank, or of the channel). It counts as said
-- at once and is taken back when the channel gives up on it later (failed: called then, before REALM_HONOR_CHANGED). Is he
-- perhaps not there, it is said again later, for C.THANKS_DAYS (Honor.Catches, Honor.Thanks: waiting)
function Honor.Thank(who, key, t, failed)
  local ok, why, ak, k, ct, me, at = Honor.CanThank(who, key, t)
  if not ok then return false, why end
  local x = { p = ak, k = k, t = ct, at = at, me = me, wait = true }
  local sent, reason = sayThanks(x, false, false, failed)
  if not sent then return false, reason end
  table.insert(hd.said, 1, x)
  while #hd.said > C.MAX_THANKS do table.remove(hd.said) end
  changed()
  return true
end
-- who thanked me ("got") or whom I thanked ("said"), newest first, of the logged-in char: { key, name, target, t, at,
-- waiting = it did not reach him yet }
function Honor.Thanks(which)
  local out, me = {}, myKey()
  if not ready() then return out end
  for _, x in ipairs(which == "said" and hd.said or hd.got) do
    if x.me == me then out[#out + 1] = { key = x.p, name = nameOf(x.p), target = x.k, t = x.t, at = x.at, waiting = (x.wait or x.late) == true } end
  end
  return out
end

---------------------------------------------------------------------------
-- Start and repair
---------------------------------------------------------------------------
local function goodTime(t, at) return int(t, 1, at + Realm.C.CLOCK_SLACK) ~= nil end

local function cleanClaim(c, at)
  if type(c) ~= "table" or not isKey(c.k) or not goodTime(c.t, at) or not C.POINTS[c.g] or type(c.w) ~= "table"
    or not int(c.m, 0, Realm.C.MAP_MAX) then return false end
  if c.v ~= nil and not (finite(c.v) and c.v > 0 and c.v <= C.POINTS[c.g]) then return false end
  local n = 0
  for p, how in pairs(c.w) do
    n = n + 1
    if (how ~= 1 and how ~= 2) or n > C.WITNESSES or not isKey(p) then c.w[p] = nil end
  end
  if c.sv ~= true then c.sv = nil end
  return true
end

local function cleanAvenger(ak, av, at)
  if not isKey(ak) or type(av) ~= "table" or type(av.c) ~= "table" then return false end
  if not (type(av.class) == "string" and CLASSES[av.class]) then av.class = nil end
  av.tier = int(av.tier, 1, 10)
  if not (av.tier and type(av.path) == "string" and PATHS[av.path]) then av.path = nil end
  av.on = int(av.on, 1, 1e6)
  if not av.on or not finite(av.op) or av.op <= 0 or av.op > av.on * C.POINTS[2] then av.on, av.op = nil, nil end
  av.om, av.od = int(av.om, 1, av.on or 0), int(av.od, 1, av.on or 0)
  local l, last = {}, 0
  for _, c in ipairs(av.c) do
    if #l < C.MAX_CLAIMS and cleanClaim(c, at) then l[#l + 1] = c; last = max(last, c.t) end
  end
  table.sort(l, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.k < b.k end)
  av.c, av.last = l, goodTime(av.last, at) and max(av.last, last) or last
  return settle(av, at)
end

-- a list: the good entries, at most `most`
local function cleanList(r, field, most, good)
  local out = {}
  if type(r[field]) == "table" then
    for _, x in ipairs(r[field]) do if #out < most and type(x) == "table" and good(x) then out[#out + 1] = x end end
  end
  r[field] = out
end

-- repairs everything but the avengers, who come in pieces (Honor.Init)
local function cleanHead(r, at)
  if type(r) ~= "table" then r = {} end
  if type(r.av) ~= "table" then r.av = {} end
  cleanList(r, "loose", C.MAX_LOOSE, function(x)
    return isKey(x.k) and isKey(x.s) and isKey(x.p) and (x.h == 1 or x.h == 2) and goodTime(x.t, at) and x.t > at - C.SETTLE_DAYS * DAY
  end)
  cleanList(r, "own", C.MAX_OWN, function(x)
    if x.sent ~= nil and not finite(x.sent) then x.sent = nil end
    return (x.kind == "A" or (x.kind == "W" and isKey(x.s))) and isKey(x.k) and isKey(x.me) and goodTime(x.t, at)
      and int(x.m, 0, Realm.C.MAP_MAX) and x.t > at - C.HEAR_DAYS * DAY
  end)
  for _, f in ipairs({ "got", "said" }) do
    cleanList(r, f, C.MAX_THANKS, function(x)
      if x.late ~= true then x.late = nil end
      if x.tl ~= nil and not finite(x.tl) then x.tl = nil end
      if x.n ~= nil and not finite(x.n) then x.n = nil end
      return x.wait == nil and isKey(x.p) and isKey(x.k) and isKey(x.me) and goodTime(x.t, at) and goodTime(x.at, at) and x.at > at - C.THANKS_DAYS * DAY
    end)
  end
  return r
end

-- The start: C.START_STEP avengers per frame, until the last one the board knows nobody. atOnce = true: all in one go.
function Honor.Init(d, atOnce)
  hd, job, sums, lists, listTill, first, saw, thanked, strikes, sound = nil, nil, {}, {}, 0, nil, {}, {}, {}, {}
  local r = type(d) == "table" and d.realm
  if type(r) ~= "table" or not Realm.Enabled() then return end
  local at, me, keys, i = now(), {}, {}, 0
  r.honor = cleanHead(r.honor, at)
  local h = r.honor
  for ak in pairs(h.av) do keys[#keys + 1] = ak end
  job = me
  local After = not atOnce and _G.C_Timer and _G.C_Timer.After
  local function step()
    if job ~= me then return end   -- another start or the switch came in between
    for _ = 1, After and C.START_STEP or #keys do
      i = i + 1
      local ak = keys[i]
      if ak == nil then break end
      if i > 2 * C.MAX_AVENGERS or not cleanAvenger(ak, h.av[ak], at) then h.av[ak] = nil
      else sumOf(ak, at, h.av[ak]) end   -- so that the first board needs no figures any more
    end
    if i < #keys then return After(0, step) end
    hd, job, sound = h, nil, {}
    if next(h.av) then changed() end
    letter()
    for _, x in ipairs(h.said) do if x.late then armThanks(120); break end end
  end
  -- (never in the frames in which the list looks through its killers)
  if After then Realm.WhenStarted(step) else step() end
end

local function start()
  if not Realm.Enabled() then hd, job = nil, nil; return end
  if not started then
    started = true
    ns:On("OWN_KILL", onOwnKill)
    ns:On("GROUP_KILL", onGroupKill)
    ns:On("REALM_CLAIM_SETTLED", onSettled)
    ns:RegisterEvent("PARTY_KILL", onPartyKill)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
      if afterFight then afterFight = false; changed() end
    end)
  end
  wire()
  if not hd and not job then Honor.Init(ns.Store.DB()) end
  letter()
end

ns:On("READY", function() hd, job = nil, nil; start() end)
ns:On("REALM_STATE", start)
