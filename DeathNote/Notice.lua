local ADDON, ns = ...

-- DeathNote - Notice.lua (1.10.0 announce): the notice board. When a guildmate or friend posts a bounty or puts somebody
-- on the hit list, the book shows it once as a notice ("Anna puts 50g on Grimm Bart"); a raised bounty counts as new, a
-- lowered one does not. Bounty.lua and Sync.lua fire BOUNTY_ARRIVED and HUNT_ARRIVED for data that is new to the book;
-- here it is checked against what the book has reported before (kept across /reload and days), gathered and shown.
-- Not annoying (hard rule): never in combat, never in an instance, battleground or arena (it waits until after), never
-- while another notice stands (it waits behind it), one notice per moment: what comes in the first seconds after
-- logging in or in one wave becomes one notice ("3 new bounties, 240g in all"), and in the running game at most one
-- notice per Notice.GAP seconds (more gather in the next one). Switch alert.board (House Rules, sheet Alert, on by
-- default); off: one quiet chat line for a bounty, under the switch for hit list news (calls keep the chat line of
-- 1.2.0). Never for own characters, muted friends, targets hidden for me, pardoned ones, own chars or guildmates as the
-- target. The display is Extras.Board (Extras.lua); without it (a client that has not loaded this version's Extras.lua)
-- nothing is shown and nothing is marked as reported.
-- Data: DeathNoteDB.announce = { seen = { [id] = { g = whole gold (0 for a call), t = time reported } } }, id =
-- "B" or "J" .. key .. "\0" .. lower name of the poster. At most Notice.SEEN_MAX, each Notice.SEEN_DAYS days, cleaned
-- when the book loads (broken records out). An older book ignores the table.

local Notice = {}
ns.Notice = Notice

Notice.GATHER = 4            -- seconds a new arrival waits for more (a call and a bounty of one player come apart)
Notice.LOGIN_QUIET = 40      -- seconds after logging in (or a reload): everything arriving then is one notice
Notice.GAP = 60              -- at most one notice per this many seconds in the running game
Notice.RETRY = 3             -- seconds before trying again while another notice stands or the first start asks
Notice.SEEN_MAX = 300
Notice.SEEN_DAYS = 30
Notice.PENDING_MAX = 40
Notice.RAISE_GAP = 1800      -- fix L7: raises of one poster on one target: at most one notice per this many seconds

local L, Fmt = ns.L, ns.F
local function Look() return ns.Look end
local function issecret(v) local f = rawget(_G, "issecretvalue"); return f ~= nil and f(v) and true or false end
local function Str(v) return type(v) == "string" and not issecret(v) and v ~= "" and v or nil end
local function now() return time() end
local function gt() return GetTime() end

---------------------------------------------------------------------------
-- What the book has reported (saved)
---------------------------------------------------------------------------
local function store()
  local S = ns.Store
  local db = S and S.DB and S.DB()
  if type(db) ~= "table" then return nil end
  if type(db.announce) ~= "table" then db.announce = {} end
  if type(db.announce.seen) ~= "table" then db.announce.seen = {} end
  return db.announce.seen
end

function Notice.Id(kind, key, by)
  return kind .. key .. "\0" .. by:lower()
end

-- broken records out, old ones out, at most SEEN_MAX (the oldest go); t = now (tests pass their own)
function Notice.Sanitize(seen, t)
  if type(seen) ~= "table" then return {} end
  t = t or now()
  local age = Notice.SEEN_DAYS * 86400
  local n, list = 0, {}
  for id, r in pairs(seen) do
    local ok = type(id) == "string" and #id <= 200 and type(r) == "table" and type(r.t) == "number" and r.t == r.t
      and type(r.g) == "number" and r.g == r.g and r.g >= 0 and r.g <= 1e6
    if ok and (r.t < t - age or r.t > t + 86400) then ok = false end
    if not ok then seen[id] = nil else n = n + 1; list[n] = id end
  end
  if n > Notice.SEEN_MAX then
    table.sort(list, function(a, b) return seen[a].t < seen[b].t end)
    for i = 1, n - Notice.SEEN_MAX do seen[list[i]] = nil end
  end
  return seen
end

-- new for the book? A bounty: not reported, or now more gold than reported; a call: not reported
function Notice.IsNew(kind, key, by, g)
  local seen = store()
  if not seen then return true end
  local r = seen[Notice.Id(kind, key, by)]
  if not r or r.t < now() - Notice.SEEN_DAYS * 86400 then return true end
  return kind == "B" and (g or 0) > r.g
end

-- fix JN2: a bounty of others ended the way the book ends it (Bounty.lua BOUNTY_ENDED): the memory keeps the time of its
-- last notice (the brake of RAISE_GAP) but no amount any more, so a bounty posted again is new
function Notice.OnEnded(key, by)
  local seen = store()
  local r = seen and type(key) == "string" and type(by) == "string" and seen[Notice.Id("B", key, by)]
  if r then r.g, r.e = 0, true end
end

function Notice.Forget(kind, key, by)
  local seen = store()
  if seen then seen[Notice.Id(kind, key, by)] = nil end
end

function Notice.Mark(kind, key, by, g)
  local seen = store()
  if not seen then return end
  local id = Notice.Id(kind, key, by)
  local r = seen[id]
  local gg = math.max(g or 0, r and r.g or 0)
  if kind == "B" then gg = g or 0 end
  seen[id] = { g = gg, t = now() }
  local n = 0
  for _ in pairs(seen) do n = n + 1 end
  if n > Notice.SEEN_MAX then Notice.Sanitize(seen) end
end

---------------------------------------------------------------------------
-- Who and what never comes
---------------------------------------------------------------------------
local function GCall(fn, ...)
  local G = ns.Guild
  local f = type(G) == "table" and G[fn]
  if type(f) ~= "function" then return nil end
  local ok, a = pcall(f, ...)
  if ok then return a end
  return nil
end

local function muted(char)
  local F = ns.Friends
  if not (type(F) == "table" and type(F.Muted) == "function") then return false end
  local ok, m = pcall(F.Muted, char)
  return ok and m and true or false
end

-- may a notice about `key` by `by` come at all? (checked when it arrives and again when it is shown)
function Notice.Allowed(key, by)
  if not Str(key) or not Str(by) then return false end
  if GCall("IsOwnChar", by) or GCall("IsOwnChar", (by:gsub(" ", "-"))) then return false end
  if muted(by) then return false end
  if GCall("HuntHidden", key) then return false end
  local spaced = key:gsub("%-", " ")
  if GCall("IsOwnChar", key) or GCall("IsOwnChar", spaced) or GCall("IsGuildmate", key) or GCall("IsGuildmate", spaced) then
    return false
  end
  local S = ns.Store
  local e = S and S.Get and S.Get(key)
  if type(e) == "table" and e.status == "pardoned" then return false end
  return true
end

-- the bounty of `by` on key that stands now (whole gold) or nil
local function standing(key, by)
  local X = ns.Bounty
  if not (X and X.Others) then return nil end
  local ok, sum, rows = pcall(X.Others, key)
  if not ok or type(rows) ~= "table" then return nil end
  local low = by:lower()
  for _, r in ipairs(rows) do
    if type(r) == "table" and type(r.char) == "string" and r.char:lower() == low then return tonumber(r.g) end
  end
  return nil
end

-- all of the bounty on key now (others without muted friends, and the own one)
local function total(key)
  local X = ns.Bounty
  local g = 0
  if X and X.Others then
    local ok, _, rows = pcall(X.Others, key)
    if ok and type(rows) == "table" then
      for _, r in ipairs(rows) do
        if type(r) == "table" and type(r.char) == "string" and not muted(r.char) then g = g + (tonumber(r.g) or 0) end
      end
    end
  end
  if X and X.Own then
    local ok, o = pcall(X.Own, key)
    if ok and type(o) == "number" then g = g + o end
  end
  return math.floor(g)
end

---------------------------------------------------------------------------
-- Gathering
---------------------------------------------------------------------------
local pending, order = {}, {}      -- id (key\0by) -> item; order of arrival
local planned, retry, held = false, false, nil
local loginAt, lastAt

local function pkey(key, by) return key .. "\0" .. by:lower() end

local function add(key, by, src)
  local id = pkey(key, by)
  local x = pending[id]
  if not x then
    if #order >= Notice.PENDING_MAX then return nil end
    x = { key = key, by = by, src = src, at = gt() }
    pending[id] = x
    order[#order + 1] = id
  end
  return x
end

local flush
-- the earliest moment the next notice may show: the quiet after logging in and the gap after the last notice
local function earliest(t)
  local due = t
  if loginAt and t - loginAt < Notice.LOGIN_QUIET then due = math.max(due, loginAt + Notice.LOGIN_QUIET) end
  if lastAt and t - lastAt < Notice.GAP then due = math.max(due, lastAt + Notice.GAP) end
  return due
end
-- fix L3 (hunt 1.10.0): every plan has its number; a flush from elsewhere (the end of a fight, a retry) makes older
-- timers stale, and a stale timer shows nothing
local planId = 0
local function plan(soon)
  if planned or #order == 0 then return end
  local t = gt()
  local due = math.max(earliest(t), t + (soon and 0.1 or Notice.GATHER))
  planned = true
  planId = planId + 1
  local id = planId
  local After = C_Timer and C_Timer.After
  if After then After(due - t, function() if id == planId then flush() end end) else flush() end
end

-- a bounty of others arrived (Bounty.lua): row = { key, by, g, prev, t, src }
function Notice.OnBounty(row)
  if type(row) ~= "table" or not Str(row.key) or not Str(row.by) then return end
  local g = tonumber(row.g)
  if not g or g < 1 then return end
  if row.prev and g <= row.prev then return end
  if not Notice.Allowed(row.key, row.by) then return end
  -- fix L4/JN2: a bounty whose last one ended as the book ends it (Notice.OnEnded: r.e) counts as new whatever amount
  -- was reported; "Empty guild book", a sync or a reload are no end (they never reach OnEnded)
  if not Notice.IsNew("B", row.key, row.by, g) then return end
  -- fix L7/JN3 (decision): within RAISE_GAP of the last notice about this poster and target a raise, and also a bounty
  -- taken back and posted again, is kept quietly (the book shows the sum anyway); another poster on the same target
  -- stays a notice of its own (under the gap of GAP)
  do
    local seen = store()
    local r = seen and seen[Notice.Id("B", row.key, row.by)]
    if r and now() - r.t < Notice.RAISE_GAP then r.g, r.e = math.max(r.g, math.floor(g)), nil; return end
  end
  local x = add(row.key, row.by, row.src)
  if not x then return end
  x.g = math.floor(g)
  -- raised: the amount it had when the book last reported it
  local seen = store()
  local r = seen and seen[Notice.Id("B", row.key, row.by)]
  if r and r.g > 0 then x.prev = r.g elseif row.prev and row.prev > 0 then x.prev = row.prev end
  plan()
end

-- a call on the hit list arrived (Sync.lua): row = { key, by, why, t, src }
function Notice.OnHunt(row)
  if type(row) ~= "table" or not Str(row.key) or not Str(row.by) then return end
  if not Notice.Allowed(row.key, row.by) then return end
  -- fix L4: Sync.lua fires only for a call new to the book (this poster had none on him: a first one, or a new one after
  -- a call-off, a complete answer without it, expiry); a repeat never comes here, so it is always news
  Notice.Forget("J", row.key, row.by)
  local x = add(row.key, row.by, row.src)
  if not x then return end
  x.hunt = true
  x.why = Str(row.why)
  plan()
end

---------------------------------------------------------------------------
-- Showing
---------------------------------------------------------------------------
function Notice.On()
  local K = Look()
  return not (K and K.Setting and K.Setting("alert.board", true) == false)
end
-- the hit list's chat line of 1.2.0 stays only while the notice is off (Extras.lua asks)
function Notice.TakesHunts()
  return Notice.On() and ns.Extras ~= nil and ns.Extras.Board ~= nil
end

local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end
local function inInstance()
  local f = rawget(_G, "IsInInstance")
  if not f then return false end
  local ok, inside, kind = pcall(f)
  if not ok or issecret(inside) or issecret(kind) then return false end
  return inside == true or (kind ~= nil and kind ~= "none")
end
Notice.InInstance = inInstance

-- the name of a target as the book shows it
local function nameOf(key)
  local K = Look()
  local S = ns.Store
  local e = S and S.Get and S.Get(key)
  if e and K then return K.Name(e), e end
  local h = GCall("Hunt", key, "all") or GCall("Get", key, "all")
  if type(h) == "table" and K then return K.Name(h), nil, h end
  return (key:gsub("%-", " ")), nil
end

local function poster(x)
  local K = Look()
  -- a friend outside the guild is named in full (as the hit list's chat line of 1.2.0 does)
  if x.src == "friends" then return x.by end
  return K and K.First(x.by) or x.by
end

local function gold(n)
  local GF = ns.UI and ns.UI.Kit and ns.UI.Kit.GF
  return (GF and GF.Gold) and GF.Gold(n) or Fmt(L.MONEY_GOLD, { count = n })
end

-- second line of a notice about one target: "In your book: 2× killed", else level and where he was seen last
local function info(key, e, h)
  local K = Look()
  if not K then return nil end
  if e then return Fmt(L.AN_IN_BOOK, { tally = K.Tally(e) }) end
  local row = h or GCall("Hunt", key, "all") or GCall("Get", key, "all")
  local parts = {}
  local lvl = type(row) == "table" and tonumber(row.level)
  if lvl and lvl >= 1 then parts[#parts + 1] = Fmt(L.POSTER_LEVEL, { level = math.floor(lvl) }) end
  local ls = type(row) == "table" and type(row.lastSeen) == "table" and row.lastSeen
  if ls and Str(ls.zone) and type(ls.t) == "number" then
    parts[#parts + 1] = Fmt(L.POSTER_LAST_SEEN_IN, { zone = ls.zone, time = K.Ago(ls.t) or "" })
  end
  if #parts == 0 then return nil end
  -- fix O4: { full, short }: the level alone when the place does not fit (Extras.ShowBoard)
  return { K.Join(parts[1], parts[2]), parts[1] }
end

local function openPosted(key)
  local UI, BU = ns.UI, ns.BountyUI
  if not (UI and UI.Open) then return end
  UI.Open()
  if BU then BU.view = "posted"; BU.sel = key end
  if UI.SetFilter then UI.SetFilter("bounty") end
  local k = UI.Kit
  if k and k.Refresh then pcall(k.Refresh) end
end
local function openHunt(key)
  local UI = ns.UI
  if UI and UI.ShowHunts then UI.ShowHunts(key) end
end

-- the notice for one item (a bounty, a call, or both of one player on one target)
function Notice.SpecOne(x)
  local name, e, h = nameOf(x.key)
  local by = poster(x)
  local spec = { key = x.key, board = true }
  if x.g then
    spec.kicker, spec.big, spec.gold = L.AN_KICKER_BOUNTY, gold(x.g), true
    local s
    if x.hunt then s = Fmt(L.AN_HUNT_POST, { name = by, target = name, gold = gold(x.g) })
    elseif x.prev and x.prev > 0 and x.g > x.prev then s = Fmt(L.AN_RAISE, { name = by, target = name, gold = gold(x.g) })
    else s = Fmt(L.AN_POST, { name = by, target = name, gold = gold(x.g) }) end
    local all = total(x.key)
    spec.line = all > x.g and { Fmt(L.AN_TOTAL, { text = s, gold = gold(all) }), s } or s
    spec.open = function() openPosted(x.key) end
  else
    spec.kicker, spec.big = L.AN_KICKER_HUNT, name
    local s = Fmt(L.AN_HUNT, { name = by, target = name })
    spec.line = x.why and { Fmt(L.HUNT_LINE_REASON, { text = s, reason = x.why }), s } or s
    spec.open = function() openHunt(x.key) end
  end
  spec.info = info(x.key, e, h)
  spec.inBook = e ~= nil
  -- the two small buttons: into the own book (not when he is in it already) and bid too
  local BU = ns.BountyUI
  if not spec.inBook and BU and BU.ToOwnBook then spec.adopt = function() BU.ToOwnBook(x.key) end end
  if BU and BU.OpenPost then spec.bid = function() local UI = ns.UI; if UI and UI.Open then UI.Open() end; BU.OpenPost(x.key) end end
  return spec
end

-- one notice for several ("3 new bounties, 240g in all" · "Highest: 100g on Grimm Bart from Anna")
function Notice.SpecMany(items)
  local nb, nh, sum, top = 0, 0, 0, nil
  local hunters, targets = {}, {}
  for _, x in ipairs(items) do
    if x.g then
      nb = nb + 1; sum = sum + x.g
      if not top or x.g > top.g then top = x end
    end
    if x.hunt then nh = nh + 1; hunters[#hunters + 1] = x.by; targets[#targets + 1] = (nameOf(x.key)) end
  end
  local K = Look()
  local spec = { board = true, many = true }
  if nb > 0 then
    spec.kicker, spec.big, spec.gold = L.AN_KICKER_BOUNTY, gold(sum), true
    local s = Fmt(L.AN_SUM_BOUNTY, { count = nb, gold = gold(sum) })
    spec.line = nh > 0 and { K.Join(s, Fmt(L.AN_SUM_HUNT, { count = nh })), s } or s
    spec.info = Fmt(L.AN_SUM_TOP, { gold = gold(top.g), target = (nameOf(top.key)), name = poster(top) })
    spec.key = top.key
    spec.open = function() openPosted(top.key) end
  else
    spec.kicker, spec.big = L.AN_KICKER_HUNT, Fmt(L.AN_SUM_HUNT, { count = nh })
    spec.line = K.NameList(targets, 3)
    spec.info = Fmt(L.HUNT_LINE_BY, { names = K.NameList(hunters, 2) })
    spec.key = items[1].key
    spec.open = function() openHunt(items[1].key) end
  end
  return spec
end

local function chat(s) if ns.Util and ns.Util.Print then ns.Util.Print(s) end end

local function later(s)
  if retry then return end
  retry = true
  local After = C_Timer and C_Timer.After
  if After then After(s, function() retry = false; flush() end) end
end

flush = function()
  planned = false
  planId = planId + 1
  if #order == 0 then return end
  local X = ns.Extras
  local on = Notice.On() and X and X.Board
  -- what is still true now (a bounty taken back or lowered, a call called off, a rule that came meanwhile)
  local items = {}
  local A = ns.Alert
  for _, id in ipairs(order) do
    local x = pending[id]
    if x and Notice.Allowed(x.key, x.by) then
      if x.g then
        local g = standing(x.key, x.by)
        if not g or g < x.g then x.g = nil else x.g = math.floor(g) end
      end
      if x.hunt then
        local h = GCall("Hunt", x.key, "all")
        local still = false
        if type(h) == "table" and type(h.names) == "table" then
          for _, c in ipairs(h.names) do if type(c) == "string" and c:lower() == x.by:lower() then still = true end end
        end
        x.hunt = still or nil
      end
      if x.g or x.hunt then items[#items + 1] = x end
    end
  end
  if #items == 0 then pending, order = {}, {}; return end
  if on then
    -- never in combat (after it), never inside (when out), never over another notice or the first start (a moment later)
    if inCombat() then held = "combat"; return end
    if inInstance() then held = "instance"; return end
    if X.BoardBusy and X.BoardBusy() then later(Notice.RETRY); return end
    -- fix L3: the gap of Notice.GAP (and the quiet after logging in) is checked when it would show, not only when it
    -- was planned: too early, it is planned again for the first allowed moment
    if earliest(gt()) > gt() then plan(true); return end
  end
  held = nil
  pending, order = {}, {}
  -- marked as reported: also those the alarm shows right now (it says it; one moment, one window)
  for _, x in ipairs(items) do
    if x.g then Notice.Mark("B", x.key, x.by, x.g) end
    if x.hunt then Notice.Mark("J", x.key, x.by, 0) end
  end
  local show = {}
  for _, x in ipairs(items) do
    if not (A and A.Shows and A.Shows(x.key)) then show[#show + 1] = x end
  end
  if #show == 0 then return end
  if not on then
    -- the quiet way: one chat line per bounty (calls keep their line of 1.2.0), under the switch of hit list news
    local K = Look()
    if K and K.GuildSetting and K.GuildSetting("announceHunt") == false then return end
    local nb = 0
    for _, x in ipairs(show) do if x.g then nb = nb + 1 end end
    if nb > 3 then
      local sum = 0
      for _, x in ipairs(show) do if x.g then sum = sum + x.g end end
      chat(Fmt(L.AN_SUM_BOUNTY, { count = nb, gold = gold(sum) }))
    else
      for _, x in ipairs(show) do
        if x.g then chat(Fmt(L.AN_POST, { name = poster(x), target = (nameOf(x.key)), gold = gold(x.g) })) end
      end
    end
    return
  end
  local spec = #show == 1 and Notice.SpecOne(show[1]) or Notice.SpecMany(show)
  lastAt = gt()
  local ok, err = pcall(X.Board, spec)
  if not ok and ns.ReportError then ns.ReportError(err) end
end
Notice.Flush = function() return flush() end

-- 2.0.0 reach bounty: one more notice that keeps the same manners (never in combat or an instance, never over another
-- notice, the gap after the last one, the switch alert.board). build() gives the spec when it would show, or nil: then
-- nothing comes. spec.shown() runs once it is on its way. A second call replaces one that still waits.
local guest
local function tryGuest()
  if not guest then return end
  local X = ns.Extras
  if not (Notice.On() and X and X.Board) then guest = nil; return end
  if inCombat() or inInstance() then return end      -- (resume asks again)
  local wait = math.max(earliest(gt()) - gt(), (#order > 0 or (X.BoardBusy and X.BoardBusy())) and Notice.RETRY or 0)
  if wait > 0 then
    if guest.asks then return end
    local mine, After = guest, C_Timer and C_Timer.After
    mine.asks = true
    if After then After(wait + 0.1, function() mine.asks = nil; if guest == mine then tryGuest() end end) end
    return
  end
  local spec = guest.build()
  guest = nil
  if type(spec) ~= "table" then return end
  lastAt = gt()
  X.Board(spec)
  if spec.shown then spec.shown() end
end
function Notice.Once(build)
  guest = { build = build }
  tryGuest()
end

-- test hooks (state of the gathering; tests only)
function Notice.Pending() return #order end
function Notice.Reset() pending, order, planned, retry, held, lastAt = {}, {}, false, false, nil, nil end

---------------------------------------------------------------------------
-- 1.10.0 announce (A1.6): the one who posts sees how many saw it: after the chat line of a posted bounty one line with
-- the number of guildmates and friends with the book (BountyUI.AudienceLine, the words of the sheet). Only for a bounty
-- that went out (not for taking it back or a refusal).
---------------------------------------------------------------------------
local function wrapReport()
  local U = ns.Util
  if not (U and type(U.BountyReport) == "function") or U.dnAudience then return end
  local orig = U.BountyReport
  U.dnAudience = true
  U.BountyReport = function(disp, g, ok, why, ...)
    local r = orig(disp, g, ok, why, ...)
    local BU = ns.BountyUI
    if ok and type(g) == "number" and g >= 1 and BU and BU.AudienceLine then
      local okA, line = pcall(BU.AudienceLine)
      if okA and Str(line) then chat(line) end
    end
    return r
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local function safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
end

ns:On("BOUNTY_ARRIVED", safe(Notice.OnBounty))
ns:On("HUNT_ARRIVED", safe(Notice.OnHunt))
ns:On("BOUNTY_ENDED", safe(Notice.OnEnded))
ns:On("READY", safe(function()
  loginAt = gt()
  local S = ns.Store
  local db = S and S.DB and S.DB()
  if type(db) == "table" and db.announce ~= nil then
    if type(db.announce) ~= "table" then db.announce = {} end
    db.announce.seen = Notice.Sanitize(db.announce.seen)
  end
  wrapReport()
end))
-- after combat, after leaving an instance: what waited comes now (one notice)
local function resume()
  if held == "combat" and inCombat() then return end
  if held == "instance" and inInstance() then return end
  if held and #order > 0 then held = nil; flush() end
  tryGuest()
end
ns:RegisterEvent("PLAYER_REGEN_ENABLED", safe(resume))
ns:RegisterEvent("PLAYER_ENTERING_WORLD", safe(resume))
ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", safe(resume))
