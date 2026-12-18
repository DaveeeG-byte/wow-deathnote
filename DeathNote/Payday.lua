-- DeathNote - Payday.lua (1.9.0 bounty)
-- A bounty cashed: who took part, who heard of it, the line in the guild chat. Data, wire and rules only: no visible
-- text here except the guild chat line (built in the plain words of the language, Share.Word); the book and the notice
-- (BountyUI.lua) listen to the events below.
--
-- Taking part (K6): a group kill my own book proved (Ledger.lua fires GROUP_KILL: a mate's killing blow plus my proof)
-- on a target with a bounty of others (guild or friends, not mine, not the shooter's) gives me PAYDAY_WITH(entry) and
-- goes out once as W (key, me, kill time, shooter) to the guild (when a guild bounty lies on him or the shooter is a
-- guildmate) and by whisper to the friends among the posters and to the shooter when he is a friend. The money stays
-- the shooter's claim: the book shares nothing, the poster sees who was there and settles it himself.
-- Receiving W (Sync.lua apply, the sender is checked: he is the one who took part): only live (BAG_FRESH), at most
-- WITH_PER_SENDER per sender in BAG_WINDOW, only for a target this book knows a bounty on (own, guild, friends, or an
-- own earned record). Kept as a helper of that kill (PAYDAY_HELP); never passed on.
-- Hearing (K8): a V of the guild or a friend on a target with a bounty of others that stood at the kill (Bounty.lua
-- applyV) is kept as a heard payday (PAYDAY_HEARD) and goes into the guild chronicle (kind "cashed").
-- The line in the guild chat (K7, switch guild.bountyChat, off by default): the shooter's book sends one plain line per
-- kill SAY_DELAY seconds after it (helpers are in by then), through Share.Send (never in combat: after it; never in a
-- chat lockdown; its cooldown), never in an instance, never without a guild, never twice for one kill (also after a
-- reload: DeathNoteDB.payday.said). Several posters of one kill: one line with the sum. The notice's button "Announce
-- in guild chat" is the sure way (a click); whether the client takes a line without a click is unmeasured: the probe
-- counts the own line coming back on CHAT_MSG_GUILD (auto and click apart).
--
-- Data, account-wide, additive (older versions keep the unknown table untouched):
--   DeathNoteDB.payday = {
--     heard = { { key, name, by, t, g, owner, n, via, at, with } }  newest first, at most HEARD_MAX, DAYS days
--             (by = the shooter, owner = the biggest poster, n = posters, with = true: I took part myself)
--     help  = { { key, shooter, by, t, at } }   who took part in which kill (W and my own), at most HELP_MAX, DAYS
--     said  = { { key, t, at, how } }           kills announced in the guild chat (how = "auto" | "click"), SAID_MAX
--   }
--   DeathNoteDB.probe.payday   counters (sent and received per kind, dropped per reason, lines and their echo)
-- Never in "Back up book", never in another message of the book.

local ADDON, ns = ...
local Util = ns.Util
local Guild = ns.Guild
if type(Guild) ~= "table" or type(Guild.Bridge) ~= "table" then return end

local B, P, C = Guild.Bridge, Guild.Proto, Guild.C
local IsSecret, Str, Call = Util.IsSecret, Util.Str, Util.Call

local Pd = {}
ns.Payday = Pd
local Ext = {}
Guild.PaydayExt = Ext

Pd.HEARD_MAX = 50
Pd.HELP_MAX = 100
Pd.SAID_MAX = 50
Pd.DAYS = 30
Pd.SAME = 120                 -- one kill seen on two clocks (Sync's BAG_DEDUPE)
Pd.SAY_DELAY = 4              -- seconds the guild chat line waits after the kill (the helpers' W are in by then)
Pd.WITH_PER_SENDER = 3        -- W taken per sender in BAG_WINDOW (like V)
Pd.NAME_MAX = 64
Pd.ECHO_WAIT = 15
Pd.OW_MAX = 8                 -- 1.10.0 debts: posters kept per heard kill
Pd.HEARD_WAIT = 4            -- fix jk20: seconds a heard payday waits for the own proof of the same group kill             -- seconds the own line may take to come back on CHAT_MSG_GUILD

local EMPTY = {}
local function now() return time() end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function plainName(s)
  return not IsSecret(s) and type(s) == "string" and s ~= "" and #s <= Pd.NAME_MAX and not s:find("[%c|]")
end
local function db() return ns.Store and ns.Store.DB and ns.Store.DB() or nil end
local function fctx() local F = ns.Friends; return F and F.ctx or nil end
local function firstOf(s) local f = type(s) == "string" and s:match("^([^%s%-]+)"); return f and f:lower() or nil end
-- two forms of one char ("Anna Wurst" and "Anna" when the client gave no surname) are the same
local function same(a, b)
  if a == b then return true end
  if not (type(a) == "string" and type(b) == "string") or firstOf(a) ~= firstOf(b) then return false end
  return not a:find(" ", 1, true) or not b:find(" ", 1, true)
end
Pd.Same = same
local function mine(c) return c ~= nil and (c == B.myFullName() or Guild.IsOwnChar(c)) end

---------------------------------------------------------------------------
-- Probe (probe.payday): session counters, added to DeathNoteDB.probe.payday at logout and by /dn probe
---------------------------------------------------------------------------
local counts = {}
function Pd.Count(name, n)
  if type(name) ~= "string" then return end
  counts[name] = (counts[name] or 0) + (n or 1)
end
function Pd.Flush()
  local d = db()
  if not d then return nil end
  if type(d.probe) ~= "table" then d.probe = {} end
  local p = d.probe.payday
  if type(p) ~= "table" then p = {}; d.probe.payday = p end
  for k, v in pairs(counts) do p[k] = (finite(p[k]) and p[k] or 0) + v end
  counts = {}
  return p
end
function Pd.Session() return counts end
ns:RegisterEvent("PLAYER_LOGOUT", function() pcall(Pd.Flush) end)

---------------------------------------------------------------------------
-- Stored data
---------------------------------------------------------------------------
local function pdb()
  local d = db()
  if not d then return nil end
  if type(d.payday) ~= "table" then d.payday = {} end
  local x = d.payday
  if type(x.heard) ~= "table" then x.heard = {} end
  if type(x.help) ~= "table" then x.help = {} end
  if type(x.said) ~= "table" then x.said = {} end
  return x
end
Pd.DB = pdb

-- repairs the three lists in place: broken records out, older than DAYS out, newest first, capped
local function clean(list, ok, max, t)
  local keep = {}
  for k, x in pairs(list) do
    if type(k) == "number" and type(x) == "table" and finite(x.t) and x.t >= t - Pd.DAYS * 86400
      and x.t <= t + C.FUTURE and ok(x) then
      keep[#keep + 1] = x
    end
  end
  for k in pairs(list) do list[k] = nil end
  table.sort(keep, function(a, b)
    if a.t ~= b.t then return a.t > b.t end
    return tostring(a.key) < tostring(b.key)
  end)
  for i = 1, math.min(#keep, max) do list[i] = keep[i] end
end
local function validKey(k) return type(k) == "string" and not IsSecret(k) and P.ValidKey(k) ~= nil end
function Pd.Sanitize(d, t)
  if type(d) ~= "table" then return end
  if d.payday ~= nil and type(d.payday) ~= "table" then d.payday = nil end
  local x = d.payday
  if not x then return end
  for k in pairs(x) do if k ~= "heard" and k ~= "help" and k ~= "said" then x[k] = nil end end
  for _, f in ipairs({ "heard", "help", "said" }) do if x[f] ~= nil and type(x[f]) ~= "table" then x[f] = nil end end
  if x.heard then
    clean(x.heard, function(e)
      if not (validKey(e.key) and plainName(e.by) and finite(e.g) and e.g >= 0 and e.g <= C.BOUNTY_GOLD_MAX * 50) then
        return false
      end
      e.t, e.g = math.floor(e.t), math.floor(e.g)
      if e.name ~= nil and not plainName(e.name) then e.name = nil end
      if e.owner ~= nil and not plainName(e.owner) then e.owner = nil end
      if not (finite(e.n) and e.n >= 1 and e.n <= 99) then e.n = 1 else e.n = math.floor(e.n) end
      if e.via ~= "guild" and e.via ~= "friends" then e.via = nil end
      if e.at ~= nil and not finite(e.at) then e.at = nil end
      if e.with ~= nil and e.with ~= true then e.with = nil end
      if e.bt ~= nil and not finite(e.bt) then e.bt = nil end
      -- 1.10.0 debts: every poster of the heard kill (a receipt P is taken from them only), at most OW_MAX names
      if e.ow ~= nil then
        if type(e.ow) ~= "table" then e.ow = nil else
          local keep = {}
          for _, c in ipairs(e.ow) do if plainName(c) and #keep < Pd.OW_MAX then keep[#keep + 1] = c end end
          e.ow = #keep > 0 and keep or nil
        end
      end
      return true
    end, Pd.HEARD_MAX, t)
  end
  if x.help then
    clean(x.help, function(e)
      if not (validKey(e.key) and plainName(e.shooter) and plainName(e.by)) then return false end
      e.t = math.floor(e.t)
      if e.at ~= nil and not finite(e.at) then e.at = nil end
      return true
    end, Pd.HELP_MAX, t)
  end
  if x.said then
    clean(x.said, function(e)
      if not validKey(e.key) then return false end
      if e.how ~= "auto" and e.how ~= "click" then e.how = nil end
      return true
    end, Pd.SAID_MAX, t)
  end
end

local function push(list, e, max)
  table.insert(list, 1, e)
  table.sort(list, function(a, b)
    if a.t ~= b.t then return a.t > b.t end
    return tostring(a.key) < tostring(b.key)
  end)
  while #list > max do table.remove(list) end
end

---------------------------------------------------------------------------
-- Bounties of others on a target
---------------------------------------------------------------------------
-- the bounties of others in one bounty table on key that stood at the kill t: never an own char's, never the
-- shooter's or the helper's (skip). Returns the sum and rows { char, g } (biggest first) or 0, EMPTY.
-- fix 1.9.0 (jk22): rows carry the time of their bounty (bt): the identity of a bounty as this book knows it
local function rowsOf(tb, key, t, skip, out, seen)
  local x = type(tb) == "table" and tb[key]
  if type(x) ~= "table" then return end
  local age = Guild.ExpireAge and Guild.ExpireAge()
  for c, r in pairs(x) do
    if plainName(c) and not mine(c) and not (skip and (same(c, skip[1]) or same(c, skip[2])))
      and type(r) == "table" and finite(r.g) and r.g >= 1 and finite(r.t) and r.t <= t + C.CLAIM_SKEW
      and not (age and r.t < t - age) and not seen[c] then
      seen[c] = true
      out[#out + 1] = { char = c, g = math.floor(r.g), bt = math.floor(r.t) }
    end
  end
end
function Pd.Others(key, t, skip, which)
  if not validKey(key) or not finite(t) then return 0, EMPTY end
  local out, seen = {}, {}
  if which ~= "friends" and B.inGuild() then rowsOf(B.gctx.bounty, key, t, skip, out, seen) end
  local fc = fctx()
  if which ~= "guild" and fc then rowsOf(fc.bounty, key, t, skip, out, seen) end
  if #out == 0 then return 0, EMPTY end
  table.sort(out, function(a, b) if a.g ~= b.g then return a.g > b.g end return a.char < b.char end)
  local sum = 0
  for i = 1, #out do sum = sum + out[i].g end
  return sum, out
end

-- the shown name of a target: own book, the guild's or friends' book (nil: the screen shows the key)
local function nameOf(key)
  local Cl = ns.Claim
  if Cl and Cl.NameOf then
    local ok, n = pcall(Cl.NameOf, key)
    if ok and plainName(n) then return n end
  end
  return nil
end

---------------------------------------------------------------------------
-- Helpers of a kill
---------------------------------------------------------------------------
-- one helper (by) of the shooter's kill of key at t; false when known
local function addHelp(key, shooter, by, t)
  local x = pdb()
  if not x or not validKey(key) or not plainName(shooter) or not plainName(by) or not finite(t) then return false end
  for _, e in ipairs(x.help) do
    if e.key == key and same(e.by, by) and same(e.shooter, shooter) and math.abs(e.t - t) < Pd.SAME then return false end
  end
  push(x.help, { key = key, shooter = shooter, by = by, t = math.floor(t), at = now() }, Pd.HELP_MAX)
  return true
end
Pd.AddHelp = addHelp

-- the helpers of the shooter's kill of key at t (names as they came, in the order they came), never the shooter
function Pd.Helpers(key, shooter, t)
  local x = pdb()
  if not x or type(key) ~= "string" or not finite(t) then return EMPTY end
  local out
  for i = #x.help, 1, -1 do
    local e = x.help[i]
    if e.key == key and math.abs(e.t - t) < Pd.SAME and (shooter == nil or same(e.shooter, shooter))
      and not (shooter and same(e.by, shooter)) then
      out = out or {}
      local dup = false
      for j = 1, #out do if same(out[j], e.by) then dup = true; break end end
      if not dup then out[#out + 1] = e.by end
    end
  end
  return out or EMPTY
end

---------------------------------------------------------------------------
-- Taking part (K6): GROUP_KILL of Ledger.lua
---------------------------------------------------------------------------
local function shooterName(guid, unit)
  -- fix 1.9.0 (jk47): the token must still show this GUID (the group may have changed places since the kill); else
  -- the token that shows it now
  local ug = type(unit) == "string" and not IsSecret(unit) and Str(Call(_G.UnitGUID, unit)) or nil
  if ug ~= guid then
    unit = nil
    for _, t in ipairs({ "party1", "party2", "party3", "party4" }) do
      if Str(Call(_G.UnitGUID, t)) == guid then unit = t; break end
    end
    if not unit then
      for i = 1, 40 do if Str(Call(_G.UnitGUID, "raid" .. i)) == guid then unit = "raid" .. i; break end end
    end
    ug = unit and guid or nil
  end
  if ug and ug == guid then
    local n, s = Call(_G.UnitName, unit)
    n, s = Str(n), Str(s)
    if n and plainName(n) then return s and plainName(n .. " " .. s) and (n .. " " .. s) or n end
  end
  local _, _, _, _, _, n = Call(_G.GetPlayerInfoByGUID, guid)
  n = Str(n)
  return n and plainName(n) and n or nil
end

-- the target's key, sure by the GUID (tracker or own book), never by a first name alone
local function keyOf(info)
  local g = type(info) == "table" and Str(info.guid)
  if not g then return nil end
  local function has(k) return validKey(k) and Pd.Others(k, now(), nil) > 0 end
  local k = Guild.KeyOfGUID and Guild.KeyOfGUID(g, has)
  return k
end

function Pd.OnGroupKill(info, guid, unit, t)
  if not Util.IsOpenWorld() then Pd.Count("with.instance"); return nil end
  local me = B.myFullName()
  if not me or not finite(t) or IsSecret(guid) or type(guid) ~= "string" then return nil end
  local key = keyOf(info)
  if not key then Pd.Count("with.nokey"); return nil end
  local shooter = shooterName(guid, unit)
  if not shooter or mine(shooter) then Pd.Count("with.noname"); return nil end
  local sum, rows = Pd.Others(key, t, { shooter, me })
  if sum <= 0 then return nil end
  t = math.floor(t)
  addHelp(key, shooter, me, t)
  local x = pdb()
  local ow = {}
  for i = 1, math.min(#rows, Pd.OW_MAX) do ow[i] = rows[i].char end
  local e = { key = key, name = nameOf(key), by = shooter, t = t, g = sum, owner = rows[1].char, n = #rows,
    at = now(), with = true, ow = ow }
  -- fix 1.9.0 (jk20): the shooter's V came first: that entry is this kill, marked as mine (one entry, not two)
  local had
  for _, h in ipairs(x and x.heard or EMPTY) do
    if h.key == key and same(h.by, shooter) and math.abs(h.t - t) < Pd.SAME then had = h; break end
  end
  if had then had.with = true; had.ow = had.ow or ow; e = had elseif x then push(x.heard, e, Pd.HEARD_MAX) end
  Pd.Count("with.made")
  -- W out once: the guild (a guild bounty on him, or the shooter is a guildmate), friends by whisper
  local text = P.EncodeWith(key, me, t, shooter)
  if text then
    local gsum = Pd.Others(key, t, { shooter, me }, "guild")
    if B.inGuild() and B.canSendGuild() and B.guildList() and (gsum > 0 or Guild.IsGuildmate(shooter)) then
      if B.enqueue(text, "W") then Pd.Count("sent.W.guild") end
    end
    local F = ns.Friends
    if F and F.FriendOf and F.SendTo then
      local names = {}
      local _, frows = Pd.Others(key, t, { shooter, me }, "friends")
      for i = 1, #frows do local f = F.FriendOf(frows[i].char); if f then names[f.name] = true end end
      local fs = F.FriendOf(shooter)
      if fs then names[fs.name] = true end
      for name in pairs(names) do if F.SendTo(name, text, "W") then Pd.Count("sent.W.friend") end end
    end
  end
  ns:Fire("PAYDAY_WITH", e, rows)
  return e
end
ns:On("GROUP_KILL", function(info, guid, unit, t)
  local ok, err = pcall(Pd.OnGroupKill, info, guid, unit, t)
  if not ok and ns.ReportError then ns.ReportError(err) end
end)

---------------------------------------------------------------------------
-- Receiving W (Sync.lua apply)
---------------------------------------------------------------------------
local function known(key)
  local d = db()
  if d and type(d.bounty) == "table" and type(d.bounty[key]) == "table" then return true end
  if Pd.Others(key, now(), nil) > 0 then return true end
  local Cl = ns.Claim
  for _, x in ipairs(Cl and Cl.Earned and Cl.Earned() or EMPTY) do
    if type(x) == "table" and x.key == key then return true end
  end
  return false
end

-- did `who` post a bounty on key (guild, friends' or own book)?
function Pd.Posted(key, who)
  local d = db()
  local fc = fctx()
  for _, tb in ipairs({ B.gctx.bounty or EMPTY, fc and fc.bounty or EMPTY, d and type(d.bounty) == "table" and d.bounty or EMPTY }) do
    local x = type(tb) == "table" and tb[key]
    if type(x) == "table" then for c in pairs(x) do if same(c, who) then return true end end end
  end
  return false
end

function Ext.apply(ctx, m, short, full, t)
  Pd.Count("recv.W")
  local st = ctx.stats
  if t - m.t > C.BAG_FRESH or m.t - t > C.FUTURE then
    Pd.Count("drop.time")
    if st then st.dropped = (st.dropped or 0) + 1; st.lastReason = "time" end
    return
  end
  if mine(m.by) then Pd.Count("drop.own"); return end
  -- fix 1.9.0 (jk24): a poster of a bounty on him, or the shooter himself, never takes part in that sense
  if same(m.by, m.shooter) or Pd.Posted(m.key, m.by) then Pd.Count("drop.poster"); return end
  local f = ctx.fresh
  if type(f) == "table" then
    local s = f[full]
    if not s then s = { at = t, n = 0, w = 0 }; f[full] = s end
    if not s.wiAt or t - s.wiAt > C.BAG_WINDOW or t < s.wiAt then s.wiAt, s.wiN = t, 0 end
    if s.wiN >= Pd.WITH_PER_SENDER then
      Pd.Count("drop.flood")
      if st then st.dropped = (st.dropped or 0) + 1; st.lastReason = "flood" end
      return
    end
    s.wiN = s.wiN + 1
  end
  if not known(m.key) then Pd.Count("drop.unknown"); return end
  if addHelp(m.key, m.shooter, m.by, m.t) then
    Pd.Count("help")
    ns:Fire("PAYDAY_HELP", m.key, m.shooter, m.by, m.t)
  end
end

---------------------------------------------------------------------------
-- Hearing (K8): a V of someone else on a target with a bounty of others (Bounty.lua applyV)
---------------------------------------------------------------------------
-- does a V on key at t from `by` concern a bounty of others here? (Bounty.lua keeps such a V)
function Pd.Concerns(ctx, key, by, t)
  if type(ctx) ~= "table" or not validKey(key) or not finite(t) then return false end
  local out, seen = {}, {}
  rowsOf(ctx.bounty, key, t, { by }, out, seen)
  return #out > 0
end

function Pd.OnHeard(ctx, m, name)
  if mine(m.by) then return nil end
  local out, seen = {}, {}
  rowsOf(ctx.bounty, m.key, m.t, { m.by }, out, seen)
  if #out == 0 then return nil end
  table.sort(out, function(a, b) if a.g ~= b.g then return a.g > b.g end return a.char < b.char end)
  local sum = 0
  for i = 1, #out do sum = sum + out[i].g end
  local x = pdb()
  if not x then return nil end
  local via = ctx == B.gctx and "guild" or "friends"
  local bt = 0
  for i = 1, #out do if out[i].bt > bt then bt = out[i].bt end end
  -- the same kill heard twice (guild and friends) or already known as one I took part in: one entry. fix 1.9.0 (jk22):
  -- a later kill of the same shooter on the same bounty (not changed since) is no second cashing either
  for _, e in ipairs(x.heard) do
    if e.key == m.key and same(e.by, m.by) and (math.abs(e.t - m.t) < Pd.SAME or (finite(e.bt) and e.bt == bt)) then
      if sum > (e.g or 0) then e.g, e.owner, e.n = sum, out[1].char, #out end
      -- 1.10.0 debts: the posters heard the second way join the list
      local ow = type(e.ow) == "table" and e.ow or {}
      for i = 1, #out do
        local have = false
        for j = 1, #ow do if ow[j] == out[i].char then have = true; break end end
        if not have and #ow < Pd.OW_MAX then ow[#ow + 1] = out[i].char end
      end
      e.ow = ow
      Pd.Count("heard.same")
      return nil
    end
  end
  local ow = {}
  for i = 1, math.min(#out, Pd.OW_MAX) do ow[i] = out[i].char end
  local e = { key = m.key, name = (plainName(name) and name) or nameOf(m.key), by = m.by, t = math.floor(m.t), g = sum,
    owner = out[1].char, n = #out, via = via, at = now(), bt = bt, ow = ow }
  push(x.heard, e, Pd.HEARD_MAX)
  Pd.Count("heard")
  -- fix 1.9.0 (jk20): the line, the chronicle and the event wait HEARD_WAIT seconds: the own proof of a group kill comes
  -- 0.4 to 1 s after it (Ledger.lua) and marks the entry as one I took part in; then it is no "heard" payday
  local function tell()
    if e.with then return end
    local GL = ns.GuildLog
    if GL and GL.Add then
      local ok, err = pcall(GL.Add, "cashed", { key = e.key, name = e.name, by = e.by, owner = e.owner, g = e.g, t = e.t,
        src = via })
      if not ok and ns.ReportError then ns.ReportError(err) end
    end
    ns:Fire("PAYDAY_HEARD", e, out)
  end
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(Pd.HEARD_WAIT, function() local ok, err = pcall(tell); if not ok and ns.ReportError then ns.ReportError(err) end end)
  else tell() end
  return e
end

-- did I take part in the kill of key at t by shooter? (the chat line of the heard payday stays away then)
function Pd.WasWith(key, shooter, t)
  local me = B.myFullName()
  for _, h in ipairs(Pd.Helpers(key, shooter, t)) do if same(h, me) then return true end end
  return false
end

---------------------------------------------------------------------------
-- The shooter's kills (Claim.lua EARNED_NEW): one kill = the records of the same target, char and time
---------------------------------------------------------------------------
-- the records of one kill (x and its siblings), still standing (not "gone" or "declined")
function Pd.Kill(x)
  if type(x) ~= "table" or type(x.key) ~= "string" or not finite(x.t) then return nil end
  local Cl = ns.Claim
  local list = Cl and Cl.Earned and Cl.Earned() or EMPTY
  local recs, sum = {}, 0
  for _, y in ipairs(list) do
    if type(y) == "table" and y.key == x.key and y.char == x.char and finite(y.t) and math.abs(y.t - x.t) < 60
      and y.state ~= "gone" and y.state ~= "declined" then
      recs[#recs + 1] = y
      sum = sum + (finite(y.g) and math.max(0, math.floor(y.g)) or 0)
    end
  end
  if #recs == 0 then return nil end
  table.sort(recs, function(a, b) if a.g ~= b.g then return (a.g or 0) > (b.g or 0) end return tostring(a.owner) < tostring(b.owner) end)
  return { key = x.key, name = x.name, char = x.char, t = math.floor(x.t), g = sum, recs = recs,
    helpers = Pd.Helpers(x.key, x.char, x.t) }
end

-- was the kill of key at t announced already?
function Pd.Said(key, t)
  local x = pdb()
  for _, e in ipairs(x and x.said or EMPTY) do
    if e.key == key and finite(e.t) and math.abs(e.t - t) < Pd.SAME then return true end
  end
  return false
end

local function W(k) local S = ns.Share; return (S and S.Word) and S.Word(k) or (ns.L and ns.L[k]) or k end
local function first(s) return type(s) == "string" and (s:match("^([^%s%-]+)") or s) or "?" end

-- names of guildmates only (a friend outside the guild is never named in the guild chat), at most 3 then "+n"
local function mates(list)
  local out, more = {}, 0
  for _, n in ipairs(list) do
    if type(n) == "string" and Guild.IsGuildmate(n) then
      if #out < 3 then out[#out + 1] = first(n) else more = more + 1 end
    else
      more = more + 1
    end
  end
  return out, more
end

-- the plain line of a kill in the language of the book's words (Share.Word): "Revenge Book: Anna cashed the bounty on
-- Grimm Bart: 50g (from Bert). With Cora."
function Pd.Line(k)
  local F = ns.F
  if type(k) ~= "table" or not F then return nil end
  local S = ns.Share
  local Clean = S and S.Clean or function(s) return s end
  local target = Clean(k.name or (k.key:gsub("%-", " ")), 60)
  local owners = {}
  for _, y in ipairs(k.recs or EMPTY) do owners[#owners + 1] = y.owner end
  local on, omore = mates(owners)
  local gold = F(W("MONEY_GOLD"), { count = k.g })
  local text = F(W("PAYDAY_GCHAT"), { name = first(k.char), target = target, gold = gold })
  if #on > 0 then
    local who = table.concat(on, ", ")
    if omore > 0 then who = F(W("NAMES_PLUS"), { name = who, count = omore }) end
    text = text .. " " .. F(W("PAYDAY_GCHAT_FROM"), { names = who })
  end
  local hn = mates(k.helpers or EMPTY)
  if #hn > 0 then text = text .. " " .. F(W("PAYDAY_GCHAT_WITH"), { names = table.concat(hn, ", ") }) end
  text = ((S and S.BRAND) or "Revenge Book") .. ": " .. text
  if S and S.Cut then text = S.Cut(text, S.MAX_BYTES or 255) end
  return text
end

local echo                    -- { text, at, how }: the own line waiting to come back
local waiting = {}            -- kills held for the end of the fight or the cooldown: { k, tries }

-- one line for the kill k; how = "auto" | "click". Returns true or false, why ("said", "noguild", "instance",
-- "combat", "lockdown", "cooldown", "empty", ...)
function Pd.Say(k, how)
  if type(k) ~= "table" then return false, "empty" end
  if Pd.Said(k.key, k.t) then return false, "said" end
  local S = ns.Share
  if not B.inGuild() then Pd.Count("say." .. how .. ".noguild"); return false, "noguild" end
  if not Util.IsOpenWorld() then Pd.Count("say." .. how .. ".instance"); return false, "instance" end
  if not (S and S.Send) then return false, "noapi" end
  local text = Pd.Line(k)
  if not text then return false, "empty" end
  local ok, why = S.Send(text, "GUILD")
  if not ok then Pd.Count("say." .. how .. "." .. tostring(why)); return false, why end
  local x = pdb()
  if x then push(x.said, { key = k.key, t = k.t, at = now(), how = how }, Pd.SAID_MAX) end
  Pd.Count("say." .. how .. ".sent")
  echo = { text = text, at = GetTime(), how = how }
  ns:Fire("PAYDAY_SAID", k, how)
  return true
end

local function tryAuto(entry)
  local k = entry.k
  local fresh = Pd.Kill(k.recs and k.recs[1] or k) or k
  fresh.helpers = Pd.Helpers(k.key, k.char, k.t)
  local ok, why = Pd.Say(fresh, "auto")
  if ok or why == "said" or why == "noguild" or why == "instance" or why == "empty" or why == "noapi" then return true end
  entry.tries = (entry.tries or 0) + 1
  if entry.tries >= 3 then Pd.Count("say.auto.gaveup"); return true end
  if why == "cooldown" then
    local A = _G.C_Timer and _G.C_Timer.After
    local S = ns.Share
    local wait = (S and S.Wait and S.Wait() or 10) + 1
    if A then A(wait, function() local okc, done = pcall(tryAuto, entry); if okc and done then waiting[entry] = nil end end) end
  end
  return false     -- combat or lockdown: after the fight (PLAYER_REGEN_ENABLED)
end

local planned = {}            -- kill id -> true while its line waits for SAY_DELAY
function Pd.OnEarned(x)
  if type(x) ~= "table" or x.char ~= B.myFullName() then return end
  local id = tostring(x.key) .. "\t" .. tostring(math.floor((tonumber(x.t) or 0) / Pd.SAME))
  if planned[id] then return end
  planned[id] = true
  local A = _G.C_Timer and _G.C_Timer.After
  local function go()
    planned[id] = nil
    if B.setting("bountyChat") ~= true then return end
    local k = Pd.Kill(x)
    if not k then return end
    local entry = { k = k, tries = 0 }
    local ok, done = pcall(tryAuto, entry)
    if ok and not done then waiting[entry] = true end
    if not ok and ns.ReportError then ns.ReportError(done) end
  end
  if A then A(Pd.SAY_DELAY, go) else go() end
end
ns:On("EARNED_NEW", function(x)
  local ok, err = pcall(Pd.OnEarned, x)
  if not ok and ns.ReportError then ns.ReportError(err) end
end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function()
  for entry in pairs(waiting) do
    local ok, done = pcall(tryAuto, entry)
    if not ok or done then waiting[entry] = nil end
  end
end)

-- the own line came back: the server took it
function Pd.OnGuildChat(_, msg, author)
  if not echo then return end
  if IsSecret(msg) or IsSecret(author) or type(msg) ~= "string" then return end
  if GetTime() - echo.at > Pd.ECHO_WAIT then echo = nil; return end
  local short = Guild.SenderName and Guild.SenderName(author)
  if not short or not (Guild.IsMe and Guild.IsMe(short)) or msg ~= echo.text then return end
  Pd.Count("echo." .. echo.how)
  echo = nil
end
ns:RegisterEvent("CHAT_MSG_GUILD", function(...) pcall(Pd.OnGuildChat, ...) end)

---------------------------------------------------------------------------
-- The list "Cashed" (K9): what this book knows, newest first, one row per kill
---------------------------------------------------------------------------
-- rows { key, name, by, t, g, parts = { { owner, g, state, side } }, helpers, mine = "earned" | "owed" | nil,
-- with = true } at most HEARD_MAX; and the own balance { n, g, paid }
function Pd.History()
  local rows = {}
  local function find(key, by, t)
    for _, r in ipairs(rows) do
      if r.key == key and same(r.by, by) and math.abs(r.t - t) < Pd.SAME then return r end
    end
  end
  local function row(key, name, by, t)
    local r = find(key, by, t)
    if not r then
      r = { key = key, name = name, by = by, t = t, g = 0, parts = {} }
      rows[#rows + 1] = r
    elseif not r.name and name then r.name = name end
    return r
  end
  local bal = { n = 0, g = 0, paid = 0, paidG = 0 }   -- fixer D8: paidG, the gold paid out to you
  local Cl = ns.Claim
  local seenKill = {}
  for _, x in ipairs(Cl and Cl.Earned and Cl.Earned() or EMPTY) do
    if type(x) == "table" and validKey(x.key) and plainName(x.char) and finite(x.t) then
      local r = row(x.key, plainName(x.name) and x.name or nil, x.char, x.t)
      local g = finite(x.g) and math.max(0, math.floor(x.g)) or 0
      r.parts[#r.parts + 1] = { owner = x.owner, g = g, state = x.state, side = "earned" }
      r.g = r.g + g
      r.mine = "earned"
      if x.state ~= "gone" and x.state ~= "declined" then
        local id = r
        if not seenKill[id] then seenKill[id] = true; bal.n = bal.n + 1 end
        bal.g = bal.g + g
        if x.state == "paid" then bal.paid = bal.paid + 1; bal.paidG = bal.paidG + g end
      end
    end
  end
  local Fe = ns.Feud
  for _, c in ipairs(Fe and Fe.Claims and Fe.Claims() or EMPTY) do
    if type(c) == "table" and validKey(c.key) and plainName(c.by) and finite(c.t) then
      local r = row(c.key, plainName(c.name) and c.name or nil, c.by, c.t)
      local g = finite(c.g) and math.max(0, math.floor(c.g)) or 0
      r.parts[#r.parts + 1] = { owner = c.char or B.myFullName(), g = g, state = c.state, side = "owed", claim = c }
      r.g = r.g + g
      r.mine = r.mine or "owed"
      -- 1.10.0 debts: what you paid out yourself (the second half of the own balance)
      if c.state == "paid" then bal.out = (bal.out or 0) + 1; bal.outG = (bal.outG or 0) + g end
    end
  end
  local x = pdb()
  for _, e in ipairs(x and x.heard or EMPTY) do
    local r = find(e.key, e.by, e.t)
    if r then
      if e.with then r.with = true end
      -- the poster's part of a heard kill is added when the own lists do not have it (another poster)
      if not r.mine then r.g = math.max(r.g, e.g or 0) end
    else
      r = row(e.key, e.name, e.by, e.t)
      r.g = e.g or 0
      r.parts[1] = { owner = e.owner, g = e.g or 0, n = e.n, side = "heard", ow = e.ow }
      r.with = e.with
      r.via = e.via
    end
  end
  -- 1.10.0 debts: a heard kill whose poster's receipt P came in is paid out here too (Debt.lua; without it as before)
  local Dt = ns.Debt
  for _, r in ipairs(rows) do
    r.helpers = Pd.Helpers(r.key, r.by, r.t)
    -- fix L9: only the share of each poster whose receipt came counts as paid out (a part of its own, "paid"); the row
    -- and the heard part are "paid" only when every poster of the kill paid
    if not r.mine and Dt and Dt.Receipts then
      local ok, recs = pcall(Dt.Receipts, r.key, r.by, r.t)
      local hp
      for _, p in ipairs(r.parts) do if p.side == "heard" then hp = p end end
      if ok and type(recs) == "table" and #recs > 0 and hp then
        local posters = type(hp.ow) == "table" and #hp.ow > 0 and hp.ow or { hp.owner }
        local all = true
        for _, c in ipairs(posters) do
          local got = false
          for _, rc in ipairs(recs) do if same(rc.by, c) then got = true; break end end
          if not got then all = false; break end
        end
        if all then
          r.paid = recs[1]
          hp.state = "paid"
        else
          for _, rc in ipairs(recs) do r.parts[#r.parts + 1] = { owner = rc.by, g = rc.g, state = "paid", side = "receipt" } end
        end
      end
    end
  end
  table.sort(rows, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
  while #rows > Pd.HEARD_MAX do table.remove(rows) end
  return rows, bal
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
ns:On("READY", function()
  local d = db()
  if not d then return end
  Pd.Sanitize(d, now())
end)
