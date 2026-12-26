-- DeathNote - Debt.lua (1.10.0 debts)
-- Bounty debts: what the poster owes after a kill, how a payment is booked and who hears of it. Data, wire and rules
-- only: no visible text here, the screen (DebtUI.lua) listens to the events below.
--
-- The one way of booking is Claim.Pay(claim, how) (Claim.lua): "paid" with every rule of the click, then DEBT_PAID.
-- Three ways lead there: the click "Mark as paid" (how = "hand"), a letter with gold to the shooter (how = "mail",
-- booked only at MAIL_SEND_SUCCESS) and a trade with him (how = "trade", booked only when the client says the trade is
-- complete). The book never moves gold and never presses a button for the player. Booked by itself only with the full
-- name of the shooter (never half a name, never another realm), never a second time; a sum too small books nothing and
-- says so. "Open again" undoes every booking. Which debts a sum pays is one rule for both sides (Debt.Next): the poster's
-- book and the shooter's (RealmBounty.Incoming) lay the same gold on the same debts.
--
-- The receipt P (Sync.lua): after DEBT_PAID the payer's book tells guild and the shooter (whisper when he is a friend):
-- key, payer (the sender, his own payment only), kill time, shooter, gold, way. The answer to a hello repeats the own
-- payments of the last ANSWER_DAYS days, at most ANSWER_MAX. Receiving: per sender at most IN_MAX in IN_WINDOW; the
-- shooter takes it only for his own record of that poster and kill (DEBT_RECEIVED once); anyone else only for a kill it
-- heard itself (Payday heard: V of the shooter) where the sender stood among the posters (DEBT_HEARD). Nothing that
-- passes on the debts of others: a third party only counts what it heard (V without a receipt is open).
--
-- Data, account-wide, additive (older versions keep the unknown table untouched):
--   DeathNoteDB.debts = { heard = { { key, by, to, t, g, how, at } } }  receipts of others heard: by = payer,
--                       to = shooter; newest first, at most HEARD_MAX, DAYS days
--   DeathNoteDB.claims[i].how, .pa, .rd (Claim.lua sanitizes): the way and time of the payment, the day reminded last
--   DeathNoteDB.earned[i].how, .pa: the way and time the poster named; .got, .as (RealmBounty.lua): gold that came in was
--                       laid on this record, .as = on a guess
--   DeathNoteDB.probe.debt     counters (sent and received, dropped per reason, bookings per way, API found)

local ADDON, ns = ...
local Util = ns.Util
local Guild = ns.Guild
if type(Guild) ~= "table" or type(Guild.Bridge) ~= "table" then return end

local B, P, C = Guild.Bridge, Guild.Proto, Guild.C
local IsSecret = Util.IsSecret

local Debt = {}
ns.Debt = Debt
local Ext = {}
Guild.DebtExt = Ext

Debt.DAYS = 30
Debt.HEARD_MAX = 100
Debt.REMIND_AGE = 86400       -- a debt is reminded of once it is a day old
Debt.ANSWER_DAYS = 7          -- own payments repeated in the answer to a hello
Debt.ANSWER_MAX = 5
Debt.IN_MAX = 6               -- P taken per sender in IN_WINDOW seconds
Debt.IN_WINDOW = 60
Debt.SAME = 120               -- one kill on two clocks
Debt.NAME_MAX = 64
Debt.TRADE_KEEP = 3           -- seconds a closed trade waits for the client's word that it is complete

local EMPTY = {}
local function now() return time() end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function plainName(s)
  return not IsSecret(s) and type(s) == "string" and s ~= "" and #s <= Debt.NAME_MAX and not s:find("[%c|]")
end
local function db() return ns.Store and ns.Store.DB and ns.Store.DB() or nil end
local function firstOf(s) local f = type(s) == "string" and s:match("^([^%s%-]+)"); return f and f:lower() or nil end
local function same(a, b)
  local Pd = ns.Payday
  if Pd and Pd.Same then return Pd.Same(a, b) end
  return a == b
end
local function mine(c) return c ~= nil and (c == B.myFullName() or Guild.IsOwnChar(c)) end
local function dayOf(t) return math.floor(t / 86400) end
local function validKey(k) return type(k) == "string" and not IsSecret(k) and P.ValidKey(k) ~= nil end

---------------------------------------------------------------------------
-- Probe (probe.debt): session counters, added to DeathNoteDB.probe.debt at logout and by /dn probe
---------------------------------------------------------------------------
local counts = {}
function Debt.Count(name, n)
  if type(name) ~= "string" then return end
  counts[name] = (counts[name] or 0) + (n or 1)
end
function Debt.Flush()
  local d = db()
  if not d then return nil end
  if type(d.probe) ~= "table" then d.probe = {} end
  local p = d.probe.debt
  if type(p) ~= "table" then p = {}; d.probe.debt = p end
  for k, v in pairs(counts) do p[k] = (finite(p[k]) and p[k] or 0) + v end
  counts = {}
  return p
end
Debt.ProbeSnapshot = Debt.Flush
function Debt.Session() return counts end
ns:RegisterEvent("PLAYER_LOGOUT", function() pcall(Debt.Flush) end)

---------------------------------------------------------------------------
-- Stored data
---------------------------------------------------------------------------
local function ddb()
  local d = db()
  if not d then return nil end
  if type(d.debts) ~= "table" then d.debts = {} end
  if type(d.debts.heard) ~= "table" then d.debts.heard = {} end
  return d.debts
end
Debt.DB = ddb

local HOW = { mail = true, trade = true, hand = true }
function Debt.Sanitize(d, t)
  if type(d) ~= "table" then return end
  if d.debts ~= nil and type(d.debts) ~= "table" then d.debts = nil end
  local x = d.debts
  if not x then return end
  for k in pairs(x) do if k ~= "heard" then x[k] = nil end end
  if x.heard ~= nil and type(x.heard) ~= "table" then x.heard = nil end
  local list = x.heard
  if not list then return end
  local keep = {}
  for k, e in pairs(list) do
    if type(k) == "number" and type(e) == "table" and validKey(e.key) and plainName(e.by) and plainName(e.to)
      and finite(e.t) and e.t >= t - Debt.DAYS * 86400 and e.t <= t + C.FUTURE and finite(e.g) and e.g >= 1
      and e.g <= C.BOUNTY_GOLD_MAX and HOW[e.how] then
      e.t, e.g = math.floor(e.t), math.floor(e.g)
      if e.at ~= nil and not finite(e.at) then e.at = nil end
      keep[#keep + 1] = e
    end
  end
  for k in pairs(list) do list[k] = nil end
  table.sort(keep, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
  for i = 1, math.min(#keep, Debt.HEARD_MAX) do list[i] = keep[i] end
end

---------------------------------------------------------------------------
-- The own debts (claims of Feud.lua on own bounties) and what is owed to me (Claim.Earned)
---------------------------------------------------------------------------
local function claims()
  local Fe, RB = ns.Feud, ns.RealmBounty
  local list = Fe and Fe.Claims and Fe.Claims() or EMPTY
  -- the debts of the realm bounties (via = "realm"; also after the player stopped taking part) stand in the same book
  local more = RB and RB.Claims() or EMPTY
  if #more == 0 then return list end
  local out = {}
  for _, c in ipairs(list) do out[#out + 1] = c end
  for _, c in ipairs(more) do out[#out + 1] = c end
  return out
end

-- the open debts, oldest first; sum of gold; number of people owed
function Debt.Owed()
  local out = {}
  for _, c in ipairs(claims()) do
    if type(c) == "table" and c.state == "open" and finite(c.t) and finite(c.g) then out[#out + 1] = c end
  end
  table.sort(out, function(a, b) if a.t ~= b.t then return a.t < b.t end return tostring(a.by) < tostring(b.by) end)
  local sum, people, seen = 0, 0, {}
  for _, c in ipairs(out) do
    sum = sum + math.max(0, math.floor(c.g))
    local f = tostring(c.by)
    if not seen[f] then seen[f] = true; people = people + 1 end
  end
  return out, sum, people
end

-- what is owed to me: records still waiting (sent, open), sum, people
function Debt.OwedToMe()
  local Cl = ns.Claim
  local out, sum, people, seen = {}, 0, 0, {}
  for _, x in ipairs(Cl and Cl.Earned and Cl.Earned() or EMPTY) do
    if type(x) == "table" and (x.state == "sent" or x.state == "open") and finite(x.g) then
      out[#out + 1] = x
      sum = sum + math.max(0, math.floor(x.g))
      local f = tostring(x.owner)
      if not seen[f] then seen[f] = true; people = people + 1 end
    end
  end
  return out, sum, people
end

-- the open debts to one shooter (the full name exactly), oldest first
function Debt.OwedTo(name)
  local out = {}
  if not plainName(name) then return out end
  local low = name:lower()
  for _, c in ipairs((Debt.Owed())) do
    if type(c.by) == "string" and c.by:lower() == low then out[#out + 1] = c end
  end
  return out
end

-- the own tally: paid out (count, gold), open (count, oldest kill time)
function Debt.OwnTally()
  local n, g, open, oldest = 0, 0, 0, nil
  for _, c in ipairs(claims()) do
    if type(c) == "table" and finite(c.g) then
      if c.state == "paid" then n = n + 1; g = g + math.max(0, math.floor(c.g))
      elseif c.state == "open" and finite(c.t) then
        open = open + 1
        if not oldest or c.t < oldest then oldest = c.t end
      end
    end
  end
  return { n = n, g = g, open = open, oldest = oldest }
end

---------------------------------------------------------------------------
-- Booking
---------------------------------------------------------------------------
-- the one way (Claim.Pay); true when booked
function Debt.Pay(c, how)
  local Cl = ns.Claim
  if type(c) == "table" and c.via == "realm" then return ns.RealmBounty ~= nil and ns.RealmBounty.Pay(c, how) end
  if not (Cl and Cl.Pay) or type(c) ~= "table" then return false end
  return Cl.Pay(c, how)
end

-- The debt that `gold` pays next, out of a list (claims or records between the same two people), and its place in the
-- list. The rule is that of 1.10.0: the oldest one the gold covers. Only where debts of guild and friends meet debts of
-- the bounties in reach (mixed = Debt.Mixed(...) of the whole list, asked once per payment) their times come from different
-- clocks: then the one of exactly this sum goes first, else guild and friends before those in reach, each the oldest first.
function Debt.Mixed(...)
  local realm, guild = false, false
  for i = 1, select("#", ...) do
    for _, c in ipairs((select(i, ...))) do if c.via == "realm" then realm = true else guild = true end end
  end
  return realm and guild
end
local function before(a, b, mixed)
  local x, y = a.via == "realm" and 1 or 0, b.via == "realm" and 1 or 0
  if mixed and x ~= y then return x < y end
  if a.t ~= b.t then return a.t < b.t end
  if x + y == 0 and not mixed then return false end      -- (the same second: the order of the list, as in 1.10.0)
  return tostring(a.key) < tostring(b.key)
end
function Debt.Next(list, gold, mixed)
  local best, at, exact
  for i, c in ipairs(list) do
    local g = math.max(0, math.floor(c.g))
    if g <= gold then
      local e = mixed and g == gold or false
      if not best or (e and not exact) or (e == exact and before(c, best, mixed)) then best, at, exact = c, i, e end
    end
  end
  return best, at
end

-- a payment of `gold` whole gold to `to` (as the player typed or the client named it) the way `how`: the open debts to
-- exactly that name, in the order of Debt.Next, as long as the gold covers one. Returns the booked claims and, when nothing was
-- booked though debts are open, the oldest one (the screen asks: "30g sent, 50g open: mark as paid?").
-- prep = a claim the book prepared the letter for: it goes first.
function Debt.Book(to, gold, how, prep)
  local booked = {}
  if IsSecret(to) or IsSecret(gold) or not plainName(to) or not finite(gold) or gold < 1 or not HOW[how] then
    return booked, nil, "args"
  end
  -- fix N6 (P3): spaces as typed (doubled, at the ends) count once; the own realm the client may add is the same char
  to = to:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  local own = Util.OwnRealm and Util.OwnRealm()
  if type(own) == "string" and own ~= "" then
    local base, realm = to:match("^(.-)%-([^%-]+)$")
    if base and realm and realm:gsub("[%s']", ""):lower() == own:lower() then to = base end
  end
  if to == "" then return booked, nil, "args" end
  -- another realm (Name-Realm) or half a name: never by itself
  if to:find("-", 1, true) then Debt.Count("book.realm"); return booked, nil, "realm" end
  local list = Debt.OwedTo(to)
  if #list == 0 then
    -- half a name ("Anna" for "Anna Wurst"): only by hand; the screen names it
    if not to:find(" ", 1, true) then
      for _, c in ipairs((Debt.Owed())) do
        if firstOf(c.by) == firstOf(to) then Debt.Count("book.half"); return booked, c, "half" end
      end
    end
    return booked, nil, "none"
  end
  local left, ask, mixed = math.floor(gold), list[1], Debt.Mixed(list)
  local c, at
  for i, x in ipairs(list) do
    if x == prep then ask = x; if x.g <= left then c, at = x, i end; break end
  end
  if not c then c, at = Debt.Next(list, left, mixed) end
  while c do
    table.remove(list, at)
    if Debt.Pay(c, how) then booked[#booked + 1] = c; left = left - math.max(0, math.floor(c.g)) end
    c, at = Debt.Next(list, left, mixed)
  end
  if #booked == 0 then Debt.Count("book.short"); return booked, ask, "short" end
  Debt.Count("book." .. how, #booked)
  return booked, nil, nil, left
end

---------------------------------------------------------------------------
-- The receipt P
---------------------------------------------------------------------------
local function sendP(c)
  local me = B.myFullName()
  -- only the char that posted may say it paid (the sender is checked); another own char's debt goes without P
  if not me or c.char ~= me or not plainName(c.by) or not validKey(c.key) then Debt.Count("unsent.P.char"); return false end
  local text = P.EncodePaid(c.key, me, c.t, c.by, math.max(1, math.min(C.BOUNTY_GOLD_MAX, math.floor(c.g))), c.how or "hand")
  if not text then return false end
  local sent = false
  if B.inGuild() and B.canSendGuild() and B.guildList() then
    local ok, why = B.enqueue(text, "P")
    if ok or why == "dup" then sent = true; Debt.Count("sent.P.guild") end
  end
  local F = ns.Friends
  local f = F and F.FriendOf and F.FriendOf(c.by)
  if f and F.SendTo and F.SendTo(f.name, text, "P") then sent = true; Debt.Count("sent.P.friend") end
  return sent
end
Debt.SendReceipt = sendP

ns:On("DEBT_PAID", function(c, how)
  if type(c) ~= "table" or c.via == "realm" then return end   -- (RealmBounty.lua has its own receipt)
  local ok, err = pcall(sendP, c)
  if not ok and ns.ReportError then ns.ReportError(err) end
end)

-- the answer to a hello: the own payments of the last ANSWER_DAYS days (the receivers drop repeats quietly)
function Ext.answer(ctx, send)
  local me = B.myFullName()
  if not me then return end
  local t0 = now() - Debt.ANSWER_DAYS * 86400
  local n = 0
  for _, c in ipairs(claims()) do
    if n >= Debt.ANSWER_MAX then break end
    if type(c) == "table" and c.via ~= "realm" and c.state == "paid" and c.char == me and finite(c.pa) and c.pa >= t0 and finite(c.g)
      and c.g >= 1 then
      local text = P.EncodePaid(c.key, me, c.t, c.by, math.min(C.BOUNTY_GOLD_MAX, math.floor(c.g)), c.how or "hand")
      if text then
        local ok, why = send(text, "P")
        if ok or why == "dup" then n = n + 1; Debt.Count("answer.P") end
      end
    end
  end
end

-- per sender at most IN_MAX P in IN_WINDOW
local function mayTake(ctx, who, t)
  local f = ctx.fresh
  if type(f) ~= "table" or type(who) ~= "string" then return false end
  local s = f[who]
  if not s then s = { at = t, n = 0, w = 0 }; f[who] = s end
  if not s.dpAt or t - s.dpAt > Debt.IN_WINDOW or t < s.dpAt then s.dpAt, s.dpN = t, 0 end
  if s.dpN >= Debt.IN_MAX then return false end
  s.dpN = s.dpN + 1
  return true
end
local function drop(ctx, why)
  Debt.Count("drop." .. why)
  local st = ctx and ctx.stats
  if type(st) == "table" then st.dropped = (st.dropped or 0) + 1; st.lastReason = "paid " .. why end
end

-- the receipt that someone paid shooter for key at t (any payer, or only `payer`), or nil
function Debt.PaidFor(key, shooter, t, payer)
  local x = ddb()
  for _, e in ipairs(x and x.heard or EMPTY) do
    if e.key == key and same(e.to, shooter) and finite(e.t) and math.abs(e.t - t) < Debt.SAME
      and (payer == nil or same(e.by, payer)) then
      return e
    end
  end
  return nil
end

-- every receipt heard for the kill of key by shooter at t (one per payer), a new table
function Debt.Receipts(key, shooter, t)
  local out = {}
  local x = ddb()
  for _, e in ipairs(x and x.heard or EMPTY) do
    if e.key == key and same(e.to, shooter) and finite(e.t) and math.abs(e.t - t) < Debt.SAME then out[#out + 1] = e end
  end
  return out
end

-- the heard kill (Payday heard) of key by shooter at t where payer stood among the posters, or nil
local function heardKill(key, shooter, t, payer)
  local Pd = ns.Payday
  local x = Pd and Pd.DB and Pd.DB()
  for _, e in ipairs(x and x.heard or EMPTY) do
    if e.key == key and same(e.by, shooter) and finite(e.t) and math.abs(e.t - t) < Debt.SAME then
      if same(e.owner, payer) then return e end
      for _, c in ipairs(type(e.ow) == "table" and e.ow or EMPTY) do if same(c, payer) then return e end end
    end
  end
  return nil
end

local function applyShooter(ctx, m)
  local Cl = ns.Claim
  local list = Cl and Cl.Earned and Cl.Earned() or EMPTY
  local x
  for _, y in ipairs(list) do
    if type(y) == "table" and (y.key == m.key or y.full == m.key) and y.owner == m.by and y.char == m.shooter
      and finite(y.t) and math.abs(y.t - m.t) < 60 then
      x = y; break
    end
  end
  if not x then drop(ctx, "unknown"); return end
  Debt.Count("recv.P.mine")
  local old = x.state
  if old ~= "paid" then
    -- the poster's own word (sender checked): as his receipt Q "paid"
    x.state, x.at, x.pa = "paid", now(), now()
    if Cl.Rewait then pcall(Cl.Rewait) end
    ns:Fire("EARNED_CHANGED", x, old)
  end
  if x.how == nil then
    x.how = m.how
    x.pa = x.pa or now()
    ns:Fire("DEBT_RECEIVED", x, m.how)
  end
  local RB = ns.RealmBounty
  if RB and RB.Named then RB.Named(x) end   -- (gold that came in may have been laid on another record of this sum)
end

local function applyHeard(ctx, m)
  local e = heardKill(m.key, m.shooter, m.t, m.by)
  if not e then drop(ctx, "unknown"); return end
  if Debt.PaidFor(m.key, m.shooter, m.t, m.by) then Debt.Count("recv.P.repeat"); return end
  local x = ddb()
  if not x then return end
  local rec = { key = m.key, by = m.by, to = m.shooter, t = math.floor(m.t), g = math.floor(m.g), how = m.how, at = now() }
  table.insert(x.heard, 1, rec)
  Debt.Sanitize(db(), now())
  Debt.Count("recv.P.heard")
  -- N5: the chronicle line "cashed" of this kill says "paid" (the same line, nothing twice)
  local GL = ns.GuildLog
  -- (L9: only once every poster of the kill paid)
  local all = true
  local recs = Debt.Receipts(m.key, m.shooter, m.t)
  local posters = type(e.ow) == "table" and #e.ow > 0 and e.ow or { e.owner }
  for _, c in ipairs(posters) do
    local got = false
    for _, rc in ipairs(recs) do if same(rc.by, c) then got = true; break end end
    if not got then all = false; break end
  end
  if all and GL and GL.MarkPaid then pcall(GL.MarkPaid, m.key, m.shooter, m.t) end
  ns:Fire("DEBT_HEARD", rec, e)
end

function Ext.apply(ctx, m, short, full, t)
  Debt.Count("recv.P")
  if mine(m.by) then drop(ctx, "own"); return end
  if t - m.t > C.CLAIM_AGE then drop(ctx, "old"); return end
  if not mayTake(ctx, full, t) then drop(ctx, "flood"); return end
  if mine(m.shooter) then return applyShooter(ctx, m) end
  return applyHeard(ctx, m)
end

---------------------------------------------------------------------------
-- Paying habits (from what this book heard): paid out n (gold). Fix N2 (P2, decided): about OTHERS only what is good;
-- never "open" (a poster on 1.9.0 sends no receipt, a decline, a kill before the update, a receipt missed while
-- offline would stand as an open debt: a pillory by mistake). "Open" only for the own debts (OwnTally).
---------------------------------------------------------------------------
function Debt.Morale(char)
  local r = { n = 0, g = 0, open = 0, oldest = nil }
  if not plainName(char) then return r end
  if mine(char) then
    local o = Debt.OwnTally()
    return { n = o.n, g = o.g, open = o.open, oldest = o.oldest }
  end
  local x = ddb()
  for _, e in ipairs(x and x.heard or EMPTY) do
    if same(e.by, char) then r.n = r.n + 1; r.g = r.g + e.g end
  end
  return r
end

---------------------------------------------------------------------------
-- Reminder: the open debts older than REMIND_AGE not reminded today (marks them reminded for today)
---------------------------------------------------------------------------
function Debt.Remind(t)
  t = t or now()
  local out = {}
  local day = dayOf(t)
  for _, c in ipairs((Debt.Owed())) do
    -- (those of the bounties in reach have their own reminder, while that part runs)
    if (c.via ~= "realm" or not (ns.Realm and ns.Realm.Enabled())) and t - c.t >= Debt.REMIND_AGE and c.rd ~= day then out[#out + 1] = c end
  end
  for _, c in ipairs(out) do c.rd = day end
  if #out > 0 then Debt.Count("remind", #out) end
  return out
end

---------------------------------------------------------------------------
-- Mail (D3): a letter the book prepared or the player wrote; booked only at MAIL_SEND_SUCCESS
---------------------------------------------------------------------------
local G = function(n) return rawget(_G, n) end
Debt.mail = { open = false }
local mail = Debt.mail
-- which pieces of the mail window the client has (the probe notes it)
function Debt.MailApi()
  return {
    name = type(G("SendMailNameEditBox")) == "table",
    subject = type(G("SendMailSubjectEditBox")) == "table",
    gold = type(G("SendMailMoneyGold")) == "table",
    tab = type(G("MailFrameTab2")) == "table",
    money = type(G("GetSendMailMoney")) == "function",
    hook = type(G("hooksecurefunc")) == "function" and type(G("SendMail")) == "function",
  }
end

-- the claim the next letter is prepared for (DebtUI fills the fields)
function Debt.Prepared(c) mail.prep = c end

-- SendMail was called (hook): who and how much, kept until the client answers
function Debt.OnSendMail(recipient)
  if IsSecret(recipient) or type(recipient) ~= "string" then return end
  local money = G("GetSendMailMoney")
  local copper = type(money) == "function" and Util.Num(Util.Call(money)) or nil
  if not copper or copper < 10000 then mail.pending = nil; return end
  mail.pending = { to = recipient:gsub("^%s+", ""):gsub("%s+$", ""), g = math.floor(copper / 10000), prep = mail.prep }
  Debt.Count("mail.hooked")
end

-- the client says the letter went: book it
function Debt.OnMailSent()
  local p = mail.pending
  mail.pending = nil
  if not p then return nil end
  Debt.Count("mail.sent")
  local booked, ask, why = Debt.Book(p.to, p.g, "mail", p.prep)
  -- fix N6 (P4): a prepared letter counts for the next letter only; any letter that went ends it
  mail.prep = nil
  ns:Fire("DEBT_MAIL", booked, ask, why, p)
  return booked, ask, why
end

function Debt.OnMailFailed() mail.pending = nil; Debt.Count("mail.failed") end

ns:RegisterEvent("MAIL_SHOW", function() mail.open = true; ns:Fire("DEBT_MAILBOX", true) end)
ns:RegisterEvent("MAIL_CLOSED", function() mail.open = false; mail.prep = nil; ns:Fire("DEBT_MAILBOX", false) end)
ns:RegisterEvent("MAIL_SEND_SUCCESS", function() local ok, err = pcall(Debt.OnMailSent); if not ok and ns.ReportError then ns.ReportError(err) end end)
ns:RegisterEvent("MAIL_FAILED", function() pcall(Debt.OnMailFailed) end)
do
  local hook = G("hooksecurefunc")
  if type(hook) == "function" and type(G("SendMail")) == "function" then
    pcall(hook, "SendMail", function(recipient) pcall(Debt.OnSendMail, recipient) end)
  end
end

---------------------------------------------------------------------------
-- Trade (D3): the partner's name at TRADE_SHOW, my gold in it, booked when the client says it is complete
---------------------------------------------------------------------------
Debt.trade = nil
function Debt.OnTradeShow()
  local n, s = Util.Call(G("UnitName"), "NPC")
  n, s = Util.Str(n), Util.Str(s)
  if not n then Debt.trade = nil; Debt.Count("trade.noname"); return nil end
  local full = s and (n .. " " .. s) or n
  Debt.trade = { to = full, copper = 0 }
  Debt.Count("trade.show")
  local list = Debt.OwedTo(full)
  if #list > 0 then ns:Fire("DEBT_TRADE", full, list) end
  return full
end
-- my gold in the window while the offer changes. Fix JN1: once BOTH accepted, that amount is the trade's (tr.final)
-- until the trade completes or a new one starts (TRADE_SHOW); the client may empty the window (0) before it closes.
-- Only when an acceptance was taken back (tr.back) AND the gold then changes to a real new value while the window is
-- open does the trade wait for both to accept again.
function Debt.OnTradeMoney()
  local tr = Debt.trade
  if not tr or tr.closed then return end
  local copper = Util.Num(Util.Call(G("GetPlayerTradeMoney")))
  if not copper then return end
  if tr.final then
    if tr.back and copper > 0 and copper ~= tr.final then tr.final, tr.back = nil, nil; tr.copper = copper end
    return
  end
  tr.copper = copper
end
local function accepted(v) return v == 1 or v == true end
function Debt.OnTradeAccept(_, mine, theirs)
  local tr = Debt.trade
  if not tr or tr.closed then return end
  tr.sawAccept = true
  if theirs == nil then theirs = mine end
  if accepted(mine) and accepted(theirs) then
    local copper = Util.Num(Util.Call(G("GetPlayerTradeMoney")))
    if not tr.final or tr.back then
      if copper and (copper > 0 or not tr.final) then tr.copper = copper end
      tr.final = tr.copper or 0
    end
    tr.back = nil
  elseif tr.final then
    tr.back = true       -- an acceptance taken back: the amount holds until the gold really changes
  end
end
function Debt.OnTradeDone()
  local tr = Debt.trade
  Debt.trade = nil
  if not tr then return nil end
  Debt.Count("trade.done")
  -- the amount both accepted; without any acceptance event from the client (unmeasured) the last amount seen
  local g = math.floor(((tr.final) or (not tr.sawAccept and tr.copper) or 0) / 10000)
  if g < 1 then return {} end
  local booked, ask, why = Debt.Book(tr.to, g, "trade")
  ns:Fire("DEBT_MAIL", booked, ask, why, { to = tr.to, g = g, trade = true })
  return booked, ask, why
end
function Debt.OnInfo(_, a, b)
  -- (type, message) in the newer client, (message) in the older one
  local msg = type(b) == "string" and b or a
  local done = G("ERR_TRADE_COMPLETE")
  if IsSecret(msg) or type(msg) ~= "string" or type(done) ~= "string" or msg ~= done then return end
  Debt.OnTradeDone()
end
ns:RegisterEvent("TRADE_SHOW", function() pcall(Debt.OnTradeShow) end)
ns:RegisterEvent("TRADE_MONEY_CHANGED", function() pcall(Debt.OnTradeMoney) end)
ns:RegisterEvent("TRADE_ACCEPT_UPDATE", function(_, mine, theirs) pcall(Debt.OnTradeAccept, nil, mine, theirs) end)
ns:RegisterEvent("UI_INFO_MESSAGE", function(...) local ok, err = pcall(Debt.OnInfo, ...); if not ok and ns.ReportError then ns.ReportError(err) end end)
ns:RegisterEvent("TRADE_CLOSED", function()
  local tr = Debt.trade
  if not tr or tr.closed then return end
  tr.closed = true
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(Debt.TRADE_KEEP, function() if Debt.trade == tr then Debt.trade = nil end end) end
end)

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
ns:On("READY", function()
  local d = db()
  if not d then return end
  Debt.Sanitize(d, now())
  local api = Debt.MailApi()
  for k, v in pairs(api) do if v then Debt.Count("api.mail." .. k) end end
  if type(G("GetPlayerTradeMoney")) == "function" then Debt.Count("api.trade.money") end
  if type(G("ERR_TRADE_COMPLETE")) == "string" then Debt.Count("api.trade.complete") end
end)
