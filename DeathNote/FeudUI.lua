local ADDON, ns = ...

-- 1.6.0 feud: what the book shows of Feud.lua.
--   Wanted: a word switch "Players | Guilds" at the bottom left. Guilds = "Which guilds kill you": one head row per enemy
--   guild (deaths by them, the standing "you : them", members in the book, last seen), a click opens its members (the
--   rows of the player list), the word on the head row declares or ends a feud.
--   Unsolved: a word switch "Open | Claims | Filed" at the bottom left (only while there are claims or filed entries):
--   the claims on own bounties (Paid, Decline) and the old suspicions filed away (Take back). 1.9.0 package 3:
--   Unsolved and Filed away are views of the Death Log (UI.lua); the claims are in the tab Bounties (BountyUI.lua),
--   without that file "Cases · Claims" at the bottom left of Death Log > Unsolved.
--   1.7.0 claim: Claims shows both ways, each under its own head: what I owe (claims on my bounties, as before) and
--   what is owed to me (bounties I earned, from Claim.lua of the wire package: Claim.Earned, Claim.Dismiss). The
--   notice and chat lines of the shooter ("Bounty earned", paid, declined, no bounty) and of the poster after "Paid".
--   The quiet alarm of a feud guild and the notice of a new claim; the page in the game's options.
-- Everything goes through UI.Kit (the book's own row and page pieces); UI.lua calls in through UX.FD under pcall.

local Look = ns.Look
local L, Fmt = ns.L, ns.F

local FD = {}
ns.FeudUI = FD

FD.view = "players"          -- Wanted: "players" | "guilds" | "seen" (1.9.0 overview, U17: enemies seen lately)
FD.oview = "open"            -- Unsolved: "open" | "filed" (1.9.0: the claims moved to the tab Bounties, BountyUI.lua)
FD.opened = {}               -- guild name -> true: its members are shown
local heads = {}             -- guild name -> head row item (reused)
local wrapped = {}           -- claim table / filed entry -> row item (weak keys)
setmetatable(wrapped, { __mode = "k" })
local K                      -- UI.Kit

local function kit()
  if not K then K = ns.UI and ns.UI.Kit end
  return K
end
local function Feud() return ns.Feud end
local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------
function FD.On()
  local k = kit()
  return k ~= nil and Feud() ~= nil and k.state.filter == "wanted" and FD.view == "guilds"
end
-- 1.9.0 bounty: the claims are a view of the tab Bounties (BountyUI.view == "claims"); Unsolved keeps Open | Filed
-- Without BountyUI.lua (an update while the game ran: the client loads a new file only after a restart) the claims
-- stay where 1.8.0 had them, Unsolved > Claims.
local function Moved() return ns.BountyUI ~= nil end
FD.Moved = Moved
local function ClaimsView()
  local k = kit()
  if k == nil or Feud() == nil then return false end
  if not Moved() then return k.state.filter == "open" and FD.oview == "claims" end
  return k.state.filter == "bounty" and ns.BountyUI.view == "claims"
end
FD.ClaimsView = ClaimsView
-- where the claims are, in the words of the surface ("Bounties > Claims")
-- 1.9.0 package 3: without BountyUI.lua they are in the Death Log, view Unsolved ("Death Log > Unsolved > Claims")
function FD.Where()
  if Moved() then return L.TAB_BOUNTY .. " > " .. L.VIEW_CLAIMS end
  return L.TAB_DEATHLOG .. " > " .. L.TAB_UNSOLVED .. " > " .. L.VIEW_CLAIMS
end
local function OpenView()
  local k = kit()
  if k == nil or Feud() == nil then return false end
  return (k.state.filter == "open" and FD.oview == "filed") or ClaimsView()
end
-- 1.9.0 overview (U17): the view "Seen" of Wanted (Tracker.Seen: the ring of enemies the tracker had in sight)
function FD.SeenOn()
  local k = kit()
  return k ~= nil and ns.Tracker ~= nil and ns.Tracker.Seen ~= nil and k.state.filter == "wanted" and FD.view == "seen"
end
function FD.SetView(v)
  if v ~= "players" and v ~= "guilds" and v ~= "seen" then return end
  local k = kit()
  if FD.view == v or not k then return end
  FD.view = v
  k.state.offset = 0
  k.HideMenu()
  k.Refresh()
end
function FD.SetOpenView(v)
  -- 1.9.0 bounty: "claims" (an older way in) leads to Bounties > Claims
  if v == "claims" and Moved() then FD.ShowClaims(); return end
  if v == "claims" and not Moved() then v = "claims"
  elseif v ~= "open" and v ~= "filed" then return end
  local k = kit()
  if FD.oview == v or not k then return end
  FD.oview = v
  k.state.offset = 0
  k.state.osel = nil
  k.HideMenu()
  k.Refresh()
end

---------------------------------------------------------------------------
-- Wanted: the guild page
---------------------------------------------------------------------------
local list = {}
-- the rows of "Seen" (search: name, guild, zone), one item per player; where he stands in my books
local seenItems = setmetatable({}, { __mode = "k" })
function FD.SeenMark(key)
  local k = kit()
  local S = ns.Store
  local e = S and S.Get and S.Get(key)
  if e then return "book", e end
  local GC = Look.GCall
  if GC("Hunt", key, "all") then return "hunt" end
  local g = GC("Get", key, "all")
  if g then return (GC("Get", key, "guild") and "guild" or "friends"), g end
  return nil
end
function FD.SeenData()
  local k = kit()
  for i = #list, 1, -1 do list[i] = nil end
  local q = k.state.query ~= "" and k.OV.Fold(k.state.query) or nil
  for _, x in ipairs(ns.Tracker.Seen()) do
    local name = x.surname and (x.name .. " " .. x.surname) or x.name
    local hit = not q or k.OV.Fold(name):find(q, 1, true) or (x.guild and k.OV.Fold(x.guild):find(q, 1, true))
      or (x.zone and k.OV.Fold(x.zone):find(q, 1, true))
    if hit then
      local w = seenItems[x]
      if not w then w = { fdItem = "seen", x = x }; seenItems[x] = w end
      w.key, w.name = x.key, name
      list[#list + 1] = w
    end
  end
  k.OV.total, k.OV.hidden = #list, 0
  return list
end
function FD.WantedData()
  if FD.SeenOn() then return FD.SeenData() end
  if not FD.On() then return nil end
  local k = kit()
  for i = #list, 1, -1 do list[i] = nil end
  local q = k.state.query ~= "" and k.OV.Fold(k.state.query) or nil
  local members = 0
  for _, g in ipairs(Feud().Guilds()) do
    local nameHit = not q or k.OV.Fold(g.name):find(q, 1, true) ~= nil
    local hits
    if not nameHit then
      for _, e in ipairs(g.members) do
        if k.OV.Fold(Look.Name(e)):find(q, 1, true) then hits = hits or {}; hits[#hits + 1] = e end
      end
    end
    if nameHit or hits then
      local h = heads[g.name]
      if not h then h = { fdHead = true, ovHead = true }; heads[g.name] = h end
      h.g, h.key = g, "guild\0" .. g.name
      h.open = (q ~= nil) or FD.opened[g.name] == true
      list[#list + 1] = h
      if h.open then
        local src = hits or g.members
        for i = 1, #src do list[#list + 1] = src[i]; members = members + 1 end
      end
    end
  end
  k.OV.total, k.OV.hidden = #list, 0
  return list
end

local function GuildFacts(g)
  local stand = Fmt(L.STAND_LINE, { score = g.rev .. " : " .. g.deaths })
  local killed = g.deaths > 0 and Fmt(L.FEUD_KILLED_YOU, { times = Look.Times(g.deaths) }) or nil
  local seen = g.seen and Fmt(L.ROW_SEEN, { time = Look.Ago(g.seen) }) or nil
  return killed, stand, seen
end

function FD.HeadTip(h)
  local g = h.g
  local killed, stand, seen = GuildFacts(g)
  local tip = { g.name }
  if killed then tip[#tip + 1] = killed end
  tip[#tip + 1] = stand
  tip[#tip + 1] = Fmt(L.FEUD_MEMBERS, { count = g.n })
  if seen then tip[#tip + 1] = seen end
  if g.feud then tip[#tip + 1] = L.FEUD_TIP_ON end
  if g.n > 0 then tip[#tip + 1] = L.FEUD_TIP_CLICK end
  return tip
end

-- the small word at the bottom right of a row (the row's "take over" button of the guild tab)
local function Word(r, text)
  local k = kit()
  r.mark:SetText("")
  r.take.text:SetText(text)
  r.take:SetWidth(math.ceil(k.TextWidth(r.take.text, 50) + 8))
  r.take:Show()
end

local function BindHead(r, h)
  local k = kit()
  local g = h.g
  k.SetRowMode(r, "head")
  r.right:SetText(Fmt(L.FEUD_MEMBERS, { count = g.n }))
  local inset = math.floor(math.max(48, k.TextWidth(r.right, 96) + 18))
  if r.nameInset ~= inset then
    r.nameInset = inset
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", 40, -2)
    r.name:SetPoint("RIGHT", -inset, 0)
  end
  -- design fix 1.6.0: "seen ..." stays in the tooltip and on the sheet; the row says deaths and score whole
  local killed, stand = GuildFacts(g)
  local word = g.feud and L.FEUD_END or L.FEUD_DECLARE
  k.SetRow(r, g.name, { Look.Join(killed, stand), killed or stand }, word,
    g.feud and "red" or "normal", true)
  Word(r, word)
  r.tri:SetShown(g.n > 0)
  r.tri:SetRotation(h.open and -1.5708 or 0)
  r.under:Hide()
  r.tipFn = FD.HeadTip
end

---------------------------------------------------------------------------
-- Unsolved: claims and filed entries
---------------------------------------------------------------------------
local olist = {}
local function ClaimName(c)
  if type(c.name) == "string" and c.name ~= "" then return c.name end
  return (tostring(c.key):gsub("%-", " "))
end
local function Wrap(kind, x, key)
  local w = wrapped[x]
  if not w then w = { fdItem = kind }; wrapped[x] = w end
  w.key = key
  if kind == "claim" then
    w.c, w.name, w.display = x, ClaimName(x), ClaimName(x)
  elseif kind == "earned" then
    w.x, w.name, w.display = x, FD.ETarget(x), FD.ETarget(x)
  else
    w.e, w.name, w.display = x, x.name, ns.Util.Display(x)
  end
  return w
end

---------------------------------------------------------------------------
-- 1.7.0 claim: what is owed to me (the shooter's side). Every field comes from saved data that the wire package
-- fills from the line: read through these helpers only, a broken entry shows "?" and never breaks the view.
---------------------------------------------------------------------------
local NONE = {}
local EARNED_STATES = { sent = true, open = true, paid = true, declined = true, gone = true }
local function Str(v) return type(v) == "string" and not Look.Secret(v) and v ~= "" and v or nil end
local function Num(v)
  if Look.Secret(v) then return nil end
  v = tonumber(v)
  if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
  return v
end
FD.EStr, FD.ENum = Str, Num
-- the list of Claim.Earned (newest first), never nil; without Claim.lua (an older logic) empty
function FD.Earned()
  local Cl = ns.Claim
  if type(Cl) ~= "table" or type(Cl.Earned) ~= "function" then return NONE end
  local ok, l = pcall(Cl.Earned)
  if not ok or type(l) ~= "table" then return NONE end
  return l
end
function FD.EarnedCount()
  local n = 0
  for _, x in ipairs(FD.Earned()) do if type(x) == "table" then n = n + 1 end end
  return n
end
-- the key of an entry's row (also for the click on its slip, JU-08)
function FD.EarnedKey(x)
  return "earned\0" .. tostring(Str(x.key)) .. "\0" .. tostring(Str(x.owner)) .. "\0" .. tostring(Num(x.t))
    .. "\0" .. tostring(Str(x.char))
end
function FD.EState(x) local s = Str(x.state); return EARNED_STATES[s] and s or "sent" end
function FD.EGold(x) local g = Num(x.g); return g and g >= 0 and math.floor(g) or 0 end
function FD.ETarget(x)
  local n = Str(x.name)
  if n then return n end
  local k = Str(x.key)
  return k and (k:gsub("%-", " ")) or "?"
end
function FD.EOwner(x) local o = Str(x.owner); return o and Look.First(o) or "?" end
-- may the shooter take it out of the list? In an end state, or unconfirmed for more than FD.DISMISS_AFTER
-- fixer 1.7.0 (JU-18): unconfirmed only after the 30 days the wire package keeps sending it (before that, taking it
-- out would end the claim for good while the poster is merely away)
FD.DISMISS_AFTER = 30 * 86400
function FD.MayDismiss(x)
  local st = FD.EState(x)
  if st == "paid" or st == "declined" or st == "gone" then return true end
  local t = Num(x.t)
  return st == "sent" and t ~= nil and time() - t > FD.DISMISS_AFTER
end

local secs = {}
local function Sec(kind, n)
  local h = secs[kind]
  if not h then h = { fdHead = true, ovHead = true, fdSec = kind, key = "sec\0" .. kind }; secs[kind] = h end
  h.n = n
  return h
end

function FD.OpenData()
  if not OpenView() then return nil end
  for i = #olist, 1, -1 do olist[i] = nil end
  if ClaimsView() then
    -- 1.7.0 claim: what I owe first (as before), then what is owed to me; the heads only once there is something
    -- owed to me (without it the view stays as in 1.6.4)
    local owe, earned = Feud().Claims(), FD.Earned()
    -- 2.0.0 reach bounty: the sum in the head (Debt.Owed) counts the debts of the bounties in reach, so they stand in
    -- the list too, each with its label; decided and paid in their own view (RealmBountyUI.lua)
    local reach = ns.Debt and ns.RealmBounty and ns.RealmBountyUI and ns.RealmBounty.Claims() or NONE
    if #reach > 0 then
      local both = {}
      for _, c in ipairs(owe) do both[#both + 1] = c end
      for _, c in ipairs(reach) do if c.state == "open" or c.state == "paid" then both[#both + 1] = c end end
      owe = both
    end
    local ne = FD.EarnedCount()
    -- 1.10.0 debts: the view reads as a book of debts: the head "You owe" with the sum always, the open debts first
    -- and the oldest of them on top, what is settled pale below (newest first)
    local debt = ns.Debt ~= nil
    if debt then
      local open, done = {}, {}
      for _, c in ipairs(owe) do
        if type(c) == "table" and c.state == "open" then open[#open + 1] = c else done[#done + 1] = c end
      end
      table.sort(open, function(a, b)
        local at, bt = Num(a.t) or 0, Num(b.t) or 0
        if at ~= bt then return at < bt end
        return tostring(a.by) < tostring(b.by)
      end)
      local nOpen = #open
      for _, c in ipairs(done) do open[#open + 1] = c end
      owe = open
      -- the number in the head counts what is still open, like the sum under it
      if #owe > 0 then olist[#olist + 1] = Sec("owe", nOpen) end
    elseif ne > 0 and #owe > 0 then olist[#olist + 1] = Sec("owe", #owe) end
    -- fixer 1.7.0 (JU-02): the key of a row never holds its place in the list (a new entry would move the selection)
    for _, c in ipairs(owe) do
      olist[#olist + 1] = Wrap("claim", c, "claim\0" .. tostring(c.key) .. "\0" .. tostring(c.by) .. "\0" .. tostring(c.t))
    end
    if ne > 0 then
      olist[#olist + 1] = Sec("earn", ne)
      for i, x in ipairs(earned) do
        if type(x) == "table" then
          olist[#olist + 1] = Wrap("earned", x, FD.EarnedKey(x))
        end
      end
    end
  else
    for _, x in ipairs(Feud().Expired()) do olist[#olist + 1] = Wrap("filed", x.e, x.key) end
  end
  return olist
end

local STATE_WORD = { open = "CLAIM_OPEN", paid = "CLAIM_PAID", declined = "CLAIM_DECLINED" }
-- 1.7.0 claim: the shooter's states (the words of the poster's side where they are the same)
local EARNED_WORD = { sent = "EARNED_SENT", open = "CLAIM_OPEN", paid = "CLAIM_PAID", declined = "CLAIM_DECLINED",
  gone = "EARNED_GONE" }
FD.EARNED_WORD = EARNED_WORD
-- 2.0.0 face: what a state means (Look.Meaning): gold still owed is open, a claim without gold rests
FD.STATE_MEAN = { sent = "open", open = "open", paid = "done", declined = "rest", gone = "rest" }
FD.NO_SHEET = "none\0"
local function BindItem(r, w)
  local k = kit()
  k.SetRowMode(r, "normal")
  k.SetRank(r, nil)
  r.skull:Hide(); r.strike:Hide()
  r.tipFn = nil
  if w.fdItem == "earned" then
    local x = w.x
    local st = FD.EState(x)
    local sub = Look.Join(Fmt(L.CLAIM_BY, { name = FD.EOwner(x) }), k.GF.Gold(FD.EGold(x)), Look.Ago(Num(x.t)))
    local live = st == "sent" or st == "open"
    k.SetRow(r, w.name, sub, L[EARNED_WORD[st]], live and "normal" or "pale", FD.STATE_MEAN[st])
    r.icon:Hide()
    r.coin:Show()
  elseif w.fdItem == "claim" then
    local c = w.c
    local open = c.state == "open"
    local DU = ns.DebtUI
    if DU and ns.Debt then
      -- 1.10.0 debts: "Anna" / "50g · for Grimm Bart · 2 h ago": whom, how much, for whom, since when
      local sub = Look.Join(k.GF.Gold(c.g), Fmt(L.CLAIM_FOR, { target = w.name }), Look.Ago(c.t))
      if c.via == "realm" then
        sub = { Look.Join(k.GF.Gold(c.g), L.REACHB_TAG, Fmt(L.CLAIM_FOR, { target = w.name })), Look.Join(k.GF.Gold(c.g), L.REACHB_TAG), L.REACHB_TAG }
      end
      local mark = DU.SettledMark and DU.SettledMark(c) or L[STATE_WORD[c.state] or "CLAIM_OPEN"]
      k.SetRow(r, Look.First(c.by), sub, mark, open and "normal" or "pale", FD.STATE_MEAN[c.state] or "open")
    else
      local sub = Look.Join(Fmt(L.CLAIM_BY, { name = Look.First(c.by) }), k.GF.Gold(c.g), Look.Ago(c.t))
      k.SetRow(r, w.name, sub, L[STATE_WORD[c.state] or "CLAIM_OPEN"], open and "normal" or "pale", FD.STATE_MEAN[c.state] or "open")
    end
    r.icon:Hide()
    r.coin:Show()
  else
    local e = w.e
    local sub = Look.Join(Look.Tally(e), Fmt(L.FILED_SINCE, { time = Look.Ago(e.expiredAt) }))
    k.SetRow(r, w.name and Look.Name(e) or "?", sub, L.ACT_RESTORE, "pale")
    Word(r, L.ACT_RESTORE)
    k.RowClass(r, e.class)
    r.coin:Hide()
  end
  r.under:SetShown(k.state.osel == w.key)
  r.under:SetWidth(k.InkWidth(r.name))
end

-- 1.7.0 claim: the head of one way in Claims ("YOU OWE" / "OWED TO YOU"), small print like the heads of Wanted
local SEC_WORD = { owe = { "SECTION_OWE", "SECTION_OWE_SUB" }, earn = { "SECTION_EARNED", "SECTION_EARNED_SUB" } }
local function BindSec(r, h)
  local k = kit()
  k.SetRowMode(r, "sect")
  r.right:SetText(tostring(h.n or 0))
  local inset = math.floor(math.max(48, k.TextWidth(r.right, 30) + 18))
  if r.nameInset ~= inset then
    r.nameInset = inset
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", 40, -2)
    r.name:SetPoint("RIGHT", -inset, 0)
  end
  local w = SEC_WORD[h.fdSec] or SEC_WORD.owe
  -- 1.10.0 debts: under the head the sum ("You owe 2 players 130g in all"; "60g are owed to you")
  local sub = L[w[2]]
  local D, DU = ns.Debt, ns.DebtUI
  if D and DU and D.Owed and D.OwedToMe then
    local list, sum, people
    if h.fdSec == "earn" then list, sum, people = D.OwedToMe() else list, sum, people = D.Owed() end
    if #list > 0 then
      sub = Fmt(h.fdSec == "earn" and L.DEBT_HEAD_OWED or L.DEBT_HEAD_OWE, { people = people, gold = DU.Gold(sum) })
    end
  end
  k.SetRow(r, k.Spaced(L[w[1]]), sub, nil, "normal")
  r.name:SetTextColor(C(Look.INK, Look.TONE.label))
  r.tri:Hide(); r.under:Hide()
  r.tipFn = nil
end

local SEEN_MARK = { guild = "POSTER_GUILDBOOK", friends = "POSTER_FRIENDSBOOK", hunt = "POSTER_HUNTLIST" }
-- "Grimm Bart" / "Level 60 Rogue · Stranglethorn Vale · 3 min ago"; the mark: his standing in my book, else the book
-- or list he stands in
local function BindSeen(r, w)
  local k = kit()
  local x = w.x
  k.SetRowMode(r, "normal")
  k.SetRank(r, nil)
  r.skull:Hide(); r.strike:Hide(); r.coin:Hide()
  r.tipFn = nil
  local lvl = x.skull and "??" or x.level
  local who = Look.Join(lvl and Fmt(L.POSTER_LEVEL, { level = lvl }) or nil, Look.ClassName(x))
  local sub = Look.Join(who ~= "" and who or nil, x.zone, Look.Ago(x.t))
  local kind, e = FD.SeenMark(w.key)
  local mark, mean
  if kind == "book" then
    if k.StandMark then mark, mean = k.StandMark(e) end   -- 2.0.0 face
    mark = mark or L.MARK_IN_BOOK
  elseif kind then
    mark = L[SEEN_MARK[kind]]
  end
  k.SetRow(r, w.name, { sub, Look.Join(x.zone, Look.Ago(x.t)) }, mark, "normal", mean)
  k.RowClass(r, x.class)
  r.under:SetShown(k.state.selected == w.key)
  r.under:SetWidth(k.InkWidth(r.name))
end
function FD.BindRow(r, item)
  r.take:Hide()
  if item.fdItem == "seen" then BindSeen(r, item)
  elseif item.fdSec then BindSec(r, item)
  elseif item.fdHead then BindHead(r, item) else BindItem(r, item) end
end

---------------------------------------------------------------------------
-- Clicks
---------------------------------------------------------------------------
local function ToggleFeud(name)
  local Fe = Feud()
  if Fe.Is(name) then
    Fe.End(name)
  else
    local ok, why = Fe.Declare(name)
    if not ok and why == "cap" and ns.Util and ns.Util.Print then
      ns.Util.Print(Fmt(L.FEUD_CAP, { count = Fe.MAX_FEUDS }))
    end
  end
  Look.Sound("click")
  Fe.Touched()
  kit().Refresh()
end
FD.ToggleFeud = ToggleFeud

function FD.HeadClick(row, mouse)
  local h = row.item
  if not h or h.fdSec or not h.g then return end
  if h.g.n == 0 then return end
  Look.Sound("click")
  FD.opened[h.g.name] = not FD.opened[h.g.name] or nil
  kit().Refresh()
end

-- a row of "Seen": in my book: his poster (the view goes back to the players); in the guild or friends' book or on
-- the hit list: that poster; else the sheet of the sighting (nil: the book selects the row)
function FD.SeenClick(row)
  local w = row and row.item
  if not (w and w.fdItem == "seen") then return nil end
  local kind = FD.SeenMark(w.key)
  local UI = ns.UI
  if kind == "book" then
    Look.Sound("click")
    FD.view = "players"
    UI.ShowEnemy(w.key)
    return true
  elseif kind == "hunt" and UI.ShowHunts then
    Look.Sound("click")
    UI.ShowHunts(w.key)
    return true
  elseif (kind == "guild" or kind == "friends") and UI.ShowGuildEntry then
    Look.Sound("click")
    if UI.ShowGuildEntry(w.key) then return true end
  end
  return nil
end
-- 1.9.0 (with package 1): "Post a bounty" on the sheet of a stranger seen lately opens the bounty sheet with his name
-- (BountyUI.lua checks every rule there and says why not); not for a namesake's key ("Name-Realm#...")
function FD.MayPostBounty(x)
  local BU = ns.BountyUI
  return type(x) == "table" and BU ~= nil and type(BU.OpenPost) == "function" and type(x.key) == "string"
    and not x.key:find("#", 1, true)
end
function FD.SeenBounty(x)
  if not FD.MayPostBounty(x) then return end
  Look.Sound("click")
  local ok, err = pcall(ns.BountyUI.OpenPost, x.key)
  if not ok and ns.ReportError then ns.ReportError(err) end
end
function FD.SeenAdd(x)
  local S = ns.Store
  if not (S and S.AddManual and x) then return end
  local key = S.AddManual(x.name, x.surname)
  if type(key) == "string" then
    Look.Sound("click")
    FD.view = "players"
    ns.UI.ShowEnemy(key)
  end
end

local function Restore(key)
  if Feud().Restore(key) then Look.Sound("click") end
  local k = kit()
  k.state.osel = nil
  k.Refresh()
end

function FD.RowWord(r)
  local item = r and r.item
  if not item then return end
  if item.fdHead then ToggleFeud(item.g.name)
  elseif item.fdItem == "filed" then Restore(item.key) end
end

-- the row menu and poster menu: "Keep" for an entry that would expire
function FD.KeepAct(e)
  local Fe = Feud()
  if not Fe or not Fe.MayKeep(e) then return nil end
  local key, on = e.key, e.keep == true
  return { on and L.ACT_UNKEEP or L.ACT_KEEP, function() Fe.SetKeep(key, not on); kit().Refresh() end }
end

---------------------------------------------------------------------------
-- Right page
---------------------------------------------------------------------------
-- design fix 1.6.0: the right page of a guild, a claim and a filed entry is a sheet pinned with tape like the death
-- file and the cause's file (head left, date right, a line, the text left-aligned, the buttons at the bottom left),
-- not the empty page with the skull (that one says "nothing here"). Built on P (the poster frame), shown as a card.
FD.SHEET_W, FD.BTN_W = 352, 150
FD.FIT_HEAD = { sizes = { 26, 22, 19, 16 } }
FD.FIT_BIG = { sizes = { 22, 19, 16 }, lines = 2, wrapFirst = true }
FD.FIT_SMALL = { sizes = { 13, 11 }, lines = 3, wrapFirst = true }
FD.FIT_TINY = { sizes = { 11, 10 }, lines = 4, wrapFirst = true }
FD.FIT_WHEN = { sizes = { 11, 10, 9 } }
local function SheetOf()
  local k = kit()
  local _, _, _, P = k.Frames()
  if not P then return nil end
  local S = P.feud
  if S then return S, P end
  S = CreateFrame("Frame", nil, P)
  S:SetAllPoints()
  S.head = Look.Text(S, "head", 26, Look.INK)
  S.head:SetPoint("TOPLEFT", 24, -16)
  S.head:SetWidth(150)
  S.head:SetJustifyH("LEFT")
  S.head:SetWordWrap(false)
  S.when = Look.Text(S, "type", 11, Look.INK)
  S.when:SetPoint("TOPRIGHT", -24, -28)
  S.when:SetWidth(160)
  S.whenHit = CreateFrame("Frame", nil, S)
  S.whenHit:SetAllPoints(S.when)
  Look.TipIfCut(S.whenHit, S.when)
  S.when:SetJustifyH("RIGHT")
  S.when:SetWordWrap(false)
  local rule = S:CreateTexture(nil, "ARTWORK")
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", 24, -52)
  rule:SetPoint("TOPRIGHT", -24, -52)
  rule:SetColorTexture(Look.INK[1], Look.INK[2], Look.INK[3], 0.7)
  S.big = Look.Text(S, "hand", 22, Look.INK)
  S.big:SetPoint("TOPLEFT", 24, -66)
  S.big:SetWidth(304)
  S.big:SetJustifyH("LEFT")
  S.small = Look.Text(S, "type", 13, Look.INK)
  S.small:SetPoint("TOPLEFT", S.big, "BOTTOMLEFT", 0, -8)
  S.small:SetWidth(304)
  S.small:SetJustifyH("LEFT")
  S.small:SetSpacing(3)
  S.tiny = Look.Text(S, "type", 11, Look.INK)
  S.tiny:SetTextColor(Look.INK[1], Look.INK[2], Look.INK[3], Look.TONE.sub)
  S.tiny:SetPoint("TOPLEFT", S.small, "BOTTOMLEFT", 0, -14)
  S.tiny:SetWidth(304)
  S.tiny:SetJustifyH("LEFT")
  S.tiny:SetSpacing(2)
  S.fdA = k.InkButton(S, "", FD.BTN_W, 24, nil)
  S.fdB = k.InkButton(S, "", FD.BTN_W, 24, nil)
  S.fdA:SetPoint("BOTTOMLEFT", 20, 10)
  S.fdB:SetPoint("LEFT", S.fdA, "RIGHT", 8, 0)
  -- 1.9.0 overview: a third button above the two (the sheet of a sighting: post a bounty)
  S.fdC = k.InkButton(S, "", FD.BTN_W, 24, nil)
  S.fdC:SetPoint("BOTTOMLEFT", S.fdA, "TOPLEFT", 0, 8)
  S.fdA:Hide(); S.fdB:Hide(); S.fdC:Hide()
  S:Hide()
  P.feud = S
  return S, P
end
FD.Sheet = SheetOf
local function HideButtons()
  local k = kit()
  local _, _, _, P = k.Frames()
  if P and P.feud then P.feud:Hide() end
end
-- fixer 1.7.0 (JU-02, JU-03): after a click on the sheet, and after the shown sheet changed by itself (a state that
-- came in), both buttons are deaf for FD.DEAF seconds: a second click on the same place never hits the button that
-- took the place of the first one ("Paid" after "Remove from list", "Open again" after "Paid"). Picking a row is no
-- such change (the player looks at the new sheet first). The pattern of the book: "Undo" after "Note revenge".
FD.DEAF = 0.5
local deafUntil = 0
local function Deafen() deafUntil = GetTime() + FD.DEAF end
function FD.Deaf() return GetTime() < deafUntil end
local function SetButton(b, text, fn)
  if not text then b:Hide(); b.fn = nil; return end
  b:SetLabel(text)
  b.fn = function(...)
    if FD.Deaf() then return end
    Deafen()
    return fn(...)
  end
  b:Show()
end
local lastSheet = { sel = nil, sig = nil }

-- shows the sheet: head word, date, the big line, two smaller blocks and up to two buttons
local function Page(head, when, big, small, tiny, a, fa, b, fb, c, fc)
  local k = kit()
  local _, _, RP = k.Frames()
  local S, P = SheetOf()
  if not S then return end
  RP.empty:Hide()
  P.enemy:Hide(); P.death:Hide()
  if P.record then P.record:Hide() end
  -- the card: tape instead of the thumbtack
  P.pin:Hide()
  if P.dnPin then P.dnPin:Hide() end
  P.card:Show()
  -- the same selection with another content or other buttons: it changed under the cursor
  local sel = kit().state.osel
  local sig = table.concat({ tostring(head), tostring(big), tostring(small), tostring(tiny), tostring(a), tostring(b) }, "\1")
  if lastSheet.sel == sel and lastSheet.sig ~= nil and lastSheet.sig ~= sig then Deafen() end
  lastSheet.sel, lastSheet.sig = sel, sig
  Look.FitText(S.head, head or "", FD.FIT_HEAD)
  Look.FitText(S.when, when or "", FD.FIT_WHEN)
  Look.FitText(S.big, big or "", FD.FIT_BIG)
  Look.FitText(S.small, small or "", FD.FIT_SMALL)
  Look.FitText(S.tiny, tiny or "", FD.FIT_TINY)
  SetButton(S.fdA, a, fa)
  SetButton(S.fdB, b, fb)
  SetButton(S.fdC, c, fc)
  P:Show()
  S:Show()
end

function FD.EmptyKind()
  HideButtons()
  local k = kit()
  if not k then return nil end
  if FD.SeenOn() then return k.state.query ~= "" and "searchro" or "seen" end
  if FD.On() then return k.state.query ~= "" and "searchro" or "fguilds" end
  if OpenView() then return ClaimsView() and "fclaims" or "ffiled" end
  return nil
end

function FD.ShowRight()
  HideButtons()
  local k = kit()
  local data = k.Data()
  local st = k.state
  if FD.SeenOn() then
    local w
    for i = 1, #data do if data[i].key == st.selected then w = data[i]; break end end
    if not w then w = data[1]; st.selected = w and w.key end
    if not w then return nil end
    local x = w.x
    local lvl = x.skull and "??" or x.level
    local who = Look.Join(lvl and Fmt(L.POSTER_LEVEL, { level = lvl }) or nil,
      Look.ClassName(x), x.guild and ("<" .. x.guild .. ">") or nil)
    local place = Look.Join(x.zone, x.subzone)
    local tiny = { place ~= "" and Fmt(L.SEEN_WHERE, { place = place }) or nil, L.SEEN_NOTE }
    local map = x.mapID and { mapID = x.mapID, x = x.x, y = x.y, t = x.t, zone = x.zone, subzone = x.subzone } or nil
    local kind = FD.SeenMark(w.key)
    -- fixer D9 (1.9.0): the head says "Seen" once (the date stands alone at the right); someone in the own book gets
    -- the button that opens his poster (the word of Wanted and the guild, ACT_OPEN_OWN) in the place of "Add to book"
    local first, firstFn = nil, nil
    if not kind then first, firstFn = L.ACT_SEEN_ADD, function() FD.SeenAdd(x) end
    elseif kind == "book" then first, firstFn = L.ACT_OPEN_OWN, function() FD.SeenClick({ item = w }) end end
    Page(L.VIEW_SEEN, ns.Util.When(x.t), w.name,
      Look.Join(who ~= "" and who or nil, Look.Ago(x.t)), table.concat(tiny, "\n"),
      first, firstFn,
      map and L.CALL_MAP or nil, function() kit().GF.ShowPlace(map) end,
      FD.MayPostBounty(x) and L.ACT_POST_BOUNTY or nil, function() FD.SeenBounty(x) end)
    return true
  end
  if FD.On() then
    -- a member row shown: the book's own poster (the wanted branch finds it); none: the first guild's page
    for i = 1, #data do
      if not data[i].ovHead and data[i].key == st.selected then return nil end
    end
    for i = 1, #data do
      if not data[i].ovHead then st.selected = data[i].key; return nil end
    end
    local h = data[1]
    for i = 1, #data do if data[i].g and FD.opened[data[i].g.name] then h = data[i]; break end end
    local g = h and h.g
    if not g then return nil end
    local killed, stand = GuildFacts(g)
    local lines = {}
    if killed then lines[#lines + 1] = killed end
    lines[#lines + 1] = stand
    lines[#lines + 1] = Fmt(L.FEUD_MEMBERS, { count = g.n })
    Page(L.FEUD_SHEET_HEAD, g.seen and Fmt(L.ROW_SEEN, { time = Look.Ago(g.seen) }) or "", g.name, table.concat(lines, "\n"),
      L.FEUD_TIP_ON, g.feud and L.FEUD_END or L.FEUD_DECLARE, function() ToggleFeud(g.name) end)   -- 1.6.2: also before the feud
    return true
  end
  if not OpenView() then return nil end
  if st.osel == FD.NO_SHEET and ClaimsView() then
    -- nothing picked: the view's empty page (no sheet, no button under the cursor); fixer 2 1.7.0 (JN-4): it holds
    -- only until a slip is clicked, the book opens again or a new entry comes
    if k.ShowEmpty then k.ShowEmpty("fpick") end
    return true
  end
  local w
  for i = 1, #data do if not data[i].ovHead and data[i].key == st.osel then w = data[i]; break end end
  if not w then
    for i = 1, #data do if not data[i].ovHead then w = data[i]; break end end
    st.osel = w and w.key
  end
  if not w then return nil end
  if w.fdItem == "earned" then
    FD.EarnedPage(w)
    return true
  end
  if w.fdItem == "claim" then
    local c = w.c
    if c.via == "realm" then      -- 2.0.0 reach bounty: one way to decide and pay it, its sheet in the tab "in reach"
      local word = ns.RealmBountyUI.ClaimWord(c)
      -- he takes no part any more: the tab is closed to him, the debt is settled right here
      if not ns.RealmBountyUI.On() then
        local function set(how)
          return function()
            if not ns.RealmBounty.Decide(c, how, "hand") and ns.Util and ns.Util.Print then ns.Util.Print(L.CHAT_CLAIM_UNCHANGED) end
            k.Refresh()
          end
        end
        local open, again = c.state == "open", c.state == "paid" and not c.conf
        Page(L.SHEET_CLAIM, Look.When(c.t), Fmt(L.CLAIM_HEAD, { gold = k.GF.Gold(c.g), name = Look.First(c.by) }),
          Fmt(L.CLAIM_FOR, { target = w.name }) .. "\n" .. L.REACHB_TAG .. "\n" .. word,
          open and Fmt(L.DEBT_SHEET_HOW, { name = Look.First(c.by), gold = k.GF.Gold(c.g) }) or nil,
          open and L.ACT_PAID or again and L.ACT_REOPEN or nil, set(open and "paid" or "open"),
          open and L.ACT_DECLINE or nil, set("declined"))
        return true
      end
      Page(L.SHEET_CLAIM, Look.When(c.t), Fmt(L.CLAIM_HEAD, { gold = k.GF.Gold(c.g), name = Look.First(c.by) }),
        Fmt(L.CLAIM_FOR, { target = w.name }) .. "\n" .. L.REACHB_TAG .. "\n" .. word, nil,
        L.REACHB_OPEN, function() ns.RealmBountyUI.OpenClaim(c) end)
      return true
    end
    -- design fix 1.6.0: the head line is what to do (how much to whom), the target below it
    local big = Fmt(L.CLAIM_HEAD, { gold = k.GF.Gold(c.g), name = Look.First(c.by) })
    local small = Fmt(L.CLAIM_FOR, { target = w.name })
    -- 1.9.0 bounty (K6): who of the killer's group took part (their own books proved it); the money stays his claim
    local with = FD.WithLine(c.key, c.by, c.t)
    if with then small = small .. "\n" .. with end
    local state = L[STATE_WORD[c.state] or "CLAIM_OPEN"]
    local Fe = Feud()
    -- fixer 1.7.0 (JU-04, new E4): the paid claim on the same bounty (Feud.Rival) takes away "Paid" and "Open again"
    -- (they would do nothing); the sheet says to whom it is paid. Other open claims on it (Feud.Rivals) are named
    -- with their number, "Paid" declines them. A refused change still says so in the chat.
    local rival = FD.Rival(c)
    local rivalLine = rival and Fmt(rival.state == "paid" and L.CLAIM_RIVAL_PAID or L.CLAIM_RIVAL_OPEN,
      { name = Look.First(rival.by) }) or nil
    local function set(state)
      -- 1.10.0 debts: "paid" by the click goes the one way of every payment (Claim.Pay, how = "hand")
      local Cl = ns.Claim
      local done
      if state == "paid" and type(Cl) == "table" and type(Cl.Pay) == "function" then done = Cl.Pay(c, "hand")
      else done = Fe.SetClaim(c, state) end
      if not done and ns.Util and ns.Util.Print then
        local r = FD.Rival(c)
        ns.Util.Print(r and Fmt(r.state == "paid" and L.CLAIM_RIVAL_PAID or L.CLAIM_RIVAL_OPEN, { name = Look.First(r.by) })
          or L.CHAT_CLAIM_UNCHANGED)
      end
      k.Refresh()
    end
    if c.state == "open" then
      -- 1.7.0 claim: with the wire package "Paid" takes the own bounty back (decision E5); the sheet says so first
      local note = L.CLAIM_NOTE
      local Cl = ns.Claim
      -- 1.10.0 debts: one sentence what to do now; at the open mailbox the button "Prepare a letter"
      local D, DU = ns.Debt, ns.DebtUI
      local prep, prepFn
      if D and DU then
        note = Fmt(L.DEBT_SHEET_HOW, { name = Look.First(c.by), gold = k.GF.Gold(c.g) })
        if D.mail and D.mail.open and DU.FillLetter then
          prep, prepFn = L.DEBT_PREPARE, function() DU.FillLetter(c) end
        end
      end
      if rivalLine then
        Page(L.SHEET_CLAIM, Look.When(c.t), big, small .. "\n" .. state, note .. "\n" .. rivalLine,
          L.ACT_DECLINE, function() set("declined") end)
      else
        -- fixer 1.7.0 (JU-10): the bounty of another own char goes at that char's next login (second answer "later")
        if type(Cl) == "table" and type(Cl.WouldTake) == "function" then
          local ok, takes, later = pcall(Cl.WouldTake, c)
          later = Str(later)
          if ok and takes == true then
            note = note .. "\n" .. (later and Fmt(L.CLAIM_PAID_TAKES_LATER, { button = L.ACT_PAID, char = Look.First(later) })
              or Fmt(L.CLAIM_PAID_TAKES, { button = L.ACT_PAID }))
          end
        end
        local n = FD.RivalCount(c)
        if n > 0 then note = note .. "\n" .. Fmt(L.CLAIM_RIVALS, { count = n, button = L.ACT_PAID }) end
        Page(L.SHEET_CLAIM, Look.When(c.t), big, small .. "\n" .. state, note,
          L.ACT_PAID, function() set("paid") end,
          L.ACT_DECLINE, function() set("declined") end, prep, prepFn)
      end
    elseif rivalLine then
      Page(L.SHEET_CLAIM, Look.When(c.t), big, small .. "\n" .. state, rivalLine)
    else
      Page(L.SHEET_CLAIM, Look.When(c.t), big, small .. "\n" .. state, nil,
        L.ACT_REOPEN, function() set("open") end)
    end
  else
    local e = w.e
    Page(L.VIEW_FILED, Look.When(e.expiredAt), Look.Name(e), Look.Tally(e),
      Fmt(L.FILED_TINY, { time = Look.When(e.expiredAt) }), L.ACT_RESTORE, function() Restore(w.key) end)
  end
  return true
end

-- 1.7.0 claim: the sheet of a bounty owed to me: how much from whom, the target, my char who took him down and when,
-- the state, one sentence what to do now; "Remove from list" in an end state or unconfirmed for more than 30 days
local EARNED_NOTE = { sent = "EARNED_NOTE_SENT", open = "EARNED_NOTE_OPEN", paid = "EARNED_NOTE_PAID",
  declined = "EARNED_NOTE_DECLINED", gone = "EARNED_NOTE_GONE" }
function FD.EarnedPage(w)
  local k = kit()
  local x = w.x
  local st = FD.EState(x)
  local owner = FD.EOwner(x)
  local big = Fmt(L.EARNED_HEAD, { gold = k.GF.Gold(FD.EGold(x)), name = owner })
  local lines = { Fmt(L.CLAIM_FOR, { target = w.name }) }
  local char = Str(x.char)
  if char then lines[#lines + 1] = Fmt(L.EARNED_KILLED_BY, { name = Look.First(char) }) end
  local with = FD.WithLine(x.key, char, Num(x.t))
  if with then lines[#lines + 1] = with end
  lines[#lines + 1] = L[EARNED_WORD[st]]
  local t = Num(x.t)
  local a, fa
  if FD.MayDismiss(x) then
    a = L.ACT_EARNED_REMOVE
    fa = function()
      -- fixer 1.7.0 (JU-02): the selection stays on this side: the next entry owed to me, else the one before, else
      -- no sheet (never the first row of the view, which may be a claim of mine with "Paid" on this very place)
      local data, after, before, seen = k.Data(), nil, nil, false
      for i = 1, #data do
        local d = data[i]
        if d == w then seen = true
        elseif d.fdItem == "earned" then
          if seen and not after then after = d end
          if not seen then before = d end
        end
      end
      local Cl = ns.Claim
      if type(Cl) == "table" and type(Cl.Dismiss) == "function" then pcall(Cl.Dismiss, x) end
      Look.Sound("click")
      local nxt = after or before
      k.state.osel = nxt and nxt.key or FD.NO_SHEET
      k.Refresh()
    end
  end
  Page(L.SHEET_EARNED, t and Look.When(t) or "", big, table.concat(lines, "\n"), Fmt(L[EARNED_NOTE[st]], { name = owner, char = char and Look.First(char) or "?" }), a, fa)   -- fixer 2 (JN-10): the char that killed
end

-- 1.9.0 bounty (K6): "With Cora, Dora" for a kill, from Payday.Helpers (nil when nobody took part or no Payday.lua)
function FD.WithLine(key, shooter, t)
  local Pd, BU = ns.Payday, ns.BountyUI
  if not (Pd and Pd.Helpers and BU and BU.Names) or type(key) ~= "string" or type(t) ~= "number" then return nil end
  local ok, list = pcall(Pd.Helpers, key, shooter, t)
  if not ok or type(list) ~= "table" or #list == 0 then return nil end
  return Fmt(L.BU_WITH, { names = BU.Names(list) })
end

-- fixer 1.7.0: the other claims on the same bounty (wire package, Feud.Rival = the paid one, Feud.Rivals = the other
-- open ones); without them (an older logic) none
function FD.Rival(c)
  local Fe = Feud()
  if not Fe or type(Fe.Rival) ~= "function" then return nil end
  local ok, r = pcall(Fe.Rival, c)
  return ok and type(r) == "table" and r ~= c and r or nil
end
function FD.RivalCount(c)
  local Fe = Feud()
  if not Fe or type(Fe.Rivals) ~= "function" then return 0 end
  local ok, l = pcall(Fe.Rivals, c)
  if not ok or type(l) ~= "table" then return 0 end
  local n = 0
  for _, y in ipairs(l) do if type(y) == "table" and y ~= c then n = n + 1 end end
  return n
end

---------------------------------------------------------------------------
-- The word switches (fixer D2: Wanted's and Unsolved's views at the top right; Unsolved at the bottom left without
-- BountyUI.lua as in 1.8.0)
---------------------------------------------------------------------------
local function Switch(LP, items)
  local k = kit()
  local f = CreateFrame("Frame", nil, LP)
  f:SetSize(260, 18)
  f:SetPoint("BOTTOMLEFT", 44, 34)
  f.items = {}
  local prev
  for i, v in ipairs(items) do
    local b = k.WordTab(f, L[v[2]], 60, function(self) v[3](self.view) end)
    b.view, b.label = v[1], L[v[2]]
    b:SetSize(math.min(110, math.max(30, k.TextWidth(b.text, 50) + 6)), 18)
    b.text:SetWordWrap(false)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 10, 0) else b:SetPoint("LEFT", 0, 0) end
    f.items[i] = b
    prev = b
  end
  f:Hide()
  return f
end

local function Count(b, n)
  local k = kit()
  local text = (n and n > 0) and (b.label .. "  " .. n) or b.label
  b.text:SetText(text)
  b:SetWidth(math.min(120, math.max(30, k.TextWidth(b.text, 50) + 6)))
  b.text:SetWidth(b:GetWidth() - 4)
end

function FD.Layout()
  local k = kit()
  if not k or not Feud() then return end
  local _, LP = k.Frames()
  if not LP then return end
  if not LP.fdWanted then
    LP.fdWanted = Switch(LP, { { "players", "VIEW_PLAYERS", FD.SetView }, { "guilds", "VIEW_GUILDS", FD.SetView },
      { "seen", "VIEW_SEEN", FD.SetView } })
    -- 1.9.0 overview (U17): "Clear list" under the list of "Seen"
    local cw = k.WordButton(LP, "", "body", 11)
    cw:SetPoint("BOTTOMRIGHT", -14, 33)
    cw:SetSize(110, 18)
    cw.text:ClearAllPoints()
    cw.text:SetPoint("RIGHT", 0, 0)
    cw.text:SetJustifyH("RIGHT")
    cw.text:SetWidth(110)
    Look.FitText(cw.text, L.SEEN_CLEAR, { sizes = { 11, 10 } })
    Look.TipIfCut(cw, cw.text)
    cw:SetScript("OnClick", function() Look.Sound("click"); ns.Tracker.SeenClear() end)
    cw:Hide()
    LP.fdSeenClear = cw
    LP.fdOpen = Switch(LP, { { "open", "VIEW_OPEN", FD.SetOpenView }, { "claims", "VIEW_CLAIMS", FD.SetOpenView },
      { "filed", "VIEW_FILED", FD.SetOpenView } })
  end
  local st = k.state
  local Fe = Feud()
  -- 1.9.0 overview (U17): the switch stands always in Wanted ("Seen" is always there); "Guilds" only with a guild
  local seenOk = ns.Tracker ~= nil and ns.Tracker.Seen ~= nil
  local guildsOk = FD.view == "guilds" or #Fe.Guilds() > 0
  local wantedOn = st.filter == "wanted" and (guildsOk or seenOk)
  LP.fdWanted:SetShown(wantedOn)
  -- fixer D2 (1.9.0): "Players · Guilds · Seen" are views: at the top right like in every other tab (rule: views at
  -- the top, narrowing at the bottom); filter and sorting stand at the bottom right (UI.lua), "Clear list" too
  if not LP.fdWanted.top then
    LP.fdWanted.top = true
    LP.fdWanted:ClearAllPoints()
    LP.fdWanted:SetPoint("TOPRIGHT", LP, "TOPRIGHT", -14, -11)
  end
  if wantedOn then
    local prev
    for _, b in ipairs(LP.fdWanted.items) do
      local show = b.view == "players" or (b.view == "guilds" and guildsOk) or (b.view == "seen" and seenOk)
      b:SetShown(show)
      b:SetOn(b.view == FD.view)
      if show then
        b:ClearAllPoints()
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 10, 0) else b:SetPoint("LEFT", 0, 0) end
        prev = b
      end
    end
    LP.fdWanted:SetWidth(FD.WantedTopWidth() or 120)
  end
  LP.fdSeenClear:SetShown(FD.SeenOn() and #ns.Tracker.Seen() > 0)
  -- 1.9.0 package 3: Unsolved is a view of the Death Log; its views "Deaths · Unsolved · Filed away" stand at the top
  -- (UI.lua, GF.LayoutJournalViews). With BountyUI.lua the claims are in the tab Bounties: no switch here. Without it
  -- (an update while the game ran, until the restart) the claims stay in Unsolved: "Cases · Claims" at the bottom
  -- left of the view Unsolved while there are claims (they narrow its list), as in 1.8.0.
  local moved = Moved()
  local claims = Fe.OpenClaims()
  local anyClaim = not moved and (#Fe.Claims() > 0 or FD.EarnedCount() > 0)
  if moved and FD.oview == "claims" then FD.oview = "open" end
  if st.filter == "open" and FD.oview == "claims" and not anyClaim then FD.oview = "open" end
  if st.filter == "open" and FD.oview == "filed" and Fe.ExpiredCount() == 0 then FD.oview = "open" end
  local openOn = st.filter == "open" and FD.oview ~= "filed" and anyClaim
  LP.fdOpen:SetShown(openOn and true or false)
  if LP.fdOpen.top ~= false then
    LP.fdOpen.top = false
    LP.fdOpen:ClearAllPoints()
    LP.fdOpen:SetPoint("BOTTOMLEFT", 44, 34)
  end
  if openOn then
    local prev
    for _, b in ipairs(LP.fdOpen.items) do
      local show = b.view ~= "filed"
      b:SetShown(show)
      b:SetOn(b.view == FD.oview)
      if b.view == "claims" then Count(b, claims) end
      b:ClearAllPoints()
      if show then
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 10, 0) else b:SetPoint("LEFT", 0, 0) end
        prev = b
      end
    end
  end
end

-- fixer D2 (1.9.0): the width of "Players · Guilds · Seen" at the top of Wanted (nil while it does not stand there);
-- UI.lua narrows the search field by it
function FD.WantedTopWidth()
  local k = kit()
  local _, LP = k.Frames()
  local Fe = Feud()
  if LP and Fe and not LP.fdWanted then FD.Layout() end   -- the first refresh asks before the switch is built
  if not (LP and LP.fdWanted and Fe) or k.state.filter ~= "wanted" then return nil end
  local seenOk = ns.Tracker ~= nil and ns.Tracker.Seen ~= nil
  local guildsOk = FD.view == "guilds" or #Fe.Guilds() > 0
  if not (guildsOk or seenOk) then return nil end
  local w, n = 0, 0
  for _, b in ipairs(LP.fdWanted.items) do
    if b.view == "players" or (b.view == "guilds" and guildsOk) or (b.view == "seen" and seenOk) then
      w = w + (b:GetWidth() or 60); n = n + 1
    end
  end
  return math.ceil(w + 10 * math.max(0, n - 1))
end

-- 1.9.0 overview (U12): the width of "Open · Filed" at the top; 1.9.0 package 3: those views stand in the switch of the
-- Death Log (UI.lua), nothing here narrows the search field any more
function FD.OpenTopWidth() return nil end

---------------------------------------------------------------------------
-- Alarm, notice, chat
---------------------------------------------------------------------------
ns:On("FEUD_SPOTTED", function(guild, key)
  if not Look.Setting("alert.enabled", true) then return end
  Look.Alarm("quiet")
  local T = ns.Tracker
  local r = T and T.Get and T.Get(key)
  local name = r and (r.surname and (r.name .. " " .. r.surname) or r.name) or (type(key) == "string" and (key:gsub("%-", " ")) or "?")
  if ns.Util and ns.Util.Print then ns.Util.Print(Fmt(L.FEUD_ALARM, { guild = guild, name = name })) end
end)

-- the book at Unsolved > Claims (a click on the slip of a claim or of an earned bounty)
-- x (fixer 1.7.0, JU-08): the entry owed to me whose slip was clicked; its sheet is shown, never another one
-- 1.9.0 bounty: the claims are Bounties > Claims now
function FD.ShowClaims(x)
  if ns.UI and ns.UI.Open then
    ns.UI.Open()
    local BU = ns.BountyUI
    if BU then BU.view = "claims" else FD.oview = "claims" end
    if ns.UI.SetFilter then ns.UI.SetFilter(BU and "bounty" or "open") end
    local k = kit()
    if k and type(x) == "table" then k.state.osel = FD.EarnedKey(x)
    elseif k and k.state.osel == FD.NO_SHEET then k.state.osel = nil end      -- fixer 2 (JN-4): the first row again
    if k then k.Refresh() end
  end
end

ns:On("CLAIM_NEW", function(c)
  if type(c) ~= "table" then return end
  local name = ClaimName(c)
  local line = Fmt(L.CLAIM_LINE, { name = Look.First(c.by), target = name, gold = c.g })
  if ns.Util and ns.Util.Print then ns.Util.Print(line) end
  local X = ns.Extras
  -- 1.10.0 debts: the notice "Bounty due" (DebtUI.lua) takes the slip's place; without it (before a restart, switch
  -- off) the slip as in 1.9.0
  local DU = ns.DebtUI
  local taken = DU and DU.TakesClaim and DU.TakesClaim()
  if X and X.Slip and not taken then
    X.Slip(L.BANNER_CLAIM, name, nil, line, c.key, FD.ShowClaims)
  end
  local k = kit()
  if k then k.Refresh() end
end)
-- fixer 2 1.7.0 (JN-4): "nothing picked" never outlives the moment: a new entry either way or the book opened again
-- shows a sheet again
function FD.ClearNoSheet()
  local k = kit()
  if k and k.state.osel == FD.NO_SHEET then k.state.osel = nil; k.Refresh() end
end
for _, ev in ipairs({ "CLAIM_NEW", "EARNED_NEW", "TOGGLE_UI" }) do ns:On(ev, function() pcall(FD.ClearNoSheet) end) end
for _, ev in ipairs({ "CLAIMS_CHANGED", "EXPIRED_CHANGED", "FEUDS_CHANGED" }) do
  ns:On(ev, function() local k = kit(); if k then k.Refresh() end end)
end

---------------------------------------------------------------------------
-- 1.7.0 claim: the shooter ("Bounty earned") and the poster after "Paid". The wire package only fires the events;
-- every word is here. One window per event: the chat line comes at once; the slip waits a moment
-- (FD.EARNED_DELAY), so the notice of the same kill (payback, taken down) is up first, and then queues behind it
-- (Extras.Slip waits for a notice on the screen) instead of pushing it away or being pushed away by it. Several
-- posters on one target in that moment give one slip (the sum and "Anna +1"), each its own chat line.
---------------------------------------------------------------------------
FD.EARNED_DELAY = 1
local function Print(s) if ns.Util and ns.Util.Print then ns.Util.Print(s) end end
local function Gold(g)
  local k = kit()
  return (k and k.GF and k.GF.Gold) and k.GF.Gold(g) or Fmt(L.MONEY_GOLD, { count = g })
end
local earnedWait = {}      -- target key -> { entries } waiting for the slip
local function EarnedSlip(key)
  local all = earnedWait[key]
  earnedWait[key] = nil
  if type(all) ~= "table" then return end
  -- fixer 1.7.0 (JU-01): the state is read again now: an entry the poster already answered (no bounty, declined,
  -- paid) gets no slip "Bounty earned"; its chat lines said it
  local list = {}
  for _, x in ipairs(all) do
    local st = FD.EState(x)
    if st == "sent" or st == "open" then list[#list + 1] = x end
  end
  if #list == 0 then return end
  local sum, top = 0, list[1]
  for _, x in ipairs(list) do
    sum = sum + FD.EGold(x)
    if FD.EGold(x) > FD.EGold(top) then top = x end
  end
  local who = FD.EOwner(top)
  if #list > 1 then who = Fmt(L.NAMES_PLUS, { name = who, count = #list - 1 }) end
  local short = Fmt(L.EARNED_SLIP_LINE, { gold = Gold(sum), name = who })
  local full = Look.Join(short, FD.Where())
  -- 1.9.0 bounty (K5): the big notice "Bounty cashed" (BountyUI.lua) in place of the slip; the slip stays the fallback
  local BU = ns.BountyUI
  if BU and BU.PaydayNotice then
    local ok, shown = pcall(BU.PaydayNotice, list, sum, top)
    if ok and shown then return end
    if not ok and ns.ReportError then ns.ReportError(shown) end
  end
  local X = ns.Extras
  if X and X.Slip then
    X.Slip(L.BANNER_EARNED, FD.ETarget(top), nil, { full, short }, Str(top.key), function() FD.ShowClaims(top) end)
  end
end
function FD.OnEarned(x)
  if type(x) ~= "table" then return end
  local target, gold = FD.ETarget(x), Gold(FD.EGold(x))
  Print(Fmt(L.CHAT_EARNED, { gold = gold, name = FD.EOwner(x), target = target,
    where = FD.Where() }))
  local key = Str(x.key) or target
  local wait = earnedWait[key]
  if not wait then
    wait = {}
    earnedWait[key] = wait
    local T = rawget(_G, "C_Timer")
    if T and T.After then T.After(FD.EARNED_DELAY, function() EarnedSlip(key) end) end
  end
  wait[#wait + 1] = x
  if not (rawget(_G, "C_Timer") and C_Timer.After) then EarnedSlip(key) end
  local k = kit()
  if k then k.Refresh() end
end
local CHANGED_LINE = { paid = "CHAT_EARNED_PAID", declined = "CHAT_EARNED_DECLINED", gone = "CHAT_EARNED_GONE" }
function FD.OnEarnedChanged(x, old)
  if type(x) ~= "table" then return end
  local st = FD.EState(x)
  -- unconfirmed to open is silent (the poster has it now, nothing for me to do); fixer 1.7.0 (JU-09): from an end
  -- state back to open says that the last line no longer holds
  if CHANGED_LINE[st] and st ~= old then
    Print(Fmt(L[CHANGED_LINE[st]], { name = FD.EOwner(x), target = FD.ETarget(x), gold = Gold(FD.EGold(x)) }))
  elseif st == "open" and (old == "paid" or old == "declined" or old == "gone") then
    Print(Fmt(L.CHAT_EARNED_REOPENED, { name = FD.EOwner(x), target = FD.ETarget(x), gold = Gold(FD.EGold(x)) }))
  end
  local k = kit()
  if k then k.Refresh() end
end
-- later (fixer 1.7.0, JU-10): the own char whose bounty guild and friends drop only at his next login
function FD.OnSettled(c, taken, later)
  if type(c) ~= "table" then return end
  -- 1.10.0 debts (fix L8): booked by mail or trade, DebtUI.lua says it in one line for the whole letter
  if (c.how == "mail" or c.how == "trade") and ns.DebtUI then
    local k = kit()
    if k then k.Refresh() end
    return
  end
  local g = Num(c.g)
  local by = Str(c.by)
  later = Str(later)
  local key = taken == true and (later and "CHAT_CLAIM_SETTLED_LATER" or "CHAT_CLAIM_SETTLED") or "CHAT_CLAIM_SETTLED_KEPT"
  Print(Fmt(L[key], { target = ClaimName(c), gold = Gold(g and g >= 0 and math.floor(g) or 0),
    name = by and Look.First(by) or "?", char = later and Look.First(later) or "?" }))   -- fixer 2 (JN-10): first names as everywhere
  local k = kit()
  if k then k.Refresh() end
end
-- every handler under pcall: an error in a word never reaches the logic that fired the event
local function Safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
end
ns:On("EARNED_NEW", Safe(FD.OnEarned))
ns:On("EARNED_CHANGED", Safe(FD.OnEarnedChanged))
ns:On("CLAIM_SETTLED", Safe(FD.OnSettled))

---------------------------------------------------------------------------
-- The page in the game's options (Esc > Options > AddOns): title, one line, "Open House Rules"
---------------------------------------------------------------------------
function FD.Options()
  local S = rawget(_G, "Settings")
  if type(S) ~= "table" or type(S.RegisterCanvasLayoutCategory) ~= "function" or type(S.RegisterAddOnCategory) ~= "function" then
    return false
  end
  if FD.optionsPanel then return true end
  local panel = CreateFrame("Frame")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", 16, -16)
  title:SetText(L.BOOK_TITLE)
  local line = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
  line:SetWidth(560)
  line:SetJustifyH("LEFT")
  line:SetText(L.OPTIONS_LINE)
  local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  button:SetSize(200, 26)
  button:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -14)
  button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  button.label:SetPoint("CENTER", 0, 0)
  button.label:SetText(L.OPTIONS_OPEN)
  button:SetScript("OnClick", function()
    local SP = rawget(_G, "SettingsPanel")
    if SP and HideUIPanel then pcall(HideUIPanel, SP) end
    if InCombatLockdown and InCombatLockdown() then return end
    if ns.UI and ns.UI.Open then ns.UI.Open() end
    if ns.UI and ns.UI.OpenPanel then ns.UI.OpenPanel("settings") end
  end)
  FD.optionsPanel, FD.optionsButton = panel, button
  S.RegisterAddOnCategory(S.RegisterCanvasLayoutCategory(panel, L.BOOK_TITLE))
  return true
end

ns:On("READY", function()
  local k = kit()
  if k and k.EMPTY then
    k.EMPTY.fguilds = { "EMPTY_FGUILDS", 2 }
    k.EMPTY.fguild = { "EMPTY_FGUILDS", 2 }
    k.EMPTY.fclaims = { "EMPTY_FCLAIMS", 2 }
    k.EMPTY.fpick = { "EMPTY_FPICK", 2 }       -- fixer 2 1.7.0 (JN-4)
    k.EMPTY.ffiled = { "EMPTY_FFILED", 2 }
  end
  local ok, err = pcall(FD.Options)
  if not ok and ns.ReportError then ns.ReportError(err) end
end)
