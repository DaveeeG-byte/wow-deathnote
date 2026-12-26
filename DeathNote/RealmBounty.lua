-- DeathNote - RealmBounty.lua (Most Wanted, bounty)
-- A bounty on a most wanted player that everybody in reach who takes part can see. Data, rules and messages only: no
-- visible text, no window (RealmUI.lua reads the functions below and listens to the events). Runs only while
-- Realm.Enabled(); after that only the own debts stay readable and can be booked (Claims, Decide). The bounties for guild and friends (Bounty.lua, Claim.lua) know nothing of it.
--
-- Everybody speaks for himself: the sender the server names IS the poster (B, b, Q) or the shooter (C, R, N); no
-- message says anything in the name of a third person. Every rule is checked again by the receiver.
--   B  poster   I promise g gold to the first who kills key (t = first posting; the same t with more gold: raised)
--   b  poster   taken back
--   C  shooter  to the poster: I killed key at t
--   Q  poster   to the shooter: 0 open, 1 paid, 2 declined, 3 no bounty (did not stand, or somebody was first). 1 goes
--               to all as well: the bounty is over and "reported as paid"
--   R  shooter  the gold of the poster came in (only this makes a payment a confirmed one)
--   N  shooter  no gold after C.UNPAID_DAYS days; shown only from Realm.C.UNPAID_SHOOTERS different shooters on
-- For the others R and N count only together with a Q 1 of the poster himself for the same shooter and kill: his word is
-- the only proof that there ever was such a claim. (Q 0 is no proof: the poster's client sends it by itself to whoever
-- claims a kill.) So a poster who never says "paid" cannot be marked; he stands as "nothing confirmed yet".
-- The first kill wins: of the kills made while the bounty stood the earliest is "open" (owed), the others stand by as
-- "later" and move up when the poster declines it. In a dispute the poster decides (Decide), Evidence shows him what
-- supports a kill. The debts are entries of the one book of debts (Debt.lua reads Claims, via = "realm"): letters and
-- trades are booked there, nothing here moves gold.
--
-- Events: REALM_BOUNTY_CHANGED(key), REALM_CLAIM_NEW(claim), REALM_CLAIM_SETTLED(info) with info = { key, shooter,
-- owner, t, g, confirmed = true } on every client that heard both sides (paid by the poster, received by the shooter),
-- once,
-- REALM_EARNED_CHANGED(record, old) (old = nil: new), REALM_REMIND(claims, day) with day = 1 or 3 (for the poster),
-- and DEBT_PAID / DEBT_RECEIVED as for every other bounty.
--
-- Data: DeathNoteDB.realm.bounty (additive, an older version leaves it alone)
--   own[char][key]   = { g, t, at = last sent }
--   ended            = { { key, char, t, g, e = end, paid, at, hang = the others may not know yet }, ... } own bounties
--                      that are over
--   claims           = { { key, name, by, t, g, char, b = first posting, state, s = heard at, at, via = "realm", map, lv,
--                        how, pa = paid at, conf = confirmed at, un = "not paid" heard at, rm = last reminder, q,
--                        qs = last said "paid" to all }, ... }
--                      state = open | later | paid | declined | gone; q = the receipt could not go out yet
--   earned           = { { key, name, owner, char, t, g, b, state, at, via = "realm", map, c, cn, cd, no, how, pa, un, rs,
--                        rep = the poster said "paid" at, as = booked on a guess (Incoming) }, ... } c = last asked,
--                        cn = times asked on the day cd after the poster was heard, no = times asked since then without a sign
--                        of him (nil: he was there the last time, or has answered). state = sent | open | reported | paid | declined | gone
--   heard[key][poster key] = { by, g, t, at = heard, e = over since, lv = level of the target, was = { { t, e }, ... } }
--   morale[poster key] = { by, at, paid = { [shooter key] = { t, k, q = true } }, rep = {...}, open = {...} }
--                          (paid without q: heard before the poster's own word, does not count yet)

local ADDON, ns = ...
local Util = ns.Util
local Realm = ns.Realm
if type(Realm) ~= "table" then return end
local Call, IsSecret, Str, Num = Util.Call, Util.IsSecret, Util.Str, Util.Num

local RB = {}
ns.RealmBounty = RB

local DAY = 86400
local C = Realm.C.BOUNTY
RB.C = C

local floor, max, min, huge = math.floor, math.max, math.min, math.huge
local EMPTY = {}
local CODE = { open = 0, paid = 1, declined = 2, gone = 3, later = 3 }
local STATE = { [0] = "open", [1] = "reported", [2] = "declined", [3] = "gone" }
local HOW = { mail = "m", trade = "t", hand = "h" }
local WAY = { m = "mail", t = "trade", h = "hand" }
local CLAIM_STATES = { open = true, later = true, paid = true, declined = true, gone = true }
local EARNED_STATES = { sent = true, open = true, reported = true, paid = true, declined = true, gone = true }
local WAITING = { sent = true, open = true, reported = true }   -- (records the gold may still come for)

local function finite(v) return type(v) == "number" and not IsSecret(v) and v == v and v > -huge and v < huge end
local function int(v, lo, hi)
  if not finite(v) or v < lo or v > hi or v ~= floor(v) then return nil end
  return v
end
local now = Realm.Now   -- one clock for the whole realm part
local function gt() return Num(Call(_G.GetTime)) or 0 end
local function goldMax() local G = ns.Guild; return G and G.C and G.C.BOUNTY_GOLD_MAX or 99999 end
local function life() return Realm.C.BOUNTY_DAYS * DAY end
local function dayOf(t) return floor(t / DAY) end

-- full name -> key, clean full name (nil without a surname); a key of a full name -> itself
local function who(name) return Realm.SenderKey(name) end
local function keyOK(key)
  key = Str(key)
  if not key or #key > 120 then return nil end
  local n, s = key:match("^([^%-]+)%-([^%-]+)$")
  if n and Realm.SenderKey(n .. " " .. s) == key then return key end
  return nil
end
local function nameOK(name) local k, full = who(name); return k ~= nil and full == name end
local function me() return who(Util.PlayerFullName()) end   -- key, full name
local function ownChar(full)
  local G = ns.Guild
  return G ~= nil and G.IsOwnChar ~= nil and G.IsOwnChar(full) == true
end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
local d                 -- DeathNoteDB.realm.bounty (also while the realm part is off, for the own debts)
local running, ready = false, false   -- taking part / the start has looked through the whole table
local started = false
local counters = {}
local job               -- the start is still looking through the table (load)
local answered = setmetatable({}, { __mode = "k" })   -- claim -> GetTime of its last receipt
local told = {}         -- settled kills already fired in this session
local armed = false
local function count(what) counters[what] = (counters[what] or 0) + 1 end
function RB.Counters()
  local out = {}
  for k, n in pairs(counters) do out[k] = n end
  return out
end
local function on() return d ~= nil and ready and Realm.Enabled() end
local function changed(key) ns:Fire("REALM_BOUNTY_CHANGED", key) end

---------------------------------------------------------------------------
-- Repair and expiry
---------------------------------------------------------------------------
local function sub(t, k) if type(t[k]) ~= "table" then t[k] = {} end return t[k] end
local function clean(l, cap, ok, newer)
  local out = {}
  for _, x in pairs(l) do if type(x) == "table" and ok(x) then out[#out + 1] = x end end
  table.sort(out, newer)
  for k in pairs(l) do l[k] = nil end
  for i = 1, min(#out, cap) do l[i] = out[i] end
end
local function byT(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end
local function num(x, f) if x[f] ~= nil and not finite(x[f]) then x[f] = nil end end

-- pause (optional): called before every target and every poster, the long part; what is owed and earned is sound by then
function RB.Sanitize(x, at, pause)
  if type(x) ~= "table" then return {} end
  -- the same few hundred names come thousands of times
  local keyOf, seenKey, seenName = keyOK, {}, {}
  local function keyOK(k)
    if type(k) ~= "string" or IsSecret(k) then return nil end
    if seenKey[k] == nil then seenKey[k] = keyOf(k) or false end
    return seenKey[k] or nil
  end
  local function who(name)
    if type(name) ~= "string" or IsSecret(name) then return nil end
    local w = seenName[name]
    if w == nil then local k, full = Realm.SenderKey(name); w = k and { k, full } or false; seenName[name] = w end
    if w then return w[1], w[2] end
  end
  local function nameOK(name) local k, full = who(name); return k ~= nil and full == name end
  local late = at + Realm.C.CLOCK_SLACK
  local gmax = goldMax()
  local function base(y, days)
    return keyOK(y.key) ~= nil and int(y.g, 1, gmax) ~= nil and int(y.t, at - days * DAY, late) ~= nil
  end
  local own = sub(x, "own")
  for char, l in pairs(own) do
    if not nameOK(char) or type(l) ~= "table" then own[char] = nil
    else
      local n = 0
      for key, r in pairs(l) do
        if keyOK(key) and type(r) == "table" and int(r.g, 1, gmax) and int(r.t, at - C.HEARD_DAYS * DAY, late)
          and n < Realm.C.BOUNTY_OPEN_MAX then n = n + 1; num(r, "at") else l[key] = nil end
      end
      if next(l) == nil then own[char] = nil end
    end
  end
  clean(sub(x, "ended"), C.ENDED_MAX, function(y)
    num(y, "at")
    if y.hang ~= true then y.hang = nil end
    return base(y, C.HEARD_DAYS) and nameOK(y.char) and int(y.e, y.t, late + life()) ~= nil
  end, byT)
  local function side(y, other, states)
    if not (base(y, C.KEEP_DAYS) and nameOK(y[other]) and nameOK(y.char) and int(y.b, 0, late) and states[y.state]) then
      return false
    end
    y.via = "realm"
    y.name = (y.key:gsub("%-", " ", 1))
    y.map = int(y.map, 0, Realm.C.MAP_MAX) or 0
    if not HOW[y.how] then y.how = nil end
    for _, f in ipairs({ "at", "s", "pa", "conf", "un", "rm", "lv", "rd", "c", "cn", "cd", "no", "rs", "rep", "qs" }) do num(y, f) end
    return true
  end
  -- (over the cap the oldest go; what is paid or declined before what is open)
  local function urgent(a, b)
    local p, q = (WAITING[a.state] or a.state == "later") and 1 or 0, (WAITING[b.state] or b.state == "later") and 1 or 0
    if p ~= q then return p > q end
    return byT(a, b)
  end
  clean(sub(x, "claims"), C.CLAIMS_MAX, function(y) return side(y, "by", CLAIM_STATES) end, urgent)
  clean(sub(x, "earned"), C.EARNED_MAX, function(y) return side(y, "owner", EARNED_STATES) end, urgent)
  local heard, total = sub(x, "heard"), 0
  for key, l in pairs(heard) do
    if pause then pause() end
    local n = 0
    if keyOK(key) and type(l) == "table" then
      for ok, r in pairs(l) do
        if type(r) == "table" and type(ok) == "string" and nameOK(r.by) and who(r.by) == ok and int(r.g, 1, gmax)
          and int(r.t, at - C.HEARD_DAYS * DAY, late) and n < C.PER_TARGET and total < C.HEARD_MAX then
          n, total = n + 1, total + 1
          for _, f in ipairs({ "at", "e", "lv" }) do num(r, f) end
          if r.was ~= nil then
            local was = {}
            for _, w in ipairs(type(r.was) == "table" and r.was or EMPTY) do
              if type(w) == "table" and finite(w.t) and finite(w.e) and #was < C.WAS_MAX then was[#was + 1] = w end
            end
            r.was = was
          end
        else l[ok] = nil end
      end
    end
    if n == 0 then heard[key] = nil end
  end
  local morale, n = sub(x, "morale"), 0
  for ok, m in pairs(morale) do
    if pause then pause() end
    local keep = type(ok) == "string" and type(m) == "table" and nameOK(m.by) and who(m.by) == ok and finite(m.at)
      and n < C.POSTERS_MAX
    if keep then
      local any = false
      for _, f in ipairs({ "paid", "rep", "open" }) do
        local c = 0
        for s, w in pairs(sub(m, f)) do
          if type(w) == "table" and w.q ~= true then w.q = nil end
          if keyOK(s) and type(w) == "table" and keyOK(w.k) and int(w.t, at - C.KEEP_DAYS * DAY, late) and c < C.SHOOTERS_MAX then
            c = c + 1; any = true
          else m[f][s] = nil end
        end
      end
      keep = any
    end
    if keep then n = n + 1 else morale[ok] = nil end
  end
  for f in pairs(x) do
    if f ~= "own" and f ~= "ended" and f ~= "claims" and f ~= "earned" and f ~= "heard" and f ~= "morale" then x[f] = nil end
  end
  return x
end

-- an own bounty is over: it moves among the ended ones (a kill made before counts, its claim may come later)
local function finish(char, key, e, paid)
  local l = d.own[char]
  local r = l and l[key]
  if not r then return end
  l[key] = nil
  if next(l) == nil then d.own[char] = nil end
  table.insert(d.ended, 1, { key = key, char = char, t = r.t, g = r.g, e = e, paid = paid and true or nil })
  while #d.ended > C.ENDED_MAX do table.remove(d.ended) end
end
local function expireOwn(at)
  for char, l in pairs(d.own) do
    local out
    for key, r in pairs(l) do if at >= r.t + life() then out = out or {}; out[#out + 1] = key end end
    for i = 1, #(out or EMPTY) do finish(char, out[i], l[out[i]].t + life()); changed(out[i]) end
  end
end
local function live(r, at) return r.e == nil and at < r.t + life() end

---------------------------------------------------------------------------
-- Sending
---------------------------------------------------------------------------
local arm   -- (below)
local function send(kind, tbl, opt)
  local N = ns.RealmNet
  if not (N and N.Send) then return false end
  local ok = N.Send(kind, tbl, opt)
  count((ok and "sent." or "unsent.") .. kind)
  return ok == true
end
-- a personal message: whisper, and over the channel when the whisper is refused (`to` stands in the message)
local function sendTo(kind, tbl, prio)
  return send(kind, tbl, { prio = prio or "new", to = tbl.to }) or send(kind, tbl, { prio = prio or "new" })
end

local function sendB(key, r, prio)
  if send("B", { key = key, g = r.g, t = r.t }, { prio = prio or "new" }) then r.at = now() end
end

-- here = the poster was heard since the last time. Asked into the silence it does not count: he is probably not there
-- (an answer sets that right, ON.Q)
local function sendC(x, here)
  local t = now()
  if x.cd ~= dayOf(t) then x.cd, x.cn = dayOf(t), 0 end
  x.c = t
  if here then x.cn, x.no = (x.cn or 0) + 1, nil else x.no = (x.no or 0) + 1 end
  local n = x.no or x.cn
  local msg = { to = x.owner, key = x.key, t = x.t, b = x.b, map = x.map }
  -- every second try goes over the channel: a whisper to somebody out of reach is not refused
  if n % 2 == 0 then return send("C", msg, { prio = "repeat" }) end
  return sendTo("C", msg, n == 1 and "new" or "repeat")
end
-- Is it still worth asking for this record? Also when the poster said no, that somebody was first or that he paid: he may
-- have changed that while this player was away, and his answer to a claim always names the state as it is now.
local function claims(x, t) return x.state ~= "paid" and t - x.t <= C.CLAIM_DAYS * DAY end
-- was the poster heard since he was asked last (any message of his)?
local function heardSince(x, t)
  local N = ns.RealmNet
  return N ~= nil and N.Heard ~= nil and N.Heard(x.owner, max(0, min(C.NEAR, t - (x.c or 0))))
end
-- round = true: by the clock only (not called up by a word of the poster), so seldom, and half of the day's tries are
-- left for the moment he is heard. Was there no answer the last time (x.no), he is asked once he is heard, and until then
-- once an hour while he never answered ("sent": he may be there and have nothing to say, and an evening together is
-- short), once a day when he did.
local function mayResend(x, t, round)
  if not claims(x, t) then return false end
  if x.no then
    if x.c == nil or t < x.c or t - x.c >= (x.state == "sent" and C.CLAIM_GAP_SILENT or C.WORD_GAP) then return true end
    return t - x.c >= C.CLAIM_GAP and (not round or heardSince(x, t)) and (x.cd ~= dayOf(t) or (x.cn or 0) < C.CLAIM_DAY_MAX)
  end
  if x.cd == dayOf(t) and (x.cn or 0) >= C.CLAIM_DAY_MAX / (round and 2 or 1) then return false end
  local gap = t - x.t <= DAY and (x.state == "sent" or x.state == "open") and C.CLAIM_GAP or C.CLAIM_GAP_LONG
  if round then gap = x.state == "sent" and C.CLAIM_GAP_LONG or C.WORD_GAP end
  return x.c == nil or t < x.c or t - x.c >= gap
end

-- the receipt; only the char that posted may send it, another own char leaves it for his next login. again = the answer
-- to a claim told before: to him alone, as a repetition
local function receipt(c, again)
  local _, mine = me()
  if c.char ~= mine then c.q = true; return end
  if not on() then c.q = true; return end   -- (decided after he stopped taking part: said when he is back)
  local msg = { to = c.by, key = c.key, t = c.t, b = c.b, s = CODE[c.state], g = c.g }
  c.q = nil
  answered[c] = gt()
  if again then sendTo("Q", msg, "repeat")
  elseif c.state == "paid" then
    -- everybody hears it: the bounty is over; the shooter gets it as a whisper too
    c.qs = now()
    send("Q", msg, { prio = "new", to = msg.to })
    send("Q", msg, { prio = "new" })
  else
    sendTo("Q", msg)
  end
end

-- "taken back"; until it is known that it went out, the others may go on showing the bounty (RB.Hanging)
local function sendEnd(e, prio, last)
  e.at = now()
  local function done(ok)
    if ok then e.hang = nil else e.at = nil end
    changed(e.key)
  end
  if not send("b", { key = e.key, t = e.t }, { prio = prio, last = last, done = done }) then e.at = nil end
end

local function sendWord(x)
  x.rs = now()
  if x.state == "paid" then
    return send("R", { to = x.owner, key = x.key, t = x.t, b = x.b, g = x.g, h = HOW[x.how] or "h" }, { prio = "new" })
  end
  return send("N", { to = x.owner, key = x.key, t = x.t, b = x.b }, { prio = "new" })
end

---------------------------------------------------------------------------
-- What was heard: bounties and paying habits
---------------------------------------------------------------------------
-- did the bounty (poster, first posting b) stand at the time t, as this client heard it?
local function stood(r, b, t)
  if not r then return false end
  local from, to
  if r.t == b then from, to = r.t, r.e or r.t + life()
  else
    for _, w in ipairs(r.was or EMPTY) do if w.t == b then from, to = w.t, w.e end end
  end
  return from ~= nil and t >= from - C.SKEW and t <= to + C.SKEW
end
local function posting(key, ownerKey) return d.heard[key] and d.heard[key][ownerKey] end

-- places in the store: what is over goes first, then what this client does not show anyway (the target is not most
-- wanted here), the oldest first; a bounty that is shown never gives way
local function makeRoom(at)
  local all, total = {}, 0
  for _, l in pairs(d.heard) do for _ in pairs(l) do total = total + 1 end end
  if total < C.HEARD_MAX then return true end
  for key, l in pairs(d.heard) do
    local shown = Realm.Tier(key) == 2
    for ok, r in pairs(l) do
      local over = not live(r, at)
      if over or not shown then all[#all + 1] = { key, ok, over and 0 or 1, r.t } end
    end
  end
  if #all == 0 then return false end
  table.sort(all, function(a, b)
    if a[3] ~= b[3] then return a[3] < b[3] end
    if a[4] ~= b[4] then return a[4] < b[4] end
    return a[1] .. a[2] < b[1] .. b[2]
  end)
  for i = 1, min(#all, 10) do
    local l = d.heard[all[i][1]]
    l[all[i][2]] = nil
    if next(l) == nil then d.heard[all[i][1]] = nil end
  end
  return true
end

local function moraleOf(owner, make)
  local ok, full = who(owner)
  if not ok then return nil end
  local m = d.morale[ok]
  if not m and make then
    local n, old = 0, nil
    for k, x in pairs(d.morale) do n = n + 1; if not old or x.at < d.morale[old].at then old = k end end
    if n >= C.POSTERS_MAX then d.morale[old] = nil end
    m = { by = full, at = now(), paid = {}, rep = {}, open = {} }
    d.morale[ok] = m
  end
  return m
end
-- the poster himself said "paid" for this kill of this shooter
local function said(m, shooterKey, key, t)
  local w = m and m.rep[shooterKey]
  return w ~= nil and w.k == key and math.abs(w.t - t) < C.SAME
end
-- does this client know of the shooter's claim? He stated the kill himself for the board of the avengers (RealmHonor.lua)
local function stated(shooterKey, key, t)
  local r = ns.Store.DB().realm
  local av = type(r) == "table" and type(r.honor) == "table" and type(r.honor.av) == "table" and r.honor.av[shooterKey]
  for _, c in ipairs(type(av) == "table" and type(av.c) == "table" and av.c or EMPTY) do
    if type(c) == "table" and c.k == key and finite(c.t) and math.abs(c.t - t) < C.SAME then return true end
  end
  return false
end
-- a word "paid" of the poster (morale.rep) to somebody this client knows as a shooter: by his statement, or because he
-- said himself that he got the gold or not. A changed client can say it to any number of invented names
local function known(m, shooterKey, key, t)
  local p = m.paid[shooterKey]
  return m.open[shooterKey] ~= nil or (p ~= nil and p.k == key and math.abs(p.t - t) < C.SAME) or stated(shooterKey, key, t)
end
-- notes a word about a poster: field = paid (received by the shooter) | rep (said by the poster) | open (not received).
-- own = it is about a record of this account, which needs no proof
local function note(owner, field, shooterKey, key, t, own)
  local m = moraleOf(owner, true)
  if not m then return end
  local at = now()
  local sure = own or field == "open" or (field == "paid" and said or known)(m, shooterKey, key, t)
  local n, have = 0, m[field][shooterKey]
  if have and have.q and not sure then return end   -- (a proven word never gives way to one without proof)
  -- nor the word for a kill he stated, and has no gold for yet, to one for a kill nobody knows of
  if have and field == "rep" and not sure and not said({ rep = m.paid }, shooterKey, have.k, have.t) and stated(shooterKey, have.k, have.t) then
    return
  end
  if not have then
    -- full: the oldest goes, one without proof first and never for another without proof. "Paid" of the poster (rep)
    -- needs no proof, there it is the one to an unknown shooter, and it gives way to another such only when it is so old
    -- that he had the time to say "not received"
    local old
    local function isLoose(s, w)
      if field == "rep" then return not known(m, s, w.k, w.t) end
      return field == "paid" and not w.q
    end
    for s, w in pairs(m[field]) do
      n = n + 1
      local x = old and m[field][old]
      local loose, xl = isLoose(s, w), x and isLoose(old, x)
      if not x or (loose and not xl) or (loose == xl and w.t < x.t) then old = s end
    end
    if n >= C.SHOOTERS_MAX then
      local x = m[field][old]
      if not sure and (x.q or (field == "rep" and (not isLoose(old, x) or at - x.t < C.CLAIM_DAYS * DAY))) then return end
      m[field][old] = nil
    end
  end
  m.at = at
  m[field][shooterKey] = { t = t, k = key, q = field == "paid" and sure or nil }
  if field == "paid" then m.open[shooterKey] = nil end
  if field == "rep" then
    local p = m.paid[shooterKey]
    if p and p.k == key and math.abs(p.t - t) < C.SAME then p.q = true end
  end
end

local function settled(key, shooter, owner, t, g)
  local id = key .. "\t" .. shooter .. "\t" .. owner .. "\t" .. floor(t / C.SAME)
  if told[id] then return end
  told[id] = true
  count("settled")
  ns:Fire("REALM_CLAIM_SETTLED", { key = key, shooter = shooter, owner = owner, t = t, g = g, confirmed = true })
end

---------------------------------------------------------------------------
-- The poster's claims
---------------------------------------------------------------------------
local function sameBounty(a, b) return a.key == b.key and a.char == b.char and a.b == b.b end

-- the first kill wins: the earliest of the claims that wait is "open", the others are "later" (or "gone" once one is
-- paid). Everybody whose answer changes hears of it.
local function rank(c0)
  local first, paid
  for _, c in ipairs(d.claims) do
    if sameBounty(c, c0) then
      if c.state == "paid" then paid = c
      elseif c.state ~= "declined" and (not first or c.t < first.t or (c.t == first.t and c.by < first.by)) then
        first = c
      end
    end
  end
  for _, c in ipairs(d.claims) do
    if sameBounty(c, c0) and (c.state == "open" or c.state == "later" or (c.state == "gone" and not paid)) then
      local new = paid and "gone" or (c == first and "open") or "later"
      if new ~= c.state then
        local tell = CODE[new] ~= CODE[c.state]
        c.state, c.at = new, now()
        if tell and c ~= c0 then receipt(c) end
      end
    end
  end
end

-- all claims of this account, newest kill first (the entries themselves: Debt.lua books them). Also after the player
-- stopped taking part: what he owes he still owes
function RB.Claims()
  return d and d.claims or EMPTY
end
local function mineClaim(c)
  for _, y in ipairs(d and d.claims or EMPTY) do if y == c then return true end end
  return false
end

-- what supports a kill, for the poster's decision: witnesses (names), map, level of the shooter, first = the earliest
-- waiting one, rivals = number of other claims on the bounty, again = he has been paid for this target before, received =
-- he says he has the gold
function RB.Evidence(c)
  if not mineClaim(c) then return nil end
  local H = ns.RealmHonor
  local w = H and H.Witnesses and Call(H.Witnesses, c.key, c.by, c.t)
  local names = {}
  for _, n in ipairs(type(w) == "table" and not IsSecret(w) and w or EMPTY) do
    names[#names + 1] = Str(type(n) == "table" and n.name or n)
  end
  local rivals, again, shooter = 0, false, who(c.by)
  for _, y in ipairs(d.claims) do
    if y ~= c and sameBounty(y, c) then rivals = rivals + 1 end
    if y ~= c and y.key == c.key and y.by == c.by and y.state == "paid" then again = true end
  end
  for _, m in pairs(d.morale) do
    local p = m.paid[shooter]
    if p and p.k == c.key and math.abs(p.t - c.t) >= C.SAME then again = true end
  end
  return { witnesses = names, map = c.map, level = c.lv, t = c.t, first = c.state == "open", rivals = rivals, again = again,
    received = c.conf ~= nil }
end

-- the poster decides: how = "paid" | "declined" | "open" (back), way = "mail" | "trade" | "hand". Debt.Pay comes here too.
function RB.Decide(c, how, way)
  if not mineClaim(c) or (how ~= "paid" and how ~= "declined" and how ~= "open") or c.state == how
    or (how == "open" and c.state == "later") then return false end
  if how ~= "declined" then
    for _, y in ipairs(d.claims) do if y ~= c and sameBounty(y, c) and y.state == "paid" then return false end end
  end
  -- confirmed by the shooter: the gold is there, nothing to take back
  if c.state == "paid" and c.conf then return false end
  local old = c.state
  c.state, c.at = how, now()
  if how == "paid" then
    c.how, c.pa = HOW[way] and way or "hand", now()
    local r = d.own[c.char] and d.own[c.char][c.key]
    if r and r.t == c.b then finish(c.char, c.key, now(), true) end
  else
    c.how, c.pa, c.conf = nil, nil, nil
  end
  for _, e in ipairs(d.ended) do
    if e.key == c.key and e.char == c.char and e.t == c.b then e.paid = how == "paid" or nil end
  end
  if old == "paid" then   -- the word is taken back
    local m = moraleOf(c.char)
    if m then m.rep[who(c.by) or ""] = nil end
  end
  rank(c)
  receipt(c)
  count("decide." .. how)
  if how == "paid" then
    ns:Fire("DEBT_PAID", c, c.how)
    if c.conf then settled(c.key, c.by, c.char, c.t, c.g) end   -- (the shooter spoke first)
  end
  changed(c.key)
  arm()
  return true
end
function RB.Pay(c, way) return RB.Decide(c, "paid", way) end

---------------------------------------------------------------------------
-- The shooter's records
---------------------------------------------------------------------------
function RB.Earned()
  if not on() then return EMPTY end
  return d.earned
end
local function mineEarned(x)
  for _, y in ipairs(on() and d.earned or EMPTY) do if y == x then return true end end
  return false
end
local function setEarned(x, state)
  if x.state == state then return end
  local old = x.state
  x.state, x.at = state, now()
  ns:Fire("REALM_EARNED_CHANGED", x, old)
  changed(x.key)
end

-- the shooter has the gold (his click, or his client saw it: how = "mail" | "trade"). guess = true: the gold could as well
-- be for another record of the same sum; nobody is told until the poster names this one.
function RB.ConfirmReceived(x, how, guess)
  if not mineEarned(x) or x.state == "paid" then return false end
  x.as = guess and true or nil
  local shooterKey = who(x.char)
  x.how, x.pa, x.un = HOW[how] and how or "hand", now(), nil
  note(x.owner, "paid", shooterKey, x.key, x.t, true)
  setEarned(x, "paid")
  count("received." .. x.how)
  local _, mine = me()
  if x.char == mine and not guess then sendWord(x) else x.rs = nil end
  ns:Fire("DEBT_RECEIVED", x, x.how)
  if x.rep then settled(x.key, x.char, x.owner, x.t, x.g) end   -- (else once the poster's receipt says so too)
  arm()
  return true
end

-- "I got nothing": true, or false and the reason (off | state | early | said)
function RB.ReportUnpaid(x)
  if not mineEarned(x) then return false, "off" end
  local _, mine = me()
  -- "gone": the poster says somebody was first; that is no debt
  if x.state == "paid" or x.state == "gone" or x.char ~= mine then return false, "state" end
  if now() - x.t < C.UNPAID_DAYS * DAY then return false, "early" end
  if x.un then return false, "said" end
  x.un = now()
  note(x.owner, "open", (who(x.char)), x.key, x.t)
  sendWord(x)
  changed(x.key)
  arm()
  return true
end

-- The records of guild and friends (Claim.lua) that gold of the same poster may be for. The poster's word makes them
-- "paid" before the letter is opened, so got = true marks those whose gold was seen.
local function guildEarned(owner, mine)
  local Cl, r = ns.Claim, ns.Store.DB().realm
  local since = (r and r.joinT or 0) - (now() - time())   -- (their times are of the PC's clock)
  local out = {}
  for _, x in ipairs(Cl and Cl.Earned and Cl.Earned() or EMPTY) do
    if type(x) == "table" and x.via ~= "realm" and x.owner == owner and x.char == mine and not x.got and finite(x.g) and x.g >= 1
      and finite(x.t) and (x.state == "sent" or x.state == "open" or (x.state == "paid" and (x.pa or x.at or 0) >= since)) then
      out[#out + 1] = x
    end
  end
  return out
end

-- Gold of `from` came in, for the waiting records of exactly that name. One letter pays one thing: the bounties of guild
-- and friends take part too, by the rule the poster's book follows (Debt.Next). First come the records the poster named
-- as paid this way, then the open ones, last those he named as paid another way.
-- Returns the number of records of this part that it paid.
function RB.Incoming(from, gold, how)
  local D = ns.Debt
  if not on() or not finite(gold) or not (D and D.Next) then return 0 end
  local ok, full = who(from)
  local _, mine = me()
  if not ok then return 0 end
  local told, rest, late, gone, taken, n = {}, {}, {}, {}, {}, 0
  for _, x in ipairs(d.earned) do
    if x.owner == full and x.char == mine then
      if WAITING[x.state] then
        local l = (x.rep or x.state == "reported") and told or rest
        l[#l + 1] = x
      elseif x.state == "gone" and floor(x.g) == gold then gone[#gone + 1] = x end
    end
  end
  for _, x in ipairs(guildEarned(full, mine)) do
    -- (paid another way, as the poster says: no debt of his any more, so only what nothing else takes)
    local l = x.state ~= "paid" and rest or (x.how == nil or x.how == how) and told or late
    l[#l + 1] = x
  end
  for _, l in ipairs({ told, rest, late }) do
    -- the poster's book asks this of what he still owed when he sent the gold: what he named as paid and this gold did not
    -- take was no longer among it
    local mixed
    if l == told then mixed = D.Mixed(told, rest) else mixed = D.Mixed(taken, rest) end
    local x, i = D.Next(l, gold, mixed)
    while x do
      table.remove(l, i)
      taken[#taken + 1] = x
      local guess = false
      if l ~= told then
        for _, o in ipairs({ rest, late }) do for _, y in ipairs(o) do if y.g == x.g then guess = true end end end
      end
      gold = gold - floor(x.g)
      if x.via == "realm" then
        if RB.ConfirmReceived(x, how, guess) then n = n + 1 end
      else
        x.got, x.as = true, guess and (HOW[how] and how or "hand") or nil
      end
      x, i = D.Next(l, gold, mixed)
    end
  end
  -- It fits nothing that waits, but is exactly the gold of a bounty where somebody was first: the poster may have turned
  -- that one down since. A guess, nobody is told until he names it.
  if #taken == 0 and #gone > 0 and RB.ConfirmReceived((D.Next(gone, gold)), how, true) then n = n + 1 end
  return n
end

-- The poster named x (a record of either kind) as paid. Was its gold laid on another record of the same sum on a guess,
-- it moves over here. True when it did.
function RB.Named(x)
  if not on() or type(x) ~= "table" then return false end
  local realm = x.via == "realm"
  if realm and x.state == "paid" or not realm and x.got then
    if x.as then x.as = nil; if realm then sendWord(x) end end   -- (the guess was right)
    return false
  end
  local function twin(y) return y ~= x and y.as and y.owner == x.owner and y.char == x.char and y.g == x.g end
  local how
  for _, y in ipairs(d.earned) do
    if twin(y) and y.state == "paid" and not y.rep then
      how = y.how
      y.how, y.pa, y.as = nil, nil, nil
      local m, sk = moraleOf(y.owner), who(y.char)
      if m and m.paid[sk] and m.paid[sk].k == y.key then m.paid[sk] = nil end
      setEarned(y, "open")
      break
    end
  end
  local Cl = ns.Claim
  for _, y in ipairs(not how and Cl and Cl.Earned and Cl.Earned() or EMPTY) do
    if type(y) == "table" and twin(y) and y.got then how = y.as; y.got, y.as = nil, nil; break end
  end
  if not how then return false end
  if realm then return RB.ConfirmReceived(x, how) end
  x.got = true
  return true
end

-- the own killing blow on key (sure, open world): one record per bounty of others that stands on him
local function onKill(key, t)
  local _, mine = me()
  local l = d.heard[key]
  if not l or not mine then return end
  for _, r in pairs(l) do
    if live(r, t) and t >= r.t - C.SKEW and r.by ~= mine and not ownChar(r.by) then
      local have = false
      for _, x in ipairs(d.earned) do
        if x.key == key and x.owner == r.by and x.b == r.t and (x.state ~= "declined" or math.abs(x.t - t) < C.SAME) then
          have = true
        end
      end
      if not have then
        local x = { key = key, name = (key:gsub("%-", " ", 1)), owner = r.by, char = mine, t = t, g = r.g, b = r.t,
          state = "sent", at = t, via = "realm", map = Num(select(3, Util.Zone())) or 0 }
        table.insert(d.earned, 1, x)
        while #d.earned > C.EARNED_MAX do table.remove(d.earned) end
        count("earned")
        sendC(x)
        ns:Fire("REALM_EARNED_CHANGED", x, nil)
      end
    end
  end
  arm()
end

---------------------------------------------------------------------------
-- Receiving. Every handler gets the sender as the server names him.
---------------------------------------------------------------------------
local function drop(kind, why) count("drop." .. kind .. "." .. why) end

-- the poster is in reach: claims he has not answered go out again
local function ownerSeen(full)
  local _, mine = me()
  local t = now()
  for _, x in ipairs(d.earned) do
    if x.owner == full and x.char == mine and mayResend(x, t) then sendC(x, true) end
  end
end

-- All places of a target are taken: which poster gives way to one who offers g gold? What is over; else the lowest one
-- who offers less (first whoever is marked as not paying, last whoever has a confirmed payment; among equals the newest).
-- nil: nobody.
local function givesWay(l, g, at)
  local out, w0
  for ok, o in pairs(l) do
    if not live(o, at) then return ok end
    local m = RB.Morale(o.by)
    local w = m == "unpaid" and 0 or m == "paid" and 2 or 1
    local x = out and l[out]
    if o.g < g and (not x or w < w0 or (w == w0 and (o.g < x.g or (o.g == x.g and (o.at or 0) > (x.at or 0))))) then
      out, w0 = ok, w
    end
  end
  return out
end

-- "No bounty" to somebody whose claim fits none. Everybody can invent claims, and each answer costs my own budget: only
-- when this character had a bounty on that player at all, seldom, and as a repetition. Who gets no answer asks again.
local noneAt, noneFrom, noneN = {}, nil, 0
local function sayNone(m, sk, full, r, had)
  local t = gt()
  if not had then return end
  if not noneFrom or t - noneFrom >= 3600 then
    noneFrom, noneN = t, 0
    for k, at in pairs(noneAt) do if t - at >= C.NONE_GAP then noneAt[k] = nil end end
  end
  if noneN >= C.NONE_HOUR or (noneAt[sk] and t - noneAt[sk] < C.NONE_GAP) then return end
  noneAt[sk], noneN = t, noneN + 1
  sendTo("Q", { to = full, key = m.key, t = m.t, b = m.b, s = 3, g = r and r.g or 0 }, "repeat")
end

local ON = {}
function ON.B(m, sk, full, level, at)
  if m.key == sk then return "self" end
  if m.t > at + Realm.C.CLOCK_SLACK then return "future" end
  if at >= m.t + life() then return "old" end
  if m.g < 1 or m.g > goldMax() then return "gold" end
  local l = d.heard[m.key]
  local r = l and l[sk]
  if r then
    if m.t < r.t then return "old" end
    if m.t == r.t then
      if r.e then return "ended" end
      if m.g < r.g then return "lower" end
      if m.g > r.g then r.g = m.g; changed(m.key) end
      return
    end
  end
  local open, here = 0, 0
  for key, x in pairs(d.heard) do
    local o = x[sk]
    if o and key ~= m.key and live(o, at) then open = open + 1 end
  end
  if open >= Realm.C.BOUNTY_OPEN_MAX then return "cap" end
  if not r then
    for _ in pairs(l or EMPTY) do here = here + 1 end
    if here >= C.PER_TARGET then
      local gone = givesWay(l, m.g, at)
      if not gone then return "full" end
      l[gone] = nil
    end
    if not makeRoom(at) then return "full" end
  end
  local row = Realm.Get(m.key)
  local was
  if r then
    was = r.was or {}
    table.insert(was, 1, { t = r.t, e = min(r.e or at, r.t + life()) })
    while #was > C.WAS_MAX do table.remove(was) end
  end
  l = d.heard[m.key]   -- (making room may have emptied it)
  if not l then l = {}; d.heard[m.key] = l end
  l[sk] = { by = full, g = m.g, t = m.t, at = at, lv = row and row.level or nil, was = was }
  changed(m.key)
end

function ON.b(m, sk, full, level, at)
  local r = posting(m.key, sk)
  if not r or r.t ~= m.t then return "unknown" end
  if r.e then return end
  r.e = at   -- the time this client heard it: nobody can end a bounty in the past
  changed(m.key)
end

function ON.C(m, sk, full, level, at)
  local _, mine = me()
  if m.to ~= mine then return "other" end
  if ownChar(full) or m.key == sk then return "self" end
  if m.t > at + Realm.C.CLOCK_SLACK then return "future" end
  if m.t < at - C.CLAIM_DAYS * DAY then return "old" end
  -- the own bounty he names, running or over
  local r, e = d.own[mine] and d.own[mine][m.key], nil
  local had = r ~= nil
  if r and r.t == m.b then e = r.t + life()
  else
    r = nil
    for _, x in ipairs(d.ended) do
      if x.key == m.key and x.char == mine then
        had = true
        if x.t == m.b then r, e = x, x.e end
      end
    end
  end
  local paid, his, all, waiting = false, 0, 0, 0
  for _, c in ipairs(d.claims) do
    if c.key == m.key and c.char == mine and c.b == m.b then
      if c.by == full and (math.abs(c.t - m.t) < C.SAME or c.state ~= "declined") then
        -- a repeat (one bounty, one claim of a shooter until it is declined)
        if c.q or not answered[c] or gt() - answered[c] >= C.RECEIPT_GAP then receipt(c, not c.q) end
        return "repeat"
      end
      if c.by == full then his = his + 1 end
      all = all + 1
      paid = paid or c.state == "paid"
    end
    if c.state == "open" or c.state == "later" then waiting = waiting + 1 end
  end
  local stands = r and m.t >= r.t - C.SKEW and m.t <= e + C.SKEW
  if not stands or paid or r.paid then
    sayNone(m, sk, full, r, had)
    return stands and "taken" or "none"
  end
  if his >= C.CLAIMS_PER_SHOOTER or all >= C.CLAIMS_PER_BOUNTY or waiting >= C.CLAIMS_MAX then return "full" end
  -- room for a waiting claim: the oldest settled one leaves
  while #d.claims >= C.CLAIMS_MAX do
    local i = #d.claims
    while i > 0 and (d.claims[i].state == "open" or d.claims[i].state == "later") do i = i - 1 end
    if i == 0 then return "full" end
    table.remove(d.claims, i)
  end
  local c = { key = m.key, name = (m.key:gsub("%-", " ", 1)), by = full, t = m.t, g = r.g, char = mine, b = m.b,
    state = "later", s = at, at = at, via = "realm", map = m.map, lv = level }
  table.insert(d.claims, 1, c)
  rank(c)
  receipt(c)
  count("claim")
  ns:Fire("REALM_CLAIM_NEW", c)
  changed(c.key)
  arm()
end

function ON.Q(m, sk, full, level, at)
  local myK, mine = me()
  local shooterKey = who(m.to)
  if m.s == 1 and shooterKey ~= sk then
    -- everybody: the poster says he paid, his bounty is over
    local r = posting(m.key, sk)
    if stood(r, m.b, m.t) then
      if r.t == m.b and not r.e then r.e = at; changed(m.key) end
      if shooterKey ~= myK then
        note(full, "rep", shooterKey, m.key, m.t)
        local p = d.morale[sk].paid[shooterKey]
        if p and p.k == m.key and math.abs(p.t - m.t) < C.SAME then settled(m.key, m.to, full, m.t, m.g) end
      end
    end
  end
  if m.to ~= mine then return "other" end
  for _, x in ipairs(d.earned) do
    if x.key == m.key and x.owner == full and x.char == mine and x.b == m.b and math.abs(x.t - m.t) < C.SAME then
      x.no = nil   -- (he knows of the kill)
      if m.g > x.g then x.g = m.g end
      x.rep = m.s == 1 and (x.rep or at) or nil
      if x.state == "paid" then   -- the own word counts more; now both have spoken
        if x.rep then RB.Named(x); settled(x.key, mine, full, x.t, x.g) end
        return
      end
      setEarned(x, STATE[m.s])
      if x.rep then RB.Named(x) end
      return
    end
  end
  return "unknown"
end

-- R and N count only for a bounty this client heard itself, that stood at the kill, and with the poster's own word (said)
function ON.R(m, sk, full, level, at)
  local ownerKey = who(m.to)
  if ownerKey == sk then return "self" end
  local _, mine = me()
  if m.to == mine then
    for _, c in ipairs(d.claims) do
      if c.key == m.key and c.by == full and c.char == mine and c.b == m.b and math.abs(c.t - m.t) < C.SAME then
        if c.conf then return "repeat" end
        if c.state ~= "paid" and c.state ~= "open" then return "state" end
        -- still open here: only noted (Evidence.received). A claimant must never book his own claim: that would end the
        -- bounty and prove a kill nobody saw
        c.conf, c.un = at, nil
        if c.state == "paid" then settled(c.key, full, mine, c.t, c.g) end
        changed(c.key)
        return
      end
    end
    return "unknown"
  end
  if not stood(posting(m.key, ownerKey), m.b, m.t) then return "unknown" end
  local mo = d.morale[ownerKey]
  local p = mo and mo.paid[sk]
  if p and p.k == m.key and math.abs(p.t - m.t) < C.SAME then return "repeat" end
  note(m.to, "paid", sk, m.key, m.t)
  local rep = d.morale[ownerKey].rep[sk]
  if rep and rep.k == m.key and math.abs(rep.t - m.t) < C.SAME then settled(m.key, full, m.to, m.t, m.g) end
  changed(m.key)
end

function ON.N(m, sk, full, level, at)
  local ownerKey = who(m.to)
  if ownerKey == sk then return "self" end
  if m.t > at - C.UNPAID_DAYS * DAY + Realm.C.CLOCK_SLACK then return "early" end
  if m.t < at - C.KEEP_DAYS * DAY then return "old" end
  local _, mine = me()
  if m.to == mine then
    for _, c in ipairs(d.claims) do
      if c.key == m.key and c.by == full and c.char == mine and c.b == m.b and math.abs(c.t - m.t) < C.SAME then
        if not c.un and not c.conf then c.un = at; changed(c.key) end
        return
      end
    end
    return "unknown"
  end
  local r = posting(m.key, ownerKey)
  if not stood(r, m.b, m.t) then return "unknown" end
  if r.lv and r.lv > 0 and level < r.lv - C.LEVEL_GAP then return "level" end
  local mo = d.morale[ownerKey]
  local p = mo and mo.paid[sk]
  if p and p.k == m.key and math.abs(p.t - m.t) < C.SAME then return "paid" end
  if mo and mo.open[sk] then return "repeat" end
  if not said(mo, sk, m.key, m.t) then return "unproven" end
  note(m.to, "open", sk, m.key, m.t)
  changed(m.key)
end

---------------------------------------------------------------------------
-- The messages (fields are texts; anything not exactly as written here is nothing)
---------------------------------------------------------------------------
local TIME = 2 ^ 40
local function whole(hi) return function(v) if not v:find("^%d+$") or #v > 13 then return nil end return int(tonumber(v), 0, hi) end end
local function isKey(v) return keyOK(v) end
local function isName(v) return nameOK(v) and v or nil end
local FIELDS = {
  B = { { "key", isKey }, { "g", whole(1e6) }, { "t", whole(TIME) } },
  b = { { "key", isKey }, { "t", whole(TIME) } },
  C = { { "to", isName }, { "key", isKey }, { "t", whole(TIME) }, { "b", whole(TIME) }, { "map", whole(99999) } },
  Q = { { "to", isName }, { "key", isKey }, { "t", whole(TIME) }, { "b", whole(TIME) }, { "s", whole(3) }, { "g", whole(99999) } },
  R = { { "to", isName }, { "key", isKey }, { "t", whole(TIME) }, { "b", whole(TIME) }, { "g", whole(99999) },
    { "h", function(v) return WAY[v] and v end } },
  N = { { "to", isName }, { "key", isKey }, { "t", whole(TIME) }, { "b", whole(TIME) } },
}
RB.FIELDS = FIELDS

function RB.Decode(kind, f)
  local spec = FIELDS[kind]
  if not spec or IsSecret(f) or type(f) ~= "table" or #f ~= #spec then return nil end
  local out = {}
  for i = 1, #spec do
    local v = Str(f[i])
    v = v and spec[i][2](v)
    if v == nil or v == false then return nil end
    out[spec[i][1]] = v
  end
  return out
end
function RB.Encode(kind, m)
  local out = {}
  for i, s in ipairs(FIELDS[kind]) do
    local v = m[s[1]]
    if type(v) == "number" then v = ("%.0f"):format(v) end
    if type(v) ~= "string" then return nil end
    out[i] = v
  end
  return out
end

function RB.Receive(kind, sender, m, meta)
  if not on() then return false, "off" end
  local sk, full = who(sender)
  local why
  if not sk then why = "sender"
  elseif sk == me() then why = "echo"
  elseif Realm.Muted(sender) then why = "muted"
  elseif type(m) ~= "table" then why = "broken"
  else
    count("recv." .. kind)
    local level = type(meta) == "table" and not IsSecret(meta) and meta.level or nil
    if not Realm.LevelOK(sender, level) then why = "level"   -- (the channel always names it)
    else
      why = ON[kind](m, sk, full, level, now())
      if on() then ownerSeen(full) end
    end
  end
  if why then drop(kind, why); return false, why end
  return true
end

---------------------------------------------------------------------------
-- Posting
---------------------------------------------------------------------------
-- true, or false and the reason: off | key | gold | me | ours | tier (not most wanted here) | lower (only more gold;
-- else take it back first) | cap | money | debt (an own debt is open for too long)
function RB.CanPost(key, gold)
  if not on() then return false, "off" end
  key = keyOK(key)
  if not key then return false, "key" end
  if not int(gold, 1, goldMax()) then return false, "gold" end
  local _, mine = me()
  if not mine then return false, "me" end
  local n, s = key:match("^([^%-]+)%-([^%-]+)$")
  local G = ns.Guild
  if G and G.WhoIs and G.WhoIs(n, s) then return false, "ours" end
  if Realm.Tier(key) ~= 2 then return false, "tier" end
  local at = now()
  expireOwn(at)
  local cnt, sum, have = 0, gold, nil
  for k, r in pairs(d.own[mine] or EMPTY) do
    if k == key then have = r else cnt = cnt + 1; sum = sum + r.g end
  end
  if have and gold < have.g then return false, "lower" end
  if not have and cnt >= Realm.C.BOUNTY_OPEN_MAX then return false, "cap" end
  -- the gold for all own running realm bounties must be there now (a client without the figure: not checked)
  local copper = Num(Call(rawget(_G, "GetMoney")))
  if copper and sum * 10000 > copper then return false, "money" end
  local D = ns.Debt
  for _, c in ipairs(D and D.Owed and (D.Owed()) or EMPTY) do
    -- (a realm claim counts from the day it was heard)
    if at - (finite(c.s) and c.s or c.t) > Realm.C.DEBT_BLOCK_DAYS * DAY then return false, "debt" end
  end
  return true
end

function RB.Post(key, gold)
  local ok, why = RB.CanPost(key, gold)
  if not ok then return false, why end
  local _, mine = me()
  local l = d.own[mine] or {}
  local r = l[key]
  if r and r.g == gold then return true end
  if r then r.g = gold
  else
    local t = now()
    for _, e in ipairs(d.ended) do if e.key == key and e.char == mine and e.t >= t then t = e.t + 1 end end
    r = { g = gold, t = t }
    l[key] = r
    d.own[mine] = l
  end
  sendB(key, r)
  count("post")
  changed(key)
  arm()
  return true
end

function RB.Withdraw(key)
  if not on() then return false, "off" end
  local _, mine = me()
  local r = mine and d.own[mine] and d.own[mine][key]
  if not r then return false, "none" end
  finish(mine, key, now())
  d.ended[1].hang = true
  sendEnd(d.ended[1], "new")
  changed(key)
  arm()
  return true
end

-- The player stops taking part (still on the channel, see RealmNet depart): his running bounties are taken back, those of
-- the character that is logged in (at most BOUNTY_OPEN_MAX) by a last message each. The other characters' ones cannot be
-- taken back by him: they hang at the others until they run out (RB.Hanging).
local function leave()
  if not on() then return end
  local _, mine = me()
  local all = {}
  expireOwn(now())
  for char, l in pairs(d.own) do for key in pairs(l) do all[#all + 1] = { char, key } end end
  for _, x in ipairs(all) do
    finish(x[1], x[2], now())
    local e = d.ended[1]
    e.hang = true
    if x[1] == mine then sendEnd(e, "new", true) end
    changed(x[2])
  end
end

-- The own bounties that are taken back here while others may go on showing them until they run out, because the word did
-- not go out (yet): { { key, name, g, t, left = seconds, char, mine }, ... }, newest first. Readable while the part is off.
function RB.Hanging()
  local out, at = {}, now()
  local _, mine = me()
  for _, e in ipairs(d and d.ended or EMPTY) do
    if e.hang and not e.paid and at < e.t + life() then
      out[#out + 1] = { key = e.key, name = (e.key:gsub("%-", " ", 1)), g = e.g, t = e.t, left = e.t + life() - at, char = e.char,
        mine = e.char == mine }
    end
  end
  -- (switched off without the chance to take them back)
  for char, l in pairs(d and not Realm.Enabled() and d.own or EMPTY) do
    for key, r in pairs(l) do
      if live(r, at) then
        out[#out + 1] = { key = key, name = (key:gsub("%-", " ", 1)), g = r.g, t = r.t, left = r.t + life() - at, char = char, mine = char == mine }
      end
    end
  end
  table.sort(out, byT)
  return out
end

---------------------------------------------------------------------------
-- Reading
---------------------------------------------------------------------------
-- The paying habit of a poster, and a number: none (nothing confirmed yet) | paid, confirmed payments by different
-- shooters | reported (he says so, no shooter did) | open, own debts or records between him and me | unpaid, shooters who
-- got nothing (from C.UNPAID_SHOOTERS on; below it nobody hears that somebody complained).
function RB.Morale(name)
  if not on() then return "none", 0 end
  local ok, full = who(name)
  if not ok then return "none", 0 end
  local m = d.morale[ok]
  local from = now() - C.KEEP_DAYS * DAY
  local function n(field)
    local c = 0
    for _, w in pairs(m and m[field] or EMPTY) do if w.t > from and (field ~= "paid" or w.q) then c = c + 1 end end
    return c
  end
  local bad = n("open")
  if bad >= Realm.C.UNPAID_SHOOTERS then return "unpaid", bad end
  local open = 0
  local isMe = ownChar(full)
  for _, c in ipairs(isMe and d.claims or EMPTY) do if c.char == full and c.state == "open" then open = open + 1 end end
  for _, x in ipairs(isMe and EMPTY or d.earned) do
    if x.owner == full and (x.state == "open" or x.state == "sent") then open = open + 1 end
  end
  if open > 0 then return "open", open end
  local good, rep = n("paid"), n("rep")
  if isMe then
    good, rep = 0, 0
    for _, c in ipairs(d.claims) do
      if c.char == full and c.state == "paid" then if c.conf then good = good + 1 else rep = rep + 1 end end
    end
  end
  if good > 0 then return "paid", good end
  if rep > 0 then return "reported", rep end
  for _, x in ipairs(d.earned) do if x.owner == full and x.state == "reported" then rep = rep + 1 end end
  if rep > 0 then return "reported", rep end
  return "none", 0
end

local function shows(key) return on() and type(key) == "string" and not IsSecret(key) and Realm.Tier(key) == 2 end

-- a bounty to show on key? Only while he is most wanted for this client
function RB.Has(key)
  if not on() or type(key) ~= "string" or IsSecret(key) then return false end
  local at = now()
  local any = false
  for _, r in pairs(d.heard[key] or EMPTY) do
    if live(r, at) and not Realm.Muted(r.by) and not ownChar(r.by) then any = true; break end
  end
  if not any then
    for _, l in pairs(d.own) do if l[key] and live(l[key], at) then any = true; break end end
  end
  return any and shows(key)
end

-- is there any bounty in reach to show? Stops at the first one, never builds the list
function RB.Any()
  if not on() then return false end
  for key in pairs(d.heard) do if RB.Has(key) then return true end end
  for _, l in pairs(d.own) do for key in pairs(l) do if RB.Has(key) then return true end end end
  return false
end

-- { { by, g, t, left = seconds, own, mine = of this char, morale, count }, ... }, most gold first
function RB.Rows(key)
  local out = {}
  if not RB.Has(key) then return out end
  local at = now()
  local _, mine = me()
  local function add(by, r, own)
    local m, n = RB.Morale(by)
    out[#out + 1] = { by = by, g = r.g, t = r.t, left = r.t + life() - at, own = own, mine = by == mine, morale = m, count = n }
  end
  for _, r in pairs(d.heard[key] or EMPTY) do
    if live(r, at) and not Realm.Muted(r.by) and not ownChar(r.by) then add(r.by, r, false) end
  end
  for char, l in pairs(d.own) do if l[key] and live(l[key], at) then add(char, l[key], true) end end
  table.sort(out, function(a, b) if a.g ~= b.g then return a.g > b.g end return a.by < b.by end)
  return out
end

-- gold on key, number of posters; posters marked "unpaid" stand in Rows but not in the sum
function RB.Total(key)
  local sum, n = 0, 0
  for _, r in ipairs(RB.Rows(key)) do if r.morale ~= "unpaid" then sum = sum + r.g; n = n + 1 end end
  return sum, n
end

-- the running bounties of this account: { { key, name, g, t, left, char, mine, shown = he is most wanted here }, ... }
function RB.OwnList()
  local out = {}
  if not on() then return out end
  local at = now()
  local _, mine = me()
  for char, l in pairs(d.own) do
    for key, r in pairs(l) do
      if live(r, at) then
        out[#out + 1] = { key = key, name = (key:gsub("%-", " ", 1)), g = r.g, t = r.t, left = r.t + life() - at, char = char,
          mine = char == mine, shown = Realm.Tier(key) == 2 }
      end
    end
  end
  table.sort(out, byT)
  return out
end

-- a confirmed payment for the kill of key by shooter at t (both sides spoke): the poster's name,
-- else nil. RealmHonor.lua takes it as proof of the kill.
function RB.Confirmed(key, shooter, t)
  if not on() or not finite(t) then return nil end
  local sk, full = who(shooter)
  if not sk then return nil end
  local function hit(x) return x and x.k == key and math.abs(x.t - t) < C.SAME end
  for _, m in pairs(d.morale) do if hit(m.paid[sk]) and hit(m.rep[sk]) then return m.by end end
  for _, c in ipairs(d.claims) do
    if c.key == key and c.by == full and c.state == "paid" and c.conf and math.abs(c.t - t) < C.SAME then return c.char end
  end
  for _, x in ipairs(d.earned) do
    if x.key == key and x.char == full and x.state == "paid" and x.rep and math.abs(x.t - t) < C.SAME then return x.owner end
  end
  return nil
end

---------------------------------------------------------------------------
-- The round: repeats, reminders, expiry. One timer that only runs while there is something of my own to tell.
---------------------------------------------------------------------------
local function remind(at)
  for i = #C.REMIND, 1, -1 do
    local days, out = C.REMIND[i], nil
    for _, c in ipairs(d.claims) do
      if c.state == "open" and (c.rm or 0) < days and at - (c.s or c.t) >= days * DAY then
        c.rm = days
        out = out or {}
        out[#out + 1] = c
      end
    end
    if out then ns:Fire("REALM_REMIND", out, days) end
  end
end

-- sends what is due (at most C.ROUND_MAX messages); returns whether another round is needed
function RB.Round()
  if not on() then return false end
  local _, mine = me()
  local at = now()
  expireOwn(at)
  remind(at)
  local n, again = 0, false
  local function may() again = true; if n >= C.ROUND_MAX then return false end n = n + 1; return true end
  for _, c in ipairs(d.claims) do
    if c.state == "open" then again = true end
    if c.q and c.char == mine and may() then receipt(c) end
  end
  for key, r in pairs(d.own[mine] or EMPTY) do if may() then sendB(key, r, "repeat") end end
  for _, e in ipairs(d.ended) do
    if e.char == mine and at < e.t + life() then
      again = true
      if at - (e.at or 0) >= C.END_GAP and may() then sendEnd(e, "repeat") end
    end
  end
  -- "paid", to all once a day as the shooter's R: only both words together prove the kill, and who was offline in the
  -- minute of the payment would never hear the first one
  for _, c in ipairs(d.claims) do
    if c.state == "paid" and c.char == mine and at - (c.pa or 0) < C.WORD_DAYS * DAY then
      again = true
      if at - (c.qs or 0) >= C.WORD_GAP and may() then
        c.qs = at
        send("Q", { to = c.by, key = c.key, t = c.t, b = c.b, s = 1, g = c.g }, { prio = "repeat" })
      end
    end
  end
  for _, x in ipairs(d.earned) do
    if x.char == mine then
      local word = (x.un and at - x.t < C.KEEP_DAYS * DAY and x.state ~= "gone") or (x.state == "paid" and not x.as and at - (x.pa or 0) < C.WORD_DAYS * DAY)
      if word then
        again = true
        if at - (x.rs or 0) >= C.WORD_GAP and may() then sendWord(x) end
      end
    end
  end
  -- claims again, also without a word of the poster: is his bounty over, he has nothing to say that would call them up.
  -- Those not asked for the longest time first, so that many into the silence never keep the others waiting
  local due = {}
  for _, x in ipairs(d.earned) do
    if x.char == mine and claims(x, at) then
      again = true
      if mayResend(x, at, true) then due[#due + 1] = x end
    end
  end
  table.sort(due, function(a, b) return (a.c or 0) < (b.c or 0) end)
  for i = 1, min(#due, C.CLAIM_ROUND) do if may() then sendC(due[i], due[i].no ~= nil and heardSince(due[i], at)) end end
  return again
end

arm = function(delay)
  local After = _G.C_Timer and _G.C_Timer.After
  if armed or not After then return end
  armed = true
  local j = Realm.C.REPEAT_JITTER
  After(delay or Realm.C.REPEAT_EVERY + math.random(-j, j), function()
    armed = false
    local ok, again = pcall(RB.Round)
    if not ok then if ns.ReportError then ns.ReportError(again) end return end
    if again then arm() end
  end)
end

---------------------------------------------------------------------------
-- The client: the own killing blow, gold that comes in
---------------------------------------------------------------------------
local lateKills = {}    -- own killing blows while the start still looks through the table (load): { GUID, time }
local function killOf(target, t)
  local G = ns.Guild
  local key = G and G.KeyOfGUID and G.KeyOfGUID(target, function(k) return d.heard[k] ~= nil end)
  if key then onKill(key, t) end
end
local function onPartyKill(_, attacker, target)
  local starting = job ~= nil and Realm.Enabled()
  if not on() and not starting then return end
  attacker, target = Str(attacker), Str(target)
  if not attacker or not target or not target:find("^Player%-") then return end
  if attacker ~= Str(Call(_G.UnitGUID, "player")) and attacker ~= Str(Call(_G.UnitGUID, "pet")) then return end
  if not Util.IsOpenWorld() then return end
  local A = ns.Attribution
  if A and A.DuelFoe and A.DuelFoe(target) then return end
  if starting then lateKills[#lateKills + 1] = { target, now() } else killOf(target, now()) end
end

-- a trade: the partner's gold once both accepted, booked when the client says it is complete (as Debt.lua does with mine)
local trade
local function tradeMoney()
  if not trade then return end
  local copper = Num(Call(rawget(_G, "GetTargetTradeMoney")))
  if not copper or (trade.final and copper == 0) then return end   -- (the window may be emptied before it closes)
  trade.copper, trade.final = copper, nil
end
local function onTradeShow()
  trade = nil
  if not on() then return end
  local n, s = Call(_G.UnitName, "NPC")
  n, s = Str(n), Str(s)
  if n then trade = { from = s and (n .. " " .. s) or n, copper = 0 } end
end
local function yes(v) v = Num(v) or Util.True(v); return v == 1 or v == true end
local function onTradeAccept(_, mine, theirs)
  if not trade then return end
  if not trade.final then tradeMoney() end
  trade.saw = true
  if yes(mine) and yes(theirs) then trade.final = trade.copper end
end
local function onInfo(_, a, b)
  local msg, done = Str(b) or Str(a), Str(rawget(_G, "ERR_TRADE_COMPLETE"))
  if not trade or not msg or msg ~= done then return end
  local t = trade
  trade = nil
  local copper = t.final or (not t.saw and t.copper) or 0
  if copper >= 10000 then RB.Incoming(t.from, floor(copper / 10000), "trade") end
end

-- A letter: when the player takes its gold. An emptied letter leaves the inbox and the next one gets its number, so two
-- letters of the same sum look alike: a second click on one letter it is only while the inbox still holds as many.
local lastLetter
local function onLetter(index)
  if not on() then return end
  index = Num(index)
  local info = rawget(_G, "GetInboxHeaderInfo")
  if not index or type(info) ~= "function" then return end
  local _, _, sender, _, copper = Call(info, index)
  sender, copper = Str(sender), Num(copper)
  if not sender or not copper or copper < 10000 then return end
  local id = index .. "\t" .. sender .. "\t" .. copper
  local n = Num(Call(rawget(_G, "GetInboxNumItems")))
  if lastLetter and lastLetter[1] == id and lastLetter[3] == n and gt() - lastLetter[2] < (n and C.LETTER_SAME or C.LETTER_BLIND) then
    return
  end
  lastLetter = { id, gt(), n }
  RB.Incoming(sender, floor(copper / 10000), "mail")
end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
local function safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
end
local LIMIT = { B = { 6, 40 }, b = { 6, 40 }, C = { 4, 20 }, Q = { 6, 40 }, R = { 4, 20 }, N = { 4, 20 } }
local registered = false
local function register()
  local N = ns.RealmNet
  if registered or not (N and N.Register) then return end
  registered = true
  for kind, l in pairs(LIMIT) do
    N.Register(kind, {
      decode = function(f) return RB.Decode(kind, f) end,
      encode = function(m) return RB.Encode(kind, m) end,
      handle = function(sender, m, meta) RB.Receive(kind, sender, m, meta) end,
      perMinute = l[1], perHour = l[2], whisper = kind == "C" or kind == "Q",
    })
  end
end

-- The table is looked through: what is owed and earned at once (the debts are shown while the part is off, too), the
-- bounties heard and the words about posters in pieces of C.START_STEP, one per frame, when they are many. Until the
-- last one this part is not on(), and an own killing blow waits.
local function load(r)
  local t, mine = r.bounty, {}
  if d ~= t then lateKills = {} end   -- (kills of another table belong nowhere here)
  job, ready, d = mine, false, nil
  local units, left = 0, 0
  for _, f in ipairs({ "heard", "morale" }) do
    for _ in pairs(type(t[f]) == "table" and t[f] or EMPTY) do units = units + 1 end
  end
  local After = units > C.START_STEP and _G.C_Timer and _G.C_Timer.After
  local co = coroutine.create(function()
    RB.Sanitize(t, now(), After and function()
      if left == 0 then coroutine.yield() end
      left = left - 1
    end)
  end)
  local function step()
    if job ~= mine then return end   -- another start came in between
    local ok, err = coroutine.resume(co)
    if not ok then
      job, d = nil, nil
      if ns.ReportError then ns.ReportError(err) end
      return
    end
    d = t
    left = C.START_STEP
    if coroutine.status(co) ~= "dead" then return After(0, step) end
    job, ready = nil, true
    local late = lateKills
    lateKills = {}
    if on() then for i = 1, #late do killOf(late[i][1], late[i][2]) end end
    local key = After and next(d.heard)
    if key and on() then changed(key) end
  end
  step()
end

local function start()
  local db = ns.Store and ns.Store.DB and ns.Store.DB()
  local r = type(db) == "table" and db.realm
  if type(r) ~= "table" then d, job, running = nil, nil, false; return end
  local want = Realm.Enabled()
  if want then register() end
  if type(r.bounty) ~= "table" and want then r.bounty = {} end
  if type(r.bounty) ~= "table" then d, job = nil, nil
  elseif d ~= r.bounty then load(r); running = false end
  if not want then running = false; return end
  if running then return end
  running = true
  told, trade = {}, nil
  if not started then
    started = true
    ns:RegisterEvent("PARTY_KILL", safe(onPartyKill))
    ns:RegisterEvent("TRADE_SHOW", safe(onTradeShow))
    ns:RegisterEvent("TRADE_MONEY_CHANGED", safe(tradeMoney))
    ns:RegisterEvent("TRADE_ACCEPT_UPDATE", safe(onTradeAccept))
    ns:RegisterEvent("UI_INFO_MESSAGE", safe(onInfo))
    local hook = rawget(_G, "hooksecurefunc")
    for _, f in ipairs({ "TakeInboxMoney", "AutoLootMailItem" }) do
      if type(hook) == "function" and type(rawget(_G, f)) == "function" then pcall(hook, f, safe(onLetter)) end
    end
    ns:On("REALM_LEAVING", leave)
    ns:On("REALM_TIER", function(key, old, new)
      if on() and (old == 2 or new == 2) and (d.heard[key] ~= nil) then changed(key) end
    end)
  end
  arm(Realm.C.JOIN_DELAY + 50)   -- the first round a minute after the start: the channel is up by then
end
ns:On("READY", function() d, running = nil, false; start() end)
ns:On("REALM_STATE", start)
