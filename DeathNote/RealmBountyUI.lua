local ADDON, ns = ...

-- 2.0.0 reach bounty: the view "Bounties" of the tab "in reach" (RealmUI.RegisterView) and everything else the player
-- sees of the bounties in reach (RealmBounty.lua holds data and rules, nothing here writes into them but Post, Withdraw,
-- Decide, ConfirmReceived and ReportUnpaid, each behind a click).
--   the list        on the left: what I owe (claims on my bounties), what is owed to me, my own bounties, all bounties in
--                   reach, at last what is settled. The first thing to do lies open on the right
--   the poster      a click on a target: the poster of Wanted (RealmUI.FillPoster) with who posted, how he pays, and the
--                   button "Bounty for all" (only on a Most Wanted; on others one sentence why not)
--   the sheet       "Bounty on X": quick picks and a field that takes digits only and never more than the own free gold;
--                   RealmBounty.CanPost says why not, each reason has its sentence with what to do
--   a claim         who, when, where, witnesses; three ways to pay (whisper, invite, letter), mark as paid, decline.
--                   Nothing here moves gold, sends a line of chat or invites without the click
--   earned          "Received", from day 7 on "Not received"; the stamps PAID and DECLINED in the frame of the cover
-- Outside the tab: one bundled notice after the login (Notice.Once), the reminder of day 1 and 3 (a chat line for the
-- poster alone), a slip for the own kill. Switch off: no frame, no line, no client event.

local Look = ns.Look
local L, Fmt = ns.L, ns.F
local RU = ns.RealmUI
if type(RU) ~= "table" then return end

local RBU = {}
ns.RealmBountyUI = RBU

RBU.sel = nil               -- key of the selected row of the view
RBU.offset = 0
RBU.said = nil              -- { sel, text }: the answer to a click, on the sheet until another row is picked
RBU.QUICK = { 10, 50, 100, 500 }
RBU.ROW_H, RBU.HEAD_H, RBU.LIST_H = 44, 24, 396
RBU.FACE, RBU.EDGE = 28, 36  -- as the rows of Wanted
RBU.DEAF = 0.5              -- seconds the buttons are deaf after one of them changed the sheet (FeudUI.lua)
RBU.NEWS_DELAY = 45         -- seconds after the login (the quiet of Notice.lua is over by then)
RBU.FIT_HEAD = { sizes = { 26, 22, 19, 16 } }
RBU.FIT_WHEN = { sizes = { 11, 10, 9 } }
RBU.FIT_WORD = { sizes = { 11, 10 } }
RBU.FIT_LINE = { sizes = { 10, 9 } }
RBU.FIT_BIG = { sizes = { 22, 19, 16 }, lines = 2, wrapFirst = true }

local DAY = 86400
local K
local function kit()
  if not K then K = ns.UI and ns.UI.Kit end
  return K
end
local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end
local function B() return ns.RealmBounty end
local function Gold(g) return kit().GF.Gold(math.max(0, math.floor(tonumber(g) or 0))) end
local function First(s) return Look.First(s) end
local function Print(s) if ns.Util and ns.Util.Print then ns.Util.Print(s) end end
local function After(s, fn)
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(s, fn) else fn() end
end
local function Safe(fn)
  return function(...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
    if ns.ReportError then ns.ReportError(v) end
  end
end
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end
function RBU.On() return B() ~= nil and RU.On() and ns.Realm.Enabled() end

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------
-- the paying habit of a poster: a quiet sign and its sentence (one or two complaints are never told: RealmBounty.Morale)
RBU.MORALE = { paid = { "REACHB_M_PAID", "done" }, none = { "REACHB_M_NONE", "rest" }, reported = { "REACHB_M_NONE", "rest" },
  open = { "REACHB_M_OPEN", "rest" }, unpaid = { "REACHB_M_UNPAID", "open" } }
function RBU.MoraleWord(kind)
  local m = RBU.MORALE[kind] or RBU.MORALE.none
  return L[m[1]], m[2]
end
function RBU.Left(sec)
  if sec < DAY then return L.REACHB_LEFT_TODAY end
  return Fmt(L.REACHB_LEFT, { days = math.floor(sec / DAY + 0.5) })
end
function RBU.From(rows)
  local more = #rows - 1
  if rows[1].own then return more > 0 and Fmt(L.NAMES_PLUS, { name = L.BU_FROM_YOU, count = more }) or L.BU_FROM_YOU end
  local s = First(rows[1].by)
  if more > 0 then s = Fmt(L.NAMES_PLUS, { name = s, count = more }) end
  return Fmt(L.BU_FROM, { names = s })
end
-- every poster with gold, time left and how he pays (tooltip of a row and of the value on the poster)
function RBU.RowsTip(name, rows)
  local t = { name }
  for i = 1, math.min(#rows, 10) do
    local r = rows[i]
    t[#t + 1] = Look.Join(Fmt(L.BU_POSTER_LINE, { name = r.own and L.BU_YOU or r.by, gold = Gold(r.g) }), RBU.Left(r.left),
      not r.own and RBU.MoraleWord(r.morale) or nil)
  end
  return t
end
local function Zone(id)
  if (tonumber(id) or 0) <= 0 then return nil end
  return ns.Call and ns.Call.MapName and ns.Call.MapName(id) or nil
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------
local WAIT = { sent = true, open = true, reported = true }
RBU.items = {}
-- a claim or a record: its key never holds its place in the list
local function ClaimKey(c) return "c\0" .. c.key .. "\0" .. c.by .. "\0" .. c.t end
local function EarnedKey(x) return "e\0" .. x.key .. "\0" .. x.owner .. "\0" .. x.t end
RBU.ClaimKey, RBU.EarnedKey = ClaimKey, EarnedKey
local function Person(key)       -- what is known of a target, for the photo
  local row, e = ns.Realm.Get(key), ns.Store.Get(key)
  local who = { class = row and row.class or e and e.class, level = row and row.level, race = e and e.race, sex = e and e.sex }
  if row then who.race, who.sex = RU.RaceSex(row, e) end
  return who
end
-- the list is read when something changed (the events at the end of this part) or the view is entered, never for a click
RBU.dirty, RBU.LOAD_AGE = true, 60      -- seconds: bounties run out without an event
function RBU.Load()
  if not RBU.dirty and GetTime() - (RBU.loadedAt or 0) < RBU.LOAD_AGE then return RBU.items end
  RBU.dirty, RBU.loadedAt = false, GetTime()
  local out, X = {}, B()
  local owe, sum, earn, esum, done = {}, 0, {}, 0, {}
  for _, c in ipairs(X.Claims()) do
    local it = { kind = "claim", key = ClaimKey(c), c = c, t = c.t, target = c.key }
    if c.state == "open" then owe[#owe + 1] = it; sum = sum + c.g
    elseif c.state == "later" then it.later = true; owe[#owe + 1] = it
    elseif c.state == "paid" or c.state == "declined" then done[#done + 1] = it end
  end
  for _, x in ipairs(X.Earned()) do
    local it = { kind = "earned", key = EarnedKey(x), x = x, t = x.t, target = x.key }
    if WAIT[x.state] then earn[#earn + 1] = it; esum = esum + x.g else done[#done + 1] = it end
  end
  local function byAge(a, b)
    if (a.later or false) ~= (b.later or false) then return not a.later end
    if a.t ~= b.t then return a.t < b.t end
    return a.key < b.key
  end
  table.sort(owe, byAge); table.sort(earn, byAge)
  table.sort(done, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
  local function section(head, list)
    if #list == 0 then return end
    out[#out + 1] = { head = head }
    for _, it in ipairs(list) do
      it.who = it.who or Person(it.target)
      out[#out + 1] = it
    end
  end
  section(Look.Join(L.SECTION_OWE, sum > 0 and Gold(sum)), owe)
  section(Look.Join(L.SECTION_EARNED, esum > 0 and Gold(esum)), earn)
  local mine, all = {}, {}
  for _, o in ipairs(X.OwnList()) do
    mine[#mine + 1] = { kind = "own", key = "o\0" .. o.char .. "\0" .. o.key, o = o, t = o.t, target = o.key }
  end
  section(L.REACHB_MINE, mine)
  for _, row in ipairs(ns.Realm.List({ bounty = true })) do
    local rows = X.Rows(row.key)
    if #rows > 0 then
      local race, sex = RU.RaceSex(row, ns.Store.Get(row.key))
      all[#all + 1] = { kind = "target", key = "t\0" .. row.key, target = row.key, row = row, rows = rows, sum = (X.Total(row.key)),
        who = { class = row.class, level = row.level, race = race, sex = sex } }
    end
  end
  table.sort(all, function(a, b)
    if a.sum ~= b.sum then return a.sum > b.sum end
    return (a.row.place or 99) < (b.row.place or 99)
  end)
  section(L.MANUAL_REACH_TITLE, all)
  section(L.SECTION_SETTLED, done)
  RBU.items = out
  return out
end
-- open claims on my bounties
function RBU.Count()
  local n = 0
  if not RBU.On() then return 0 end
  for _, c in ipairs(B().Claims()) do if c.state == "open" then n = n + 1 end end
  return n
end

-- what waits for a click of mine: claims on my bounties, and gold reported as paid (did it come?). Gold only granted waits
-- for the other one and does not count. The number beside the word of the view and on the tab
function RBU.Waiting()
  local n = RBU.Count()
  if not RBU.On() then return 0 end
  for _, x in ipairs(B().Earned()) do if x.state == "reported" then n = n + 1 end end
  return n
end
RU.Waiting = RBU.Waiting

-- state -> word, meaning. "reported as paid" until the shooter has said so too
function RBU.ClaimWord(c)
  if c.state == "paid" then
    if c.conf then return L.CLAIM_PAID, "done" end
    return L.REACHB_REPORTED, "rest"
  elseif c.state == "declined" then return L.CLAIM_DECLINED, "rest"
  elseif c.state == "later" then return L.REACHB_LATER, "rest" end
  return L.CLAIM_OPEN, "open"
end
RBU.EARNED = { sent = { "EARNED_SENT", "open" }, open = { "CLAIM_OPEN", "open" }, reported = { "REACHB_REPORTED", "open" },
  paid = { "CLAIM_PAID", "done" }, declined = { "CLAIM_DECLINED", "rest" }, gone = { "EARNED_GONE", "rest" } }
function RBU.EarnedWord(x)
  local w = RBU.EARNED[x.state] or RBU.EARNED.sent
  return L[w[1]], w[2]
end

---------------------------------------------------------------------------
-- Left page
---------------------------------------------------------------------------
local V      -- the left side of the view
local function Pick(item)
  RBU.sel, RBU.said = item.key, nil
  local k = kit()
  if k.state.panel then k.ClosePanel(true) end
  k.ShowRight()
end
local function BuildRow(i)
  local k = kit()
  local r = k.UX.MakeRow(V.list, i)
  r.edge = RBU.EDGE
  r.price:ClearAllPoints()
  r.price:SetPoint("BOTTOMRIGHT", -6 - RBU.EDGE, 2)
  r.mark:ClearAllPoints()
  r.mark:SetPoint("BOTTOMRIGHT", -6 - RBU.EDGE, 8)
  r.right:ClearAllPoints()
  r.right:SetPoint("TOPRIGHT", -6 - RBU.EDGE, -6)
  local f = CreateFrame("Frame", nil, r)
  f:SetSize(RBU.FACE, RBU.FACE)
  f:SetPoint("TOPRIGHT", -8, -6)
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(C(Look.INK, 0.85))
  local sheet = f:CreateTexture(nil, "BORDER")
  sheet:SetPoint("TOPLEFT", 1, -1); sheet:SetPoint("BOTTOMRIGHT", -1, 1)
  Look.Skin(sheet, "mugshot")
  r.photo = f
  r.face = Look.NewFace(f, { size = RBU.FACE - 2, badge = 13, live = false })
  -- how he pays: a small sign left of the name, its sentence in the tooltip and on the poster
  r.moral = r:CreateTexture(nil, "ARTWORK")
  r.moral:SetSize(12, 12)
  r.moral:SetPoint("TOPRIGHT", r, "TOPLEFT", 31, -8)
  r.moral:Hide()
  r:SetScript("OnClick", function(self, mouse)
    local item = self.item
    if not item then return end
    if mouse == "RightButton" and item.kind == "target" then
      Pick(item)
      RU.Menu(item.row, self)
      return
    end
    if item.row and k.UX.Shift() and k.UX.InsertIntoChat(item.row.name) then return end
    Look.Sound("click")
    Pick(item)
  end)
  return r
end

local function Bind(r, item)
  local k = kit()
  k.SetRowMode(r, "normal")
  k.SetRank(r, nil)
  r.skull:Hide(); r.strike:Hide(); r.coin:Hide(); r.moral:Hide()
  local lvl = item.kind == "target" and (item.who.level or 0) > 0 and Fmt(L.POSTER_LEVEL, { level = item.who.level }) or ""
  r.right:SetText(lvl)
  r.right:SetShown(lvl ~= "")
  local inset = 6 + RBU.EDGE + (lvl ~= "" and math.ceil(k.TextWidth(r.right, 50)) + 8 or 0)
  r.name:ClearAllPoints()
  r.name:SetPoint("TOPLEFT", 40, -1)
  r.name:SetPoint("RIGHT", -inset, 0)
  r.nameInset = inset
  local name, sub, mark, tone, mean, tip
  if item.kind == "target" then
    local top = item.rows[1]
    local word, sign = RBU.MoraleWord(top.morale)
    if top.own then word = nil end
    local from = RBU.From(item.rows)
    name = item.row.name
    sub = { Look.Join(from, RBU.Left(top.left), word), Look.Join(from, RBU.Left(top.left)), from }
    mark = item.sum > 0 and { price = Gold(item.sum) } or nil
    tip = function(it) return RBU.RowsTip(it.row.name, it.rows) end
    if word then Look.Sign(r.moral, sign) end
  elseif item.kind == "own" then
    local o = item.o
    name = o.name
    sub = { Look.Join(RBU.Left(o.left), not o.mine and First(o.char)), RBU.Left(o.left) }
    mark = { price = Gold(o.g) }
  elseif item.kind == "claim" then
    local c = item.c
    local word, m = RBU.ClaimWord(c)
    local live = c.state == "open"
    name = c.by
    local who = Fmt(L.CLAIM_FOR, { target = c.name })
    sub = { Look.Join(not live and Gold(c.g), who, Look.Ago(c.t)), who }
    if live then mark = { price = Gold(c.g) } else mark, mean = word, m end
    tone = (live or c.state == "later") and "normal" or "pale"
  else
    local x = item.x
    local word, m = RBU.EarnedWord(x)
    local live = WAIT[x.state]
    name = x.name
    local who = Fmt(L.BU_FROM, { names = First(x.owner) })
    sub = { Look.Join(not live and Gold(x.g), who, live and word, Look.Ago(x.t)), Look.Join(not live and Gold(x.g), who) }
    if live then mark = { price = Gold(x.g) } else mark, mean = word, m end
    tone = live and "normal" or "pale"
  end
  k.SetRow(r, name, sub, mark, tone or "normal", mean)
  if item.who.class then k.RowClass(r, item.who.class) end
  r.icon:Hide()
  Look.Face(r.face, { class = item.who.class, race = item.who.race, sex = item.who.sex })
  r.tipFn = tip
  r.under:SetShown(RBU.sel == item.key)
  r.under:SetWidth(k.InkWidth(r.name))
end

local function BuildHead()
  local h = CreateFrame("Frame", nil, V.list)
  h:SetSize(RU.AREA.w - 24, RBU.HEAD_H)
  h.text = Look.Text(h, "body", 11, Look.INK)
  h.text:SetPoint("LEFT", 40, -1)
  h.text:SetWidth(RU.AREA.w - 24 - 52)
  h.text:SetJustifyH("LEFT")
  h.text:SetWordWrap(false)
  h.text:SetTextColor(C(Look.INK, Look.TONE.label))
  h.rule = h:CreateTexture(nil, "ARTWORK")
  h.rule:SetHeight(1)
  h.rule:SetPoint("BOTTOMLEFT", 6, 0); h.rule:SetPoint("BOTTOMRIGHT", -6, 0)
  h.rule:SetColorTexture(C(Look.INK, 0.5))
  return h
end
local function heightOf(item) return item.head and RBU.HEAD_H or RBU.ROW_H end
function RBU.MaxOffset()
  local h = 0
  for i = #RBU.items, 1, -1 do
    h = h + heightOf(RBU.items[i])
    if h > RBU.LIST_H then return i end
  end
  return 0
end
function RBU.BindList()
  if not V then return end
  local max = RBU.MaxOffset()
  RBU.offset = math.max(0, math.min(max, RBU.offset))
  local y, r, h = 0, 0, 0
  for i = RBU.offset + 1, #RBU.items do
    local item = RBU.items[i]
    local ih = heightOf(item)
    if y + ih > RBU.LIST_H then break end
    local f
    if item.head then
      h = h + 1
      f = V.heads[h] or BuildHead()
      V.heads[h] = f
      Look.FitText(f.text, item.head, RBU.FIT_WORD)
    else
      r = r + 1
      f = V.rows[r] or BuildRow(r)
      V.rows[r] = f
      f.item = item
      Bind(f, item)
    end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", 4, -y)
    f:Show()
    y = y + ih
  end
  for i = r + 1, #V.rows do V.rows[i].item = nil; V.rows[i]:Hide() end
  for i = h + 1, #V.heads do V.heads[i]:Hide() end
  V.scroll:SetMinMaxValues(0, max)
  V.scroll:SetValue(RBU.offset)
  V.scroll:SetShown(max > 0)
end
local function Turn(o)
  o = math.max(0, math.min(RBU.MaxOffset(), o))
  if o ~= RBU.offset then RBU.offset = o; kit().HideMenu(); RBU.BindList() end
end

---------------------------------------------------------------------------
-- Right page: one sheet for a claim, a record and an own bounty
---------------------------------------------------------------------------
local S
local function Build(left, right)
  local k = kit()
  k.EMPTY.reachbounty = { "EMPTY_REACHB", 2 }
  k.GF.EMPTY_STEP.reachbounty = { "REACH_V_WANTED", function() RU.SetView("wanted") end }
  k.GF.STAMPS.rbpaid = { "STAMP_PAID", 9, 2, "rache" }
  k.GF.STAMPS.rbdeclined = { "STAMP_DECLINED", 9, 1, "rache" }
  V = left
  V.list = CreateFrame("Frame", nil, left)
  V.list:SetPoint("TOPLEFT", 0, -8)
  V.list:SetSize(RU.AREA.w, RBU.LIST_H)
  V.list:EnableMouseWheel(true)
  V.list:SetScript("OnMouseWheel", function(_, delta) Turn(RBU.offset - delta * 2) end)
  V.rows, V.heads = {}, {}
  local sc = CreateFrame("Slider", nil, V.list)
  sc:SetOrientation("VERTICAL")
  sc:SetSize(14, RBU.LIST_H - 8)
  sc:SetPoint("TOPRIGHT", -4, -4)
  local track = sc:CreateTexture(nil, "BACKGROUND")
  track:SetColorTexture(C(Look.INK, 0.12))
  track:SetWidth(5)
  track:SetPoint("TOP"); track:SetPoint("BOTTOM")
  local thumb = sc:CreateTexture(nil, "OVERLAY")
  thumb:SetColorTexture(0, 0, 0, 0)
  thumb:SetSize(14, 34)
  sc:SetThumbTexture(thumb)
  local tv = sc:CreateTexture(nil, "OVERLAY", nil, 1)
  tv:SetColorTexture(C(Look.INK, 0.75))
  tv:SetWidth(5)
  tv:SetPoint("TOP", thumb, "TOP"); tv:SetPoint("BOTTOM", thumb, "BOTTOM")
  sc:SetMinMaxValues(0, 0)
  sc:SetValueStep(1)
  if sc.SetObeyStepOnDrag then sc:SetObeyStepOnDrag(true) end
  sc:SetScript("OnValueChanged", function(_, v) Turn(math.floor((v or 0) + 0.5)) end)
  V.scroll = sc

  S = CreateFrame("Frame", nil, right)
  S:SetAllPoints()
  RBU.sheet = S
  S.head = Look.Text(S, "head", 26, Look.INK)
  S.head:SetPoint("TOPLEFT", 24, -16)
  S.head:SetWidth(180)
  S.head:SetJustifyH("LEFT")
  S.head:SetWordWrap(false)
  S.headHit = CreateFrame("Frame", nil, S)
  S.headHit:SetAllPoints(S.head)
  Look.TipIfCut(S.headHit, S.head)
  S.when = Look.Text(S, "type", 11, Look.INK)
  S.when:SetPoint("TOPRIGHT", -24, -28)
  S.when:SetWidth(116)
  S.when:SetJustifyH("RIGHT")
  S.when:SetWordWrap(false)
  S.whenHit = CreateFrame("Frame", nil, S)
  S.whenHit:SetAllPoints(S.when)
  Look.TipIfCut(S.whenHit, S.when)
  k.Rule(S, -52, 24, 24, 0.7)
  -- the text rolls when a language needs more room; the buttons stand below it, always in the same places
  S.page = Look.Page(S, { top = 56, foot = 96, w = 352, h = 452, paper = "paper" })
  S.big = Look.Text(S.page.body, "hand", 22, Look.INK)
  S.big:SetWidth(296)
  S.big:SetJustifyH("LEFT")
  S.lines = {}
  local F = S.page.foot
  S.how = k.Label(F, L.REACHB_HOW)
  S.how:SetPoint("TOPLEFT", 24, -6)
  S.how:SetWidth(304)
  S.how:SetJustifyH("LEFT")
  S.how:SetWordWrap(false)
  S.ways, S.acts = {}, {}
  for i = 1, 3 do
    S.ways[i] = k.InkButton(F, "", 96, 24)
    S.ways[i]:SetPoint("BOTTOMLEFT", 24 + (i - 1) * 104, 44)
  end
  for i = 1, 2 do
    S.acts[i] = k.InkButton(F, "", 148, 24)
    S.acts[i]:SetPoint("BOTTOMLEFT", 24 + (i - 1) * 156, 12)
  end
  -- the three ways: the letter has the longest word in every language, so it gets the most room (the same places everywhere)
  local x = 24
  for i, w in ipairs({ 88, 80, 120 }) do
    S.ways[i]:ClearAllPoints()
    S.ways[i]:SetPoint("BOTTOMLEFT", x, 44)
    S.ways[i]:SetWidth(w)
    x = x + w + 8
  end
  S.stamp = F:CreateTexture(nil, "OVERLAY", nil, 3)
  S.stamp:SetSize(k.GF.STAMP_W, k.GF.STAMP_H)
  S.stamp:SetPoint("BOTTOMRIGHT", -20, 14)
  S.stamp:SetAlpha(0.92)
  k.GF.StampLabel(F, S.stamp)
end

local deafUntil = 0
-- spec = { { text, fn, quiet }, ... }; a quiet button stands pale and says why when it is pressed
local function Buttons(list, spec)
  for i, b in ipairs(list) do
    local s = spec and spec[i]
    b:SetShown(s ~= nil)
    b.fn = nil
    if s then
      b:SetLabel(s[1])
      b:SetAlpha(s[3] and 0.5 or 1)
      b.quiet = s[3] and true or nil
      b.fn = function()
        if GetTime() < deafUntil then return end
        s[2]()
      end
    end
  end
end
local function Say(text)
  RBU.said = { sel = RBU.sel, text = text }
  kit().Refresh()
end
local function Changed()      -- a button changed the state: the next click is a new one
  deafUntil = GetTime() + RBU.DEAF
  RBU.said = nil
  kit().Refresh()
end
-- o = { head, when, big, lines = { text | { text, meaning } }, ways, acts, stamp }
local function Fill(o)
  local k = kit()
  Look.FitText(S.head, o.head, RBU.FIT_HEAD)
  Look.FitText(S.when, o.when or "", RBU.FIT_WHEN)
  S.big:ClearAllPoints()
  S.big:SetPoint("TOPLEFT", 24, -6)
  Look.FitText(S.big, o.big, RBU.FIT_BIG)
  local y = 6 + math.ceil(Look.TextH(S.big)) + 8
  local lines = {}
  if RBU.said and RBU.said.sel == RBU.sel then lines[1] = { RBU.said.text, "said" } end
  for i = 1, #o.lines do lines[#lines + 1] = o.lines[i] end
  for i = 1, math.max(#lines, #S.lines) do
    local fs, t = S.lines[i], lines[i]
    if t and not fs then
      fs = Look.Text(S.page.body, "type", 11, Look.INK)
      fs:SetWidth(296)
      fs:SetJustifyH("LEFT")
      fs:SetSpacing(2)
      S.lines[i] = fs
    end
    fs:SetShown(t ~= nil)
    if t then
      local text, mean = t, nil
      if type(t) == "table" then text, mean = t[1], t[2] end
      fs:SetText(text)
      if mean == "said" then fs:SetTextColor(C(Look.RED_INK))
      elseif mean then Look.MeanInk(fs, mean) else fs:SetTextColor(C(Look.INK)) end
      fs:ClearAllPoints()
      fs:SetPoint("TOPLEFT", 24, -y)
      y = y + math.ceil(Look.TextH(fs)) + 7
    end
  end
  if S.of ~= RBU.sel then S.of = RBU.sel; S.page:Top() end
  S.page:Layout(y - 7)
  S.how:SetShown(o.ways ~= nil)
  Buttons(S.ways, o.ways)
  Buttons(S.acts, o.acts)
  if o.stamp then k.GF.Stamp(S.stamp, o.stamp) end
  k.GF.ShowStamp(S.stamp, o.stamp ~= nil)
end

---------------------------------------------------------------------------
-- The three ways to a shooter. Each one is a click; none of them sends a line or moves gold
---------------------------------------------------------------------------
-- opens the chat line with his name in it; nothing goes out until the player writes and sends it
function RBU.Tell(name)
  local U = rawget(_G, "ChatFrameUtil")
  local tell = type(U) == "table" and U.SendTell or rawget(_G, "ChatFrame_SendTell")
  if type(tell) == "function" and pcall(tell, name) then return true end
  local open = type(U) == "table" and U.OpenChat or rawget(_G, "ChatFrame_OpenChat")
  return type(open) == "function" and pcall(open, "/w " .. name .. " ") or false
end
function RBU.Invite(name)
  local P = rawget(_G, "C_PartyInfo")
  local inv = type(P) == "table" and P.InviteUnit or rawget(_G, "InviteUnit")
  return type(inv) == "function" and pcall(inv, name) or false
end
-- at the open mailbox the letter is filled in at once (DebtUI.FillLetter); elsewhere it waits for the next mailbox
function RBU.Letter(c)
  local D, DU = ns.Debt, ns.DebtUI
  if not (D and DU and DU.FillLetter) then return false end
  if D.mail and D.mail.open and DU.FillLetter(c) then RBU.letter = nil; return true end
  RBU.letter = c
  return false
end
ns:On("DEBT_MAILBOX", Safe(function(on)
  local c = RBU.letter
  if not on or not c then return end
  RBU.letter = nil
  After(0.1, Safe(function()
    local D = ns.Debt
    if c.state == "open" and RBU.On() and D.mail and D.mail.open then ns.DebtUI.FillLetter(c) end
  end))
end))
local function TellWay(name)
  return { L.REACHB_TELL, function() if not RBU.Tell(name) then Say(Fmt(L.REACHB_CANT, { name = name })) end end }
end

---------------------------------------------------------------------------
-- The three kinds of sheets
---------------------------------------------------------------------------
-- a claim on my bounty: what supports it, three ways to pay, my word
function RBU.ClaimSheet(c)
  local X = B()
  local ev = X.Evidence(c) or { witnesses = {}, rivals = 0 }
  local name = First(c.by)
  local word, mean = RBU.ClaimWord(c)
  local open = c.state == "open"
  local lines = { Look.Join(Fmt(L.CLAIM_FOR, { target = c.name }), Zone(c.map)) }
  lines[#lines + 1] = (tonumber(c.lv) or 0) > 0 and Fmt(L.REACHB_EV_WHO, { name = c.by, level = c.lv }) or c.by
  if not open then lines[#lines + 1] = { word, mean } end
  if open or c.state == "later" then
    if #ev.witnesses > 0 then lines[#lines + 1] = { Fmt(L.REACHB_EV_WITNESS, { names = Look.NameList(ev.witnesses, 4) }), "done" }
    else lines[#lines + 1] = L.REACHB_EV_ALONE end
    if ev.again then lines[#lines + 1] = L.REACHB_EV_AGAIN end
    if ev.received then lines[#lines + 1] = { L.REACHB_EV_GOT, "done" } elseif c.un then lines[#lines + 1] = { L.REACHB_EV_NOT, "open" } end
  end
  local function decide(how)
    return function()
      if X.Decide(c, how, "hand") then Changed() else Say(L.CHAT_CLAIM_UNCHANGED) end
    end
  end
  local ways, acts, stamp
  if open then
    if ev.rivals > 0 then lines[#lines + 1] = Fmt(L.REACHB_EV_RIVALS, { count = ev.rivals }) end
    lines[#lines + 1] = Fmt(L.DEBT_SHEET_HOW, { name = name, gold = Gold(c.g) })
    ways = { TellWay(c.by),
      { L.REACHB_INVITE, function()
        Say(Fmt(RBU.Invite(c.by) and L.REACHB_INVITED or L.REACHB_CANT, { name = c.by }))
      end },
      { L.DEBT_PREPARE, function() if not RBU.Letter(c) then Say(L.REACHB_TO_MAIL) end end } }
    acts = { { L.ACT_PAID, decide("paid") }, { L.ACT_DECLINE, decide("declined") } }
  elseif c.state == "later" then
    local first
    for _, y in ipairs(X.Claims()) do
      if y ~= c and y.key == c.key and y.char == c.char and y.b == c.b and y.state == "open" then first = y end
    end
    if first then lines[#lines + 1] = Fmt(L.REACHB_LATER_NOTE, { name = First(first.by) }) end
    acts = { { L.ACT_DECLINE, decide("declined") } }
  elseif c.state == "paid" then
    lines[#lines + 1] = Fmt(c.conf and L.REACHB_DONE_NOTE or L.REACHB_PAID_NOTE, { name = name })
    if c.un and not c.conf then lines[#lines + 1] = { L.REACHB_EV_NOT, "open" } end
    if c.conf then stamp = "rbpaid" else acts = { { L.ACT_REOPEN, decide("open") } } end
  else
    stamp, acts = "rbdeclined", { { L.ACT_REOPEN, decide("open") } }
  end
  Fill({ head = L.SHEET_CLAIM, when = Look.When(c.t), big = Fmt(L.CLAIM_HEAD, { gold = Gold(c.g), name = name }), lines = lines,
    ways = ways, acts = acts, stamp = stamp })
end

RBU.EARNED_NOTE = { sent = "EARNED_NOTE_SENT", open = "EARNED_NOTE_OPEN", reported = "REACHB_REPORTED_NOTE",
  paid = "REACHB_GOT_NOTE", declined = "EARNED_NOTE_DECLINED", gone = "EARNED_NOTE_GONE" }
-- my kill on the bounty of somebody else
function RBU.EarnedSheet(x)
  local X = B()
  local owner, char = First(x.owner), First(x.char)
  local word, mean = RBU.EarnedWord(x)
  local lines = { Look.Join(Fmt(L.CLAIM_FOR, { target = x.name }), Zone(x.map)), Fmt(L.EARNED_KILLED_BY, { name = char }), { word, mean } }
  lines[#lines + 1] = Fmt(L[RBU.EARNED_NOTE[x.state] or "EARNED_NOTE_SENT"], { name = owner, char = char, button = L.REACHB_GOT })
  local asks = ns.Realm.C.BOUNTY.CLAIM_DAYS      -- "no bounty" may change: the book asks again until then (RealmBounty.lua)
  if x.state == "gone" and ns.Realm.Now() < x.t + asks * DAY then lines[#lines + 1] = Fmt(L.REACHB_GONE_ASKS, { days = asks }) end
  local acts, stamp
  if x.state ~= "paid" and x.state ~= "gone" then
    local days = ns.Realm.C.BOUNTY.UNPAID_DAYS
    local from = x.t + days * DAY
    local early = ns.Realm.Now() < from
    local note
    if x.un then note = Fmt(L.REACHB_NOT_SAID, { count = ns.Realm.C.UNPAID_SHOOTERS, button = L.REACHB_GOT })
    elseif early then note = Fmt(L.REACHB_NOT_EARLY, { button = L.REACHB_NOT, time = Look.When(from), days = days }) end
    if note then lines[#lines + 1] = note end
    if x.state ~= "declined" then
      acts = { { L.REACHB_GOT, function()
        if X.ConfirmReceived(x, "hand") then Look.Alarm("payday"); Changed() end
      end } }
    else
      stamp, acts = "rbdeclined", {}
    end
    if not x.un then
      acts[#acts + 1] = { L.REACHB_NOT, function()
        local ok, why = X.ReportUnpaid(x)
        if ok then Changed()
        elseif why == "early" then Say(note or L.CHAT_CLAIM_UNCHANGED)
        elseif why == "state" then Say(Fmt(L.REACHB_OTHER_CHAR, { char = x.char }))
        else Say(L.CHAT_CLAIM_UNCHANGED) end
      end, early }
    end
  elseif x.state == "paid" then
    stamp = "rbpaid"
  end
  local ways = x.state ~= "paid" and x.state ~= "gone" and { TellWay(x.owner) } or nil
  Fill({ head = L.SHEET_EARNED, when = Look.When(x.t), big = Fmt(L.EARNED_HEAD, { gold = Gold(x.g), name = owner }), lines = lines,
    ways = ways, acts = acts, stamp = stamp })
  if ways then S.how:Hide() end      -- (the label says how I pay)
end

-- one of my own bounties
function RBU.OwnSheet(o)
  local lines = { RBU.Left(o.left) }
  if not o.shown then lines[#lines + 1] = L.REACHB_OWN_HIDDEN end
  if o.mine then lines[#lines + 1] = Fmt(L.REACHB_SEEN, { days = ns.Realm.C.BOUNTY_DAYS })
  else lines[#lines + 1] = Fmt(L.REACHB_OTHER_CHAR, { char = o.char }) end
  local acts
  if o.mine then
    acts = { { L.BU_TAKEBACK, function() B().Withdraw(o.key); RBU.sel = nil; Changed() end } }
    if o.shown then table.insert(acts, 1, { L.REACHB_RAISE, function() RBU.OpenPost(o.key) end }) end
  end
  Fill({ head = L.REACHB_OWN_HEAD, when = Look.When(o.t), big = o.name, lines = { { Gold(o.g), "gold" }, unpack(lines) }, acts = acts })
end

local function Show(left, right)
  local items = RBU.Load()
  if #items == 0 then RBU.BindList(); return "empty" end
  local it, first
  for _, x in ipairs(items) do
    if x.key then
      first = first or x
      if x.key == RBU.sel then it = x end
    end
  end
  if not it then it = first; RBU.sel, RBU.said = it.key, nil end
  RBU.BindList()
  if it.kind == "target" then
    right:Hide()
    RU.FillPoster(it.row)
  elseif it.kind == "claim" then RBU.ClaimSheet(it.c)
  elseif it.kind == "earned" then RBU.EarnedSheet(it.x)
  else RBU.OwnSheet(it.o) end
end

if B() then
  RU.RegisterView("bounty", { build = Build, show = Show, count = RBU.Waiting, empty = "reachbounty", sees = false,
    hide = function() RBU.dirty = true end })
end
-- the way in from a notice or another page: the view with this claim or record open
function RBU.Open(sel)
  if not RBU.On() then return false end
  RBU.sel, RBU.said, RBU.offset = sel, nil, 0
  return RU.Open("bounty")
end
function RBU.OpenClaim(c) return RBU.Open(ClaimKey(c)) end
function RBU.OpenEarned(x) return RBU.Open(EarnedKey(x)) end

---------------------------------------------------------------------------
-- On the poster of the tab (RealmUI.lua calls after it filled one): the second button, one line above the buttons
---------------------------------------------------------------------------
function RU.PosterMore(x, E)
  if not RBU.On() then return end
  if not E.reachBounty then
    local fs = Look.Text(E, "body", 10, Look.INK)
    fs:SetPoint("BOTTOMLEFT", 20, 38)
    fs:SetWidth(312)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    fs.hit = CreateFrame("Frame", nil, E)
    fs.hit:SetAllPoints(fs)
    Look.TipIfCut(fs.hit, fs)
    E.reachBounty = fs
  end
  local fs = E.reachBounty
  local rows = B().Rows(x.key)
  fs:SetTextColor(C(Look.INK, Look.TONE.sub))
  if x.tier ~= 2 then
    Look.FitText(fs, L.REACHB_ONLY_MOST, RBU.FIT_LINE)
  elseif #rows == 0 then
    Look.FitText(fs, "", RBU.FIT_LINE)
  else
    -- how much in reach, from whom, how he pays; shorter forms before anything is cut
    local gold, from = Gold((B().Total(x.key))), RBU.From(rows)
    local word, mean
    if not rows[1].own then word, mean = RBU.MoraleWord(rows[1].morale) end
    if mean and mean ~= "rest" then Look.MeanInk(fs, mean) end
    if not Look.FitText(fs, Look.Join(L.REACHB_TAG, gold, from, word), RBU.FIT_LINE)
      and not Look.FitText(fs, Look.Join(gold, from, word), RBU.FIT_LINE) then
      Look.FitText(fs, Look.Join(from, word), RBU.FIT_LINE)
    end
  end
  fs:Show(); fs.hit:Show()
  if x.tier ~= 2 then return end
  -- one way to a bounty on this poster: the one for all (guild and friends have theirs in Wanted)
  E.postBounty:Hide()
  E.bountyHit.key = nil
  E.bountyHit.tip = #rows > 0 and RBU.RowsTip(x.name, rows) or nil
  E.bountyHit:SetShown(#rows > 0)
  local own
  for _, r in ipairs(rows) do if r.mine then own = true end end
  local b = E.buttons[2]
  b:SetLabel(own and L.POSTER_BOUNTY_CHANGE or L.REACHB_POST)
  b.fn = function() RBU.OpenPost(x.key) end
  b:Show()
  E.specSig = nil       -- the next poster sets its own buttons again
end
-- the right to post is gone while its sheet lies open: the sheet goes too
function RU.HidePost()
  local R = RBU.post
  if not (R and R:IsShown()) then return end
  R:Hide()
  local k = kit()
  if k.state.panel == "reachpost" then k.SetPanel(nil) end
end
function RU.HideMore(E)
  if E.reachBounty then E.reachBounty:Hide(); E.reachBounty.hit:Hide() end
end

---------------------------------------------------------------------------
-- The sheet "Bounty on X"
---------------------------------------------------------------------------
-- the own gold not yet promised (whole gold), at most what a bounty may be; a client without the figure: that limit
function RBU.Free(key)
  local G, U = ns.Guild, ns.Util
  local cap = G and G.C and G.C.BOUNTY_GOLD_MAX or 99999
  local copper = U.Num(U.Call(rawget(_G, "GetMoney")))
  if not copper then return cap end
  local sum = 0
  for _, o in ipairs(B().OwnList()) do if o.mine and o.key ~= key then sum = sum + o.g end end
  return math.max(0, math.min(cap, math.floor(copper / 10000) - sum))
end
function RBU.OwnGold(key)
  for _, o in ipairs(B().OwnList()) do if o.mine and o.key == key then return o.g end end
  return nil
end
-- the sentence for a reason of CanPost: what is wrong and what to do
function RBU.Why(why, key)
  local X = ns.Realm.C
  if why == "off" then return L.REACHB_ERR_OFF
  elseif why == "key" then return L.REACHB_ERR_NAME
  elseif why == "me" then return L.REACHB_ERR_ME
  elseif why == "ours" then return L.BU_ERR_OURS
  elseif why == "tier" then return L.REACHB_ONLY_MOST
  elseif why == "lower" then return Fmt(L.REACHB_ERR_LOWER, { gold = Gold(RBU.OwnGold(key) or 0) })
  elseif why == "cap" then return Fmt(L.REACHB_ERR_CAP, { count = X.BOUNTY_OPEN_MAX })
  elseif why == "money" then return RBU.Others(key) and L.REACHB_ERR_MONEY or L.REACHB_ERR_NOGOLD
  elseif why == "debt" then return Fmt(L.REACHB_ERR_DEBT, { days = X.DEBT_BLOCK_DAYS }) end
  return Fmt(L.REACHB_ERR_GOLD, { max = kit().UX.Thousands(math.max(1, RBU.Free(key))) })
end
-- the reasons no amount helps against, and the button that leads to what to do
RBU.STEP = {
  debt = { "DEBT_SHOW", function() local FD = ns.FeudUI; if FD and FD.ShowClaims then FD.ShowClaims() end end },
  cap = { "REACHB_MINE", function()
    local o = B().OwnList()[1]
    RBU.Open(o and ("o\0" .. o.char .. "\0" .. o.key))
  end },
}
RBU.STEP.money = RBU.STEP.cap
-- another own bounty that binds gold?
function RBU.Others(key)
  for _, o in ipairs(B().OwnList()) do if o.mine and o.key ~= key then return true end end
  return false
end
RBU.FIT_PROMISE = { sizes = { 16, 13 }, lines = 4, wrapFirst = true }
RBU.FIT_SMALL = { sizes = { 11, 10 }, lines = 4, wrapFirst = true }
RBU.FIT_UNIT = { sizes = { 13, 11, 10 }, lines = 2 }

local function Typed(R) return tonumber(R.gold:GetText()) end
-- the amount offered while nothing is typed: 50, with a bounty of mine the next quick pick above it; at most what is free
function RBU.Offer(own, max)
  local g = 50
  if own then
    g = own + 1
    for i = #RBU.QUICK, 1, -1 do if RBU.QUICK[i] > own then g = RBU.QUICK[i] end end
  end
  return math.max(1, math.min(g, max))
end
-- digits only, no leading zero, never above the free gold: what cannot be right cannot be typed
function RBU.Clean(text, max)
  if Look.Secret(text) then return "" end
  local t = tostring(text or ""):gsub("%D", ""):gsub("^0+", "")
  local n = tonumber(t)
  if n and n > max then return max > 0 and tostring(max) or "", true end
  return t, false
end
local function BuildPost()
  local k = kit()
  local _, _, RP = k.Frames()
  local R = k.PageLayer(RP)
  RP.reachPost = R
  RBU.post = R
  R.head = k.SheetHead(R, L.ACT_POST_BOUNTY)
  Look.TipIfCut(R, R.head)
  R.body = CreateFrame("Frame", nil, R)     -- everything that goes away when no amount helps
  R.body:SetAllPoints()
  local goldL = k.Label(R.body, L.BU_POST_GOLD)
  goldL:SetPoint("TOPLEFT", 34, -70)
  local frame = CreateFrame("Frame", nil, R.body, "BackdropTemplate")
  frame:SetPoint("TOPLEFT", 34, -86)
  frame:SetSize(132, 36)
  frame:SetBackdrop({ bgFile = Look.TEX.white, edgeFile = Look.TEX.white, edgeSize = 1 })
  frame:SetBackdropColor(C(Look.COLOR.editFill))
  frame:SetBackdropBorderColor(C(Look.INK, 0.6))
  frame:EnableMouse(true)
  local eb = CreateFrame("EditBox", nil, frame)
  eb:SetAutoFocus(false)
  eb:SetMaxLetters(6)
  Look.Font(eb, "hand", 26)
  eb:SetTextColor(C(Look.INK))
  eb:SetPoint("TOPLEFT", 8, -2)
  eb:SetPoint("BOTTOMRIGHT", -8, 2)
  if eb.SetNumeric then eb:SetNumeric(true) end
  if Look.TypingScript then Look.TypingScript(eb) end
  eb:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    if kit().state.panel == "reachpost" then kit().ClosePanel() end
  end)
  eb:SetScript("OnEnterPressed", function(self)
    if not Safe(RBU.DoPost)() then self:HighlightText() end
  end)
  eb:SetScript("OnTextChanged", function(self, user)
    local now = self:GetText()
    local t, over = RBU.Clean(now, R.max or 0)
    if user then R.over = over end
    if t ~= now then self:SetText(t) end
    RBU.FillPost()
  end)
  frame:SetScript("OnMouseDown", function() eb:SetFocus() end)
  R.goldFrame, R.gold = frame, eb
  R.hint = Look.Text(frame, "hand", 26, Look.INK)
  R.hint:SetPoint("LEFT", 9, 0)
  R.hint:SetTextColor(C(Look.INK, Look.TONE.hint))
  R.unit = Look.Text(R.body, "type", 13, Look.INK)
  R.unit:SetPoint("LEFT", frame, "RIGHT", 8, 0)
  R.unit:SetWidth(170)
  R.unit:SetJustifyH("LEFT")
  R.quick = {}
  for i, g in ipairs(RBU.QUICK) do
    local b = k.InkButton(R.body, tostring(g), 52, 20, function()
      if R.quick[i].off then return end
      R.over = nil
      eb:SetText(tostring(g))
      eb:SetFocus()
      RBU.FillPost()
    end)
    b:SetPoint("TOPLEFT", 34 + (i - 1) * 60, -130)
    b.gold = g
    R.quick[i] = b
  end
  -- what I am about to promise, before the button
  R.promise = Look.Text(R.body, "hand", 16, Look.INK)
  R.promise:SetPoint("TOPLEFT", 34, -168)
  R.promise:SetWidth(312)
  R.promise:SetJustifyH("LEFT")
  R.promise:SetSpacing(2)
  R.sees = Look.Text(R.body, "type", 11, Look.INK)
  R.sees:SetTextColor(C(Look.INK, Look.TONE.sub))
  R.sees:SetPoint("TOPLEFT", R.promise, "BOTTOMLEFT", 0, -14)
  R.sees:SetWidth(312)
  R.sees:SetJustifyH("LEFT")
  R.sees:SetSpacing(2)
  R.msg = Look.Text(R, "body", 11, Look.RED_INK)
  R.msg:SetPoint("BOTTOM", 0, 48)
  R.msg:SetWidth(312)
  -- no amount helps: why, and the way to what helps
  R.block = Look.Text(R, "hand", 19, Look.INK)
  R.block:SetPoint("TOP", 0, -130)
  R.block:SetWidth(312)
  R.block:SetSpacing(3)
  R.step = k.InkButton(R, "", 200, 24, function() if R.stepFn then k.ClosePanel(true); R.stepFn() end end)
  R.step:SetPoint("TOP", R.block, "BOTTOM", 0, -18)
  R.go = k.InkButton(R, L.BU_POST_GO, 124, 22, function() RBU.DoPost() end)
  R.take = k.InkButton(R, L.BU_TAKEBACK, 104, 22, function()
    B().Withdraw(R.key)
    k.ClosePanel(true); k.Refresh()
  end)
  R.back = k.InkButton(R, L.BTN_BACK, 84, 22, function() k.ClosePanel(true); k.Refresh() end)
  return R
end

function RBU.FillPost()
  local R = RBU.post
  if not R or not R:IsShown() then return end
  local key, own, g = R.key, RBU.OwnGold(R.key), Typed(R)
  R.max = RBU.Free(key)
  -- what stands in the way whatever the amount is: asked with the smallest one that could be right
  local ok, why = B().CanPost(key, own and own + 1 or 1)
  if not ok and why == "gold" then ok = true end      -- (already at the highest amount)
  R.why = not ok and why or nil
  R.shown = nil
  R.body:SetShown(R.why == nil)
  R.go:SetShown(R.why == nil)
  R.block:SetShown(R.why ~= nil)
  local step = R.why and RBU.STEP[R.why]
  if step and step == RBU.STEP.cap and not RBU.Others(key) then step = nil end
  R.stepFn = step and step[2] or nil
  R.step:SetShown(step ~= nil)
  if step then R.step:SetLabel(L[step[1]]) end
  R.take:SetShown(own ~= nil)
  R.go:ClearAllPoints(); R.take:ClearAllPoints(); R.back:ClearAllPoints()
  if own then
    R.go:SetPoint("BOTTOMLEFT", 22, 12); R.take:SetPoint("BOTTOM", 18, 12); R.back:SetPoint("BOTTOMRIGHT", -22, 12)
  else
    R.go:SetPoint("BOTTOM", -57, 12); R.back:SetPoint("BOTTOM", R.why and 0 or 67, 12)
  end
  if R.why then
    R.block:SetText(RBU.Why(R.why, key))
    R.msg:SetText("")
    return
  end
  local k = kit()
  Look.FitText(R.unit, Fmt(L.REACHB_FREE, { max = k.UX.Thousands(R.max) }), RBU.FIT_UNIT)
  R.hint:SetShown((R.gold:GetText() or "") == "")
  R.hint:SetText(tostring(RBU.Offer(own, R.max)))
  for _, b in ipairs(R.quick) do
    b.off = b.gold > R.max or (own ~= nil and b.gold <= own)
    b:SetAlpha(b.off and 0.35 or 1)
  end
  g = g or RBU.Offer(own, R.max)      -- nothing typed: the amount the page shows is meant
  R.shown = g                         -- (what the button says: DoPost posts this and nothing else)
  local right = g >= 1
  if right then ok, why = B().CanPost(key, g) else ok, why = false, "gold" end
  R.ok = ok
  Look.FitText(R.promise, Fmt(L.REACHB_PROMISE, { gold = Gold(g) }), RBU.FIT_PROMISE)
  R.promise:SetAlpha(right and 1 or 0.5)
  Look.FitText(R.sees, Fmt(L.REACHB_SEEN, { days = ns.Realm.C.BOUNTY_DAYS }), RBU.FIT_SMALL)
  Look.FitText(R.msg, right and not ok and RBU.Why(why, key) or R.over and L.REACHB_MAX or "", RBU.FIT_SMALL)
  R.go:SetLabel(right and Fmt(own and L.BU_POST_CHANGE_GOLD or L.BU_POST_GO_GOLD, { gold = Gold(g) }) or L.BU_POST_GO)
  R.go:SetAlpha(ok and 1 or 0.5)
end

-- gold came or went while the sheet lies open: what is free and what the button offers follow
local money
local function WatchMoney()
  if money then return end
  money = true
  ns:RegisterEvent("PLAYER_MONEY", Safe(function() RBU.FillPost() end))
end

function RBU.OpenPost(key)
  local k = kit()
  local _, _, RP, P = k.Frames()
  if not RP or not RBU.On() then return end
  local R = RP.reachPost or BuildPost()
  WatchMoney()
  k.HideMenu()
  k.ClosePanel(true)
  k.SetPanel("reachpost")
  P:Hide(); RP.empty:Hide()
  R.key, R.over = key, nil
  R:Show()
  local row = ns.Realm.Get(key)
  local e = ns.Store.Get(key)
  Look.FitText(R.head, Fmt(L.BU_POST_HEAD_ON, { name = row and row.name or e and Look.Name(e) or (key:gsub("%-", " ")) }), RBU.FIT_HEAD)
  R.max = RBU.Free(key)
  R.gold:SetText("")
  RBU.FillPost()
  if not R.why then R.gold:SetFocus() end
  return R
end

function RBU.DoPost()
  local R = RBU.post
  if not R or not R:IsShown() then return false end
  local g = R.shown
  RBU.FillPost()
  if R.why or R.shown ~= g then return false end      -- (another amount now: the button says it, the next click means it)
  if g < 1 then R.msg:SetText(RBU.Why("gold", R.key)); return false end
  local ok, why = B().Post(R.key, g)
  if not ok then R.msg:SetText(RBU.Why(why, R.key)); return false end
  if R.gold:HasFocus() then R.gold:ClearFocus() end
  Look.Sound("click")
  local k = kit()
  k.ClosePanel(true)
  k.Refresh()
  return true
end

for _, ev in ipairs({ "REALM_BOUNTY_CHANGED", "REALM_LIST_CHANGED", "REALM_EARNED_CHANGED", "REALM_CLAIM_NEW", "REALM_STATE" }) do
  ns:On(ev, function() RBU.dirty = true end)
end

---------------------------------------------------------------------------
-- Outside the tab
---------------------------------------------------------------------------
-- the number on the tab follows a claim or a record also while another tab is open
local function Number()
  local k = kit()
  if k and k.state.filter ~= "reach" and k.Frames() then k.UX.RequestSeenRefresh() end
end
-- one bundled notice after the login: the bounties of others that this book has not told of yet. What is heard later
-- only stands in the list (a target in sight has the alarm)
function RBU.NewsSpec()
  if not RBU.On() then return nil end
  local N = ns.Notice
  local n, sum, top, new, all = 0, 0, nil, false, {}
  for _, row in ipairs(ns.Realm.List({ bounty = true })) do
    local g = 0
    for _, r in ipairs(B().Rows(row.key)) do
      if not r.own and r.morale ~= "unpaid" then
        g = g + r.g
        if not top or r.g > top.g then top = { g = r.g, name = row.name, by = r.by, key = row.key } end
        if N.IsNew("R", row.key, r.by, r.g) then new = true end
        all[#all + 1] = { row.key, r.by, r.g }
      end
    end
    if g > 0 then n, sum = n + 1, sum + g end
  end
  if n == 0 or not new then return nil end
  return { board = true, many = true, kicker = L.AN_KICKER_BOUNTY, big = Gold(sum), gold = true, key = top.key,
    line = Fmt(L.REACHB_NEWS, { count = n, gold = Gold(sum) }),
    info = Fmt(L.AN_SUM_TOP, { gold = Gold(top.g), target = top.name, name = First(top.by) }),
    open = function() RBU.Open("t\0" .. top.key) end,
    shown = function() for _, x in ipairs(all) do N.Mark("R", x[1], x[2], x[3]) end end }
end
ns:On("READY", function()
  if not RBU.On() then return end
  After(RBU.NEWS_DELAY, Safe(function()
    local N = ns.Notice
    if N and N.Once then N.Once(RBU.NewsSpec) end
  end))
end)

-- day 1 and 3: the chat line of the debts of 1.10.0 under the same switch, never in combat
local held
local function Remind()
  local list = held
  held = nil
  local DU, open = ns.DebtUI, {}
  if not (list and DU and DU.RemindLine) or Look.Setting("debt.remind", true) == false or not RBU.On() then return end
  for _, c in ipairs(list) do if c.state == "open" then open[#open + 1] = c end end
  local line = DU.RemindLine(open)
  if line then Print(line) end
end
ns:On("REALM_REMIND", Safe(function(claims)
  held = held or {}
  for _, c in ipairs(claims) do held[#held + 1] = c end
  if not inCombat() then return Remind() end
  if not RBU.waits then
    RBU.waits = true
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", Safe(function() if held then Remind() end end))
  end
end))

-- a claim on my bounty: the notice "Bounty due" of the debts; without it one chat line
ns:On("REALM_CLAIM_NEW", Safe(function(c)
  local DU = ns.DebtUI
  if DU and DU.OnClaimNew and DU.TakesClaim() then DU.OnClaimNew(c)
  elseif c.state == "open" then
    Print(Fmt(L.CLAIM_LINE, { name = First(c.by), target = c.name, gold = c.g }))
  end
  RU.Changed()
  Number()
end))
-- my kill on a bounty: a slip with the way to the record
ns:On("REALM_EARNED_CHANGED", Safe(function(x, old)
  RU.Changed()
  Number()
  local X = ns.Extras
  if old == nil and X and X.Slip then
    X.Slip(L.BANNER_EARNED, x.name, nil, Fmt(L.EARNED_SLIP_LINE, { gold = Gold(x.g), name = First(x.owner) }), x.key,
      function() RBU.OpenEarned(x) end)
  end
end))
-- the alarm looks for such targets only while there are some (Alert.Watch); a wave of bounties asks once
local watch
local function Watch()
  if watch then return end
  watch = true
  After(2, Safe(function()
    watch = nil
    local A = ns.Alert
    if A and A.Watch then
      A.Watch()
      if A.noGold then wipe(A.noGold) end
    end
  end))
end
ns:On("REALM_BOUNTY_CHANGED", Watch)
ns:On("REALM_STATE", Watch)
