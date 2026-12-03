-- DeathNote - Ranking.lua (1.9.0 overview, U16)
-- The ranking with guild and friends: everybody with the book who shares his rank, and me. Data, wire and rules
-- only; the Rap Sheet's view "Ranking" (UI.lua) reads Ranking.List and listens to RANKING_UPDATED.
--
-- What goes out: only the own standing, nothing else of the rap sheet: rank (1..10), path (one of the four or none),
-- the sum of the points and the notches (Ledger.RankCard). No kills, no victims, no single accounts, nothing passed
-- on. Message G (Sync.lua P.EncodeRank): to the guild and by whisper to the friends who answered in this session;
-- once a session after the login (SEND_DELAY; it asks the others with the mark "a"), again when the rank or a notch
-- changes, and in reply to a newcomer's question (fixer E1: at most one G per WINDOW, the newest standing; see Rk.Want).
-- Switch ledger.shareRank (House Rules, sheet Guild, page 1), on by default; off, or the rap sheet off: nothing is sent, and a
-- withdrawal (tier 0) takes the own row off the others' lists at once (else it falls out after DAYS); a standing
-- sent in an earlier session is taken back at the next login (ranking.out).
-- Receiving (Sync.lua apply, sender checked like every message): only from guild or friends, the values in bounds
-- (the tier must be the one the sum gives, the notches too), at most one G per sender in GAP seconds (a withdrawal
-- is never held back), at most MAX rows, a row not heard for DAYS days goes. 1.8.0 drops G as an unknown type, silently.
--
-- Data, account-wide, additive (older versions keep the unknown table untouched):
--   DeathNoteDB.ranking = { rows = { [lower-case full name] = { name, tier, path, total, notch, t, src } },
--                           out = { [lower-case own full name] = true } or nil }
-- Never in "Back up book", never in another message of the book.

local ADDON, ns = ...
local Util = ns.Util
local Guild = ns.Guild
if type(Guild) ~= "table" or type(Guild.Bridge) ~= "table" then return end

local B, P = Guild.Bridge, Guild.Proto
local IsSecret, Str = Util.IsSecret, Util.Str

local Rk = {}
ns.Ranking = Rk
local Ext = {}
Guild.RankExt = Ext

Rk.MAX = 200            -- rows kept
Rk.DAYS = 30            -- a row not heard for this long goes
Rk.GAP = 20             -- seconds: one G per sender (fixer E1: shorter than WINDOW, so an honest standing always comes in)
Rk.SEND_DELAY = 30      -- seconds after the login before the own G goes out
-- fixer E1 (1.9.0): the sender sends at most one G per WINDOW (a withdrawal never waits); what comes in between (a new
-- rank, a reply) waits for the end of the window and goes out once with the newest standing. A newcomer's G asks (the
-- mark "a"); everybody who has not been heard by him yet answers once, REPLY_MIN to REPLY_MAX seconds later (one
-- answer covers every newcomer of the window: the guild channel reaches all). A reply never asks: no cascade.
Rk.WINDOW = 30
Rk.REPLY_MIN, Rk.REPLY_MAX = 2, 8
Rk.HEARD = Rk.SEND_DELAY - 5   -- an asker is online since at least this long before his G: a G of mine after that reached him
-- final fix G5 (1.9.0): one answer per asker in ASK_EVERY seconds, however often he asks (an honest book asks once a login)
Rk.ASK_EVERY = 600
Rk.PATHS = { r = true, e = true, j = true, s = true }

local function now() return time() end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function db()
  local S = ns.Store
  local d = S and S.DB and S.DB()
  if type(d) ~= "table" then return nil end
  if type(d.ranking) ~= "table" or type(d.ranking.rows) ~= "table" then d.ranking = { rows = {} } end
  return d.ranking
end
local function setting()
  local S = ns.Store
  return not (S and S.Setting and S.Setting("ledger.shareRank") == false)
end
-- the own standing that may go out (nil: nothing to share)
function Rk.Card()
  if not setting() then return nil end
  local Lg = ns.Ledger
  return Lg and Lg.RankCard and Lg.RankCard() or nil
end
Rk.Sharing = function() return Rk.Card() ~= nil end

---------------------------------------------------------------------------
-- Checks of a received standing
---------------------------------------------------------------------------
-- true when tier and notch are the ones the sum gives (one book, one rule)
function Rk.Consistent(tier, total, notch)
  local Lg, R = ns.Ledger, ns.Ranks
  if not (Lg and Lg.Tier and R and R.Notch) then return false end
  if not (finite(total) and total >= 0) then return false end
  return (Lg.Tier(total)) == tier and (R.Notch(total)) == notch
end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------
local sent = { sig = nil, guildAt = nil, at = nil, friends = {} }   -- this session (at: the last standing sent anywhere)
Rk.sent = sent
local pending = { timer = false, all = false, ask = false, onlyChange = nil }   -- fixer E1: what waits for the window
Rk.pending = pending
local function sigOf(c) return c and table.concat({ c.tier, c.path or "-", c.notch }, "\1") or "off" end

local function sendGuild(text)
  if B.inGuild() and B.canSendGuild() and B.guildList() then
    if B.enqueue(text, "G") then sent.guildAt = now(); return true end
  end
  return false
end

local function sendFriends(text, only)
  local F = ns.Friends
  if not (F and F.SendTo and F.MemberList) then return 0 end
  local n = 0
  for _, m in ipairs(F.MemberList()) do
    if (not only or m.full == only) and F.SendTo(m.full, text, "G") then n = n + 1; sent.friends[m.full] = true end
  end
  return n
end
-- d.out[lower-case own name] = true while a standing of this char may still stand at the others (sent in this or an
-- earlier session and not taken back yet): the switch off at the next login still sends the withdrawal, once
local function wasOut(me)
  local d = db()
  return d ~= nil and type(d.out) == "table" and d.out[me:lower()] == true
end
local function markOut(me, on)
  local d = db()
  if not d then return end
  if on then
    if type(d.out) ~= "table" then d.out = {} end
    d.out[me:lower()] = true
  elseif type(d.out) == "table" then
    d.out[me:lower()] = nil
    if next(d.out) == nil then d.out = nil end
  end
end
-- the own standing (or the withdrawal) to guild and friends; to = "all" | "guild" | a friend's list name; ask: the G
-- after the login asks the others for theirs (fixer E1)
function Rk.Send(to, ask)
  local c = Rk.Card()
  local me = B.myFullName()
  if not me then return false end
  local text
  if c then
    text = P.EncodeRank(me, c.tier, c.path, c.total, c.notch, now(), ask)
  else
    -- nothing was sent (in this session or before): nothing to take back (a book that does not share asks nothing
    -- either: it hears the others' G after their login and on their changes)
    if (sent.sig == nil or sent.sig == "off") and not wasOut(me) then return false end
    text = P.EncodeRank(me, 0, nil, 0, 0, now())
  end
  if not text then return false end
  sent.sig = sigOf(c)
  local ok = false
  if to == nil or to == "all" or to == "guild" then ok = sendGuild(text) or ok end
  if to == nil or to == "all" then ok = (sendFriends(text) > 0) or ok
  elseif to ~= "guild" then ok = (sendFriends(text, to) > 0) or ok end
  if c and ok then markOut(me, true); sent.at = now() elseif not c and ok then markOut(me, false) end
  return ok
end
-- fixer E1: the window. A standing waits until WINDOW seconds after the last one (and at least minDelay), then goes out
-- once with the newest values; a mere change that came back to what was sent is dropped then.
local function after(sec, fn)
  local T = _G.C_Timer
  if sec > 0 and T and T.After then T.After(sec, fn) else fn() end
end
function Rk.Flush()
  pending.timer = false
  local all, ask, onlyChange = pending.all, pending.ask, pending.onlyChange
  pending.all, pending.ask, pending.onlyChange = false, false, nil
  if onlyChange and sigOf(Rk.Card()) == sent.sig then return false end
  local ok = Rk.Send(all and "all" or "guild", ask)
  ns:Fire("RANKING_UPDATED")
  return ok
end
function Rk.Want(scope, ask, change, minDelay)
  pending.all = pending.all or scope == "all"
  pending.ask = pending.ask or (ask and true or false)
  if change then
    if pending.onlyChange == nil then pending.onlyChange = true end
  else
    pending.onlyChange = false
  end
  if pending.timer then return end
  local wait = sent.at and math.max(0, sent.at + Rk.WINDOW - now()) or 0
  wait = math.max(wait, minDelay or 0)
  pending.timer = true
  after(wait, function() local ok, err = pcall(Rk.Flush); if not ok and ns.ReportError then ns.ReportError(err) end end)
end
-- a change of rank, notch or switch: out once (the same standing never twice), after the window; a withdrawal at once
function Rk.Changed()
  local c = Rk.Card()
  -- before the G after the login nothing goes (it carries the newest standing anyway); a withdrawal does
  if c and not Rk.started then return end
  if sigOf(c) == sent.sig and not pending.timer then return end
  if not c then Rk.Send("all"); ns:Fire("RANKING_UPDATED"); return end
  Rk.Want("all", false, true)
end

---------------------------------------------------------------------------
-- Receiving (Sync.lua apply: kind G, the sender checked)
---------------------------------------------------------------------------
local lastFrom = {}
function Ext.apply(ctx, m, short, full, t)
  local d = db()
  if not d then return end
  local key = type(m.by) == "string" and m.by:lower() or nil
  if not key then return end
  local src = ctx and ctx.src == "friends" and "friends" or "guild"
  -- a withdrawal only takes a row away: never throttled (the switch off right after the login G must arrive), no reply
  if m.tier == 0 then
    if d.rows[key] then d.rows[key] = nil; lastFrom[key] = nil; ns:Fire("RANKING_UPDATED") end
    return
  end
  if lastFrom[key] and t - lastFrom[key] < Rk.GAP then return end
  lastFrom[key] = t
  do
    if not Rk.Consistent(m.tier, m.total, m.notch) then return end
    local row = d.rows[key]
    if not row then
      local n = 0
      for _ in pairs(d.rows) do n = n + 1 end
      if n >= Rk.MAX then Rk.Prune(true) end
      row = {}
      d.rows[key] = row
    end
    row.name, row.tier, row.path, row.total, row.notch, row.t, row.src = m.by, m.tier, m.path, m.total, m.notch, t, src
    ns:Fire("RANKING_UPDATED")
  end
  if m.ask then Rk.Answer(src, short, full, t) end
end
-- fixer E1: the answer to a newcomer's question. Guild: once, a few seconds later, after the window, unless a G of mine
-- went out while he was online already (he has it). Friends: by whisper, once a session per friend (as before).
-- Final fix G5: at most one answer per asker in ASK_EVERY seconds. G6: the whispered answer counts for the window, so a
-- change right after it waits (the friend's throttle GAP would drop it) and goes out once with the newest standing.
local askedAt = {}
Rk.askedAt = askedAt
function Rk.Answer(src, short, full, t)
  local c = Rk.Card()
  if not c then return end
  local who = type(full) == "string" and full:lower() or (type(short) == "string" and short:lower()) or nil
  local at = now()
  if who and askedAt[who] and at - askedAt[who] < Rk.ASK_EVERY then return end
  if src == "guild" then
    if sent.guildAt and sent.guildAt > (t or now()) - Rk.HEARD then return end
    if who then askedAt[who] = at end
    Rk.Want("guild", false, false, Rk.REPLY_MIN + math.random() * (Rk.REPLY_MAX - Rk.REPLY_MIN))
  elseif not sent.friends[full] and not sent.friends[short] then
    for _, mm in ipairs(ns.Friends and ns.Friends.MemberList and ns.Friends.MemberList() or {}) do
      if mm.full == full or mm.name == short or mm.full == short then
        if who then askedAt[who] = at end
        if sendFriends(P.EncodeRank(B.myFullName(), c.tier, c.path, c.total, c.notch, now()), mm.full) > 0 then
          sent.at = now()
        end
        break
      end
    end
  end
end
-- final fix G4 (1.9.0): a friend who became live after the G of the login (the hello to friends comes 22 to 40 s after
-- the login, its answer later) gets that G once, with the question, so both sides know each other in this session.
-- Before the G of the login nothing: that G reaches every friend live by then.
function Rk.FriendLive(name)
  if not Rk.started or type(name) ~= "string" or sent.friends[name] then return false end
  if pending.timer and pending.all then return false end   -- the waiting G goes to every live friend anyway
  local c = Rk.Card()
  local me = B.myFullName()
  if not (c and me) then return false end
  local text = P.EncodeRank(me, c.tier, c.path, c.total, c.notch, now(), true)
  if text and sendFriends(text, name) > 0 then sent.at = now(); markOut(me, true); return true end
  return false
end

-- drops rows not heard for DAYS days, broken ones, and (force) the oldest beyond MAX
function Rk.Prune(force)
  local d = db()
  if not d then return end
  local t = now()
  if d.out ~= nil then
    if type(d.out) ~= "table" then d.out = nil
    else for k, v in pairs(d.out) do if type(k) ~= "string" or v ~= true then d.out[k] = nil end end end
  end
  local list = {}
  for k, r in pairs(d.rows) do
    local ok = type(k) == "string" and type(r) == "table" and type(r.name) == "string" and not IsSecret(r.name)
      and finite(r.tier) and r.tier >= 1 and r.tier <= 10 and finite(r.total) and r.total >= 0 and finite(r.t)
      and t - r.t <= Rk.DAYS * 86400 and (r.path == nil or Rk.PATHS[r.path]) and finite(r.notch) and r.notch >= 0
    if ok then list[#list + 1] = k else d.rows[k] = nil end
  end
  local cap = force and (Rk.MAX - 1) or Rk.MAX
  if #list > cap then
    table.sort(list, function(a, b) return d.rows[a].t < d.rows[b].t end)
    for i = 1, #list - cap do d.rows[list[i]] = nil end
  end
end

-- the ranking: rows of guild and friends (src "all" | "guild" | "friends") and me, the most points first;
-- returns list, myPlace
function Rk.List(src)
  local d = db()
  local out = {}
  local myName = B.myFullName()
  local meKey = myName and myName:lower()
  if d then
    for k, r in pairs(d.rows) do
      if k ~= meKey and (src == nil or src == "all" or r.src == src) and type(r) == "table" and finite(r.total) then
        out[#out + 1] = { name = r.name, tier = r.tier, path = r.path, total = r.total, notch = r.notch, t = r.t, src = r.src }
      end
    end
  end
  local Lg = ns.Ledger
  local mine = Lg and Lg.RankCard and Lg.RankCard()
  local me
  if mine then
    me = { name = myName or "?", tier = mine.tier, path = mine.path, total = mine.total, notch = mine.notch, me = true }
    out[#out + 1] = me
  end
  table.sort(out, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return tostring(a.name) < tostring(b.name)
  end)
  local place
  for i, r in ipairs(out) do r.place = i; if r.me then place = i end end
  return out, place
end

---------------------------------------------------------------------------
-- Start and events
---------------------------------------------------------------------------
ns:On("READY", function()
  pcall(Rk.Prune)
  if C_Timer and C_Timer.After then
    -- fixer E1: the G after the login asks the others for theirs (through the window like every standing)
    C_Timer.After(Rk.SEND_DELAY, function()
      Rk.started = true
      local ok, err = pcall(Rk.Want, "all", true)
      if not ok and ns.ReportError then ns.ReportError(err) end
    end)
  end
end)
ns:On("FRIEND_LIVE", function(name)
  local ok, err = pcall(Rk.FriendLive, name)
  if not ok and ns.ReportError then ns.ReportError(err) end
end)
for _, ev in ipairs({ "REPUTE_RANK", "REPUTE_NOTCH" }) do
  ns:On(ev, function() local ok, err = pcall(Rk.Changed); if not ok and ns.ReportError then ns.ReportError(err) end end)
end
ns:On("SETTINGS_CHANGED", function() local ok, err = pcall(Rk.Changed); if not ok and ns.ReportError then ns.ReportError(err) end end)
