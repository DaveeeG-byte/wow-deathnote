local ADDON, ns = ...

-- 1.9.0 bounty: the tab Bounties (fourth tab, always there). Three views, the word switch at the top right as in Guild
-- & Friends:
--   Posted   every bounty that stands (own, guild, friends), one row per target, most gold first; on the right the
--            target's sheet: the sum large, who posted how much, last seen, and three clear buttons: post or change
--            one, take yours back, into your own book (or: it is in your book, show it). At the top left the button
--            "Post a bounty": a sheet with name and gold, also for a name in no book (it goes into the own book by
--            hand, the rules of /dn add), who will see it, why it is refused.
--   Claims   the claims of 1.7.0, moved here from Unsolved (FeudUI.lua draws them: rows, sheet, buttons)
--   Cashed   the last cashed bounties this book knows (Payday.History): earned, owed, heard; own balance at the bottom
-- The notice "Bounty cashed" (Extras.ShowPayday) and the smaller one for who took part come from here as well.
-- Everything goes through UI.Kit; UI.lua calls in through UX.BU under pcall.

local Look = ns.Look
local L, Fmt = ns.L, ns.F

local BU = {}
ns.BountyUI = BU

BU.view = "posted"           -- "posted" | "claims" | "cashed"
BU.VIEWS = { { "posted", "VIEW_POSTED" }, { "claims", "VIEW_CLAIMS" }, { "cashed", "VIEW_CASHED" } }
BU.sel = nil                 -- Posted: the key of the selected target
BU.csel = nil                -- Cashed: the id of the selected row
BU.NAMES_SHOWN = 4           -- helpers named in a line, then "+n"
BU.POSTERS_SHOWN = 5
BU.UNDO_SECONDS = 8          -- fix B3: "Undo" after "Into my book", as after "Take over"         -- posters on the target's sheet, then "+n"
BU.SHEET_W, BU.BTN_W = 352, 150
BU.POST_X, BU.POST_MIN, BU.POST_MAX = 16, 96, 150   -- the button "Post a bounty" at the top left of the left page

local K
local function kit()
  if not K then K = ns.UI and ns.UI.Kit end
  return K
end
local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end
local function Str(v) return type(v) == "string" and not Look.Secret(v) and v ~= "" and v or nil end
local function Num(v)
  if Look.Secret(v) then return nil end
  v = tonumber(v)
  if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
  return v
end
local function Gold(g)
  local k = kit()
  return (k and k.GF and k.GF.Gold) and k.GF.Gold(g or 0) or Fmt(L.MONEY_GOLD, { count = g or 0 })
end
local function First(s) return Str(s) and Look.First(s) or "?" end
local NONE = {}

-- "Cora, Dora +1": at most BU.NAMES_SHOWN first names
function BU.Names(list, max)
  max = max or BU.NAMES_SHOWN
  local out = {}
  for i = 1, math.min(#list, max) do out[i] = First(list[i]) end
  local s = table.concat(out, ", ")
  if #list > max then s = Fmt(L.NAMES_PLUS, { name = s, count = #list - max }) end
  return s
end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
-- the target behind a key: own book, the guild's or friends' book, the hit list (nil: only a bounty knows him)
local function Info(key)
  local S = ns.Store
  local e = S and S.Get and S.Get(key)
  if e then return e, "own" end
  local g = Look.GCall("Get", key, "all")
  if type(g) == "table" then return g, "guild" end
  local h = Look.GCall("Hunt", key, "all")
  if type(h) == "table" then return h, "hunt" end
  return nil
end
BU.Info = Info
local function NameOf(key, e)
  if e then
    local ok, n = pcall(Look.Name, e)
    if ok and Str(n) then return n end
  end
  -- fix jk03: a placeholder key (first name and the own realm) never shows the realm as a surname
  local n, sur = ns.Util.SplitKey(tostring(key))
  if sur and sur == ns.Util.OwnRealm() then return n end
  return (tostring(key):gsub("%-", " "))
end
local function SeenOf(e)
  local s = e and e.lastSeen
  if type(s) == "table" then return Num(s.t) end
  return Num(s)
end
-- fixer E6 (1.9.0): the ring "Seen" (ns.Seen.Last) for row and sheet alike: time, place, level, class
local function Ring(key)
  local Sn = ns.Seen
  if not (Sn and Sn.Last) then return nil end
  local ok, r = pcall(Sn.Last, key)
  return ok and type(r) == "table" and r or nil
end
BU.Ring = Ring

-- every target with a standing bounty: { buItem = "posted", key, name, class, level, sum, rows, mine, own, seen }
local posted = {}
local function Keys()
  local keys, seen = {}, {}
  local function add(t)
    if type(t) ~= "table" then return end
    for k in pairs(t) do if type(k) == "string" and not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
  end
  local d = ns.Store and ns.Store.DB and ns.Store.DB()
  add(d and d.bounty)
  local G = ns.Guild
  local B = G and G.Bridge
  if B and B.inGuild() then add(B.gctx.bounty) end
  local F = ns.Friends
  if F and F.ctx then add(F.ctx.bounty) end
  return keys
end
function BU.Posted()
  for i = #posted, 1, -1 do posted[i] = nil end
  local X = ns.Bounty
  if not (X and X.Rows) then return posted end
  for _, key in ipairs(Keys()) do
    local rows, sum = X.Rows(key)
    if type(rows) == "table" and #rows > 0 and (tonumber(sum) or 0) > 0 then
      local e = Info(key)
      local ring = Ring(key)
      local mine, own = false, false
      for _, r in ipairs(rows) do
        if r.mine then mine = true end
        if r.own then own = true end
      end
      local seen, rt = SeenOf(e), ring and Num(ring.t)
      if rt and (not seen or rt > seen) then seen = rt end
      posted[#posted + 1] = { buItem = "posted", key = key, name = NameOf(key, e), display = NameOf(key, e),
        class = (e and e.class) or (ring and Str(ring.class)), level = (e and Num(e.level)) or (ring and Num(ring.level)),
        sum = sum, rows = rows, mine = mine, own = own, seen = seen }
    end
  end
  table.sort(posted, function(a, b)
    if a.sum ~= b.sum then return a.sum > b.sum end
    return a.name < b.name
  end)
  return posted
end

-- the number on the tab: standing bounties, one per target (K1)
function BU.Count()
  local n = 0
  local X = ns.Bounty
  if not (X and X.Has) then return 0 end
  for _, key in ipairs(Keys()) do if X.Has(key) then n = n + 1 end end
  return n
end
-- red only while an open claim on an own bounty waits (it asks for a decision)
function BU.OpenClaims()
  local Fe = ns.Feud
  if not (Fe and Fe.OpenClaims) then return 0 end
  local ok, n = pcall(Fe.OpenClaims)
  n = ok and tonumber(n) or 0
  -- 2.0.0 reach bounty: the list of the claims holds those on the bounties in reach too (FeudUI.lua, the same condition;
  -- none while that part is off), so the number counts them as its head does
  if ns.Debt and ns.RealmBounty and ns.RealmBountyUI then
    for _, c in ipairs(ns.RealmBounty.Claims()) do if c.state == "open" then n = n + 1 end end
  end
  return n
end
-- the red number of the tab: a claim in reach stands on the tab "in reach" while that part runs, never on both tabs
function BU.TabClaims()
  local RB = ns.RealmBountyUI
  return math.max(0, BU.OpenClaims() - (RB and RB.Count() or 0))
end
function BU.Urgent() return BU.TabClaims() > 0 end

local cashed = {}
function BU.Cashed()
  for i = #cashed, 1, -1 do cashed[i] = nil end
  local Pd = ns.Payday
  if not (Pd and Pd.History) then return cashed, { n = 0, g = 0, paid = 0 } end
  local rows, bal = Pd.History()
  for _, r in ipairs(rows) do
    local e = Info(r.key)
    r.buItem = "cashed"
    r.id = table.concat({ r.key, tostring(r.by), tostring(r.t) }, "\0")
    r.name = r.name or NameOf(r.key, e)
    r.display = r.name
    r.class = e and e.class
    cashed[#cashed + 1] = r
  end
  BU.balance = bal
  return cashed, bal
end

function BU.Data()
  if BU.view == "claims" then
    local FD = ns.FeudUI
    return FD and FD.OpenData and FD.OpenData() or {}
  end
  if BU.view == "cashed" then return (BU.Cashed()) end
  return BU.Posted()
end

---------------------------------------------------------------------------
-- Rows
---------------------------------------------------------------------------
local STATE_WORD = { sent = "EARNED_SENT", open = "CLAIM_OPEN", paid = "CLAIM_PAID", declined = "CLAIM_DECLINED",
  gone = "EARNED_GONE" }
BU.STATE_WORD = STATE_WORD
-- fixer D8 (1.9.0): the mark of an own row in Cashed is the state of its claim (the question there is "do I have the
-- gold?", or "did I pay?"), in the words of the claims; with several posters the least settled one counts (not answered
-- yet, open, paid, declined, no bounty). "earned" and "yours" stay the fallback.
BU.STATE_ORDER = { "sent", "open", "paid", "declined", "gone" }
-- 2.0.0 face: returns the word and its meaning (Look.Meaning): gold still owed is open, a claim without gold rests
BU.STATE_MEAN = { sent = "open", open = "open", paid = "done", declined = "rest", gone = "rest" }
function BU.StateMark(item)
  local have = {}
  for _, p in ipairs(type(item.parts) == "table" and item.parts or NONE) do
    if (p.side == "earned" or p.side == "owed") and type(p.state) == "string" then have[p.state] = true end
  end
  for _, st in ipairs(BU.STATE_ORDER) do
    if have[st] and STATE_WORD[st] and L[STATE_WORD[st]] then return L[STATE_WORD[st]], BU.STATE_MEAN[st] end
  end
  return nil
end

local function PostersShort(rows)
  if #rows == 0 then return nil end
  local top = rows[1]
  local more = #rows - 1
  if top.mine then return more > 0 and Fmt(L.NAMES_PLUS, { name = L.BU_FROM_YOU, count = more }) or L.BU_FROM_YOU end
  local who = First(top.char)
  if more > 0 then who = Fmt(L.NAMES_PLUS, { name = who, count = more }) end
  return Fmt(L.BU_FROM, { names = who })
end

function BU.BindRow(r, item)
  local k = kit()
  k.SetRowMode(r, "normal")
  k.SetRank(r, nil)
  r.skull:Hide(); r.strike:Hide()
  r.tipFn = nil
  if item.buItem == "posted" then
    local seen = item.seen and Fmt(L.ROW_SEEN, { time = Look.Ago(item.seen) }) or nil
    -- 2.0.0 face: the sum is the price at the right, with the coin; the sub line says who put it up ("yours" when one
    -- of several is yours and the first named is not)
    local who = PostersShort(item.rows)
    if item.mine and item.rows[1] and not item.rows[1].mine then who = Look.Join(who, L.BU_MARK_MINE) end
    k.SetRow(r, item.name, { Look.Join(who, seen), who or "" }, { price = Gold(item.sum) }, "normal")
    r.tipFn = function(it)
      local lines = { it.name }
      for _, x in ipairs(it.rows) do
        lines[#lines + 1] = Look.Join(x.mine and L.BU_YOU or First(x.char), Gold(x.g))
      end
      return lines
    end
  else
    local mark, mean
    if item.mine then
      mark, mean = BU.StateMark(item)
      mark = mark or (item.mine == "earned" and L.BU_MARK_EARNED or L.BU_MARK_OWED)
    elseif item.paid then mark, mean = L.CLAIM_PAID, "done"    -- 1.10.0 debts: the poster's receipt came in
    elseif item.with then mark = L.BU_MARK_WITH end
    local by = item.mine == "earned" and L.BU_ROW_MINE or Fmt(L.BU_ROW_BY, { name = First(item.by) })
    local sub = { Look.Join(by, Gold(item.g), Look.Ago(item.t)), Look.Join(by, Gold(item.g)) }
    k.SetRow(r, item.name, sub, mark, "normal", mean)
  end
  if item.class then k.RowClass(r, item.class) else r.icon:Hide() end
  -- F3: in this tab every row has a bounty: the coin tells nothing here
  r.coin:Hide()
  local selected = (item.buItem == "posted" and BU.sel == item.key) or (item.buItem == "cashed" and BU.csel == item.id)
  r.under:SetShown(selected)
  r.under:SetWidth(k.InkWidth(r.name))
end

function BU.Select(item)
  if type(item) ~= "table" then return end
  if item.buItem == "posted" then BU.sel = item.key
  elseif item.buItem == "cashed" then BU.csel = item.id end
end

function BU.SetView(v)
  if v ~= "posted" and v ~= "claims" and v ~= "cashed" then return end
  local k = kit()
  if not k then return end
  if BU.view == v and k.state.filter == "bounty" then return end
  BU.view = v
  k.state.offset = 0
  k.HideMenu()
  if k.state.panel then k.ClosePanel(true) end
  k.Refresh()
end

---------------------------------------------------------------------------
-- Left page: the view words at the top right, "Post a bounty" at the top left, the own balance at the bottom
---------------------------------------------------------------------------
function BU.Layout(on)
  local k = kit()
  if not k then return end
  local _, LP = k.Frames()
  if not LP then return end
  if not LP.buViews then
    local f = CreateFrame("Frame", nil, LP)
    f:SetSize(220, 22)
    f:SetPoint("TOPRIGHT", -14, -10)
    f.items = {}
    local prev
    for i = #BU.VIEWS, 1, -1 do
      local v = BU.VIEWS[i]
      local b = k.WordTab(f, L[v[2]], 70, function(self) BU.SetView(self.view) end)
      b.view, b.label = v[1], L[v[2]]
      b.text:SetWordWrap(false)
      if prev then b:SetPoint("RIGHT", prev, "LEFT", -8, 0) else b:SetPoint("RIGHT", 0, 0) end
      f.items[i] = b
      prev = b
    end
    LP.buViews = f
    local post = k.InkButton(LP, L.ACT_POST_BOUNTY, BU.POST_MAX, 22, function() BU.OpenPost() end)
    post:SetPoint("TOPLEFT", BU.POST_X, -11)
    LP.buPost = post
    local bal = Look.Text(LP, "body", 11, Look.INK)
    bal:SetPoint("BOTTOMLEFT", 44, 36)
    bal:SetWidth(300)
    bal:SetJustifyH("LEFT")
    bal:SetWordWrap(false)
    LP.buBal = bal
  end
  LP.buViews:SetShown(on)
  LP.buPost:SetShown(on)
  LP.buBal:SetShown(on and BU.view == "cashed")
  if not on then return end
  -- widths from the words (the number of open claims next to "Claims"); the button "Post a bounty" left of them takes
  -- what its word needs (at least BU.POST_MIN, at most BU.POST_MAX); when both do not fit, the view words give way first
  -- down to their own need, then everything is shared in proportion
  local ws, total = {}, 0
  for i, b in ipairs(LP.buViews.items) do
    local n = b.view == "claims" and BU.OpenClaims() or 0
    b.text:SetText(n > 0 and (b.label .. "  " .. n) or b.label)
    ws[i] = math.max(30, k.TextWidth(b.text, 60) + 6)
    total = total + ws[i] + (i > 1 and 8 or 0)
    b:SetOn(b.view == BU.view)
  end
  LP.buPost.text:SetText(L.ACT_POST_BOUNTY)
  local pw = math.max(BU.POST_MIN, math.min(BU.POST_MAX, k.TextWidth(LP.buPost.text, 90) + 20))
  local room = 380 - 14 - BU.POST_X - 10 - pw
  local f = total > room and (room - 8 * (#ws - 1)) / (total - 8 * (#ws - 1)) or 1
  for i, b in ipairs(LP.buViews.items) do
    local w = math.floor(ws[i] * f)
    b:SetSize(w, 20)
    b.text:SetWidth(w - 4)
  end
  LP.buPost:SetWidth(pw)
  LP.buPost:SetLabel(L.ACT_POST_BOUNTY)
  if BU.view == "cashed" then
    local bal = BU.balance or { n = 0, g = 0, paid = 0 }
    -- fixer D8: "1 paid" did not say who paid whom: the payments to you follow as a part of their own, with the gold
    local text = Fmt(L.BU_BALANCE, { count = bal.n or 0, gold = Gold(bal.g or 0) })
    if (tonumber(bal.paid) or 0) > 0 and L.BU_BALANCE_PAID then
      text = Look.Join(text, Fmt(L.BU_BALANCE_PAID, { paid = bal.paid, gold = Gold(bal.paidG or 0) }))
    end
    -- 1.10.0 debts: and what you paid out yourself ("2 paid out, 100g")
    local DU = ns.DebtUI
    if DU and DU.BalancePart then text = Look.Join(text, DU.BalancePart(bal)) end
    Look.FitText(LP.buBal, text, BU.FIT_BAL)
  end
end
BU.FIT_BAL = { sizes = { 11, 10 } }

function BU.EmptyKind()
  local P = kit() and select(4, kit().Frames())
  if P and P.bounty then P.bounty:Hide() end
  if BU.view == "posted" then return "buposted" end
  if BU.view == "cashed" then return "bucashed" end
  return nil
end

---------------------------------------------------------------------------
-- Right page: the sheet of a target (Posted) or of a cashed bounty
---------------------------------------------------------------------------
BU.FIT_HEAD = { sizes = { 26, 22, 19, 16 } }
BU.FIT_NAME = { sizes = { 22, 19, 16 } }
BU.FIT_SUM = { sizes = { 46, 26, 22 }, kind = "type" }
BU.FIT_LINE = { sizes = { 13, 11 } }
-- fix 1.9.0 (F3 follow-up): four lines, the small print of a target in no own book is two sentences in one paragraph
BU.FIT_TINY = { sizes = { 11, 10 }, lines = 4, wrapFirst = true }
BU.FIT_BIG = { sizes = { 19, 16, 13 }, lines = 2, wrapFirst = true }
BU.FIT_WHEN = { sizes = { 11, 10, 9 } }
BU.LINES = 6
local function SheetOf()
  local k = kit()
  local _, _, _, P = k.Frames()
  if not P then return nil end
  if P.bounty then return P.bounty, P end
  local S = CreateFrame("Frame", nil, P)
  S:SetAllPoints()
  S.head = Look.Text(S, "head", 26, Look.INK)
  S.head:SetPoint("TOPLEFT", 24, -16)
  S.head:SetWidth(170)
  S.head:SetJustifyH("LEFT")
  S.head:SetWordWrap(false)
  S.when = Look.Text(S, "type", 11, Look.INK)
  S.when:SetPoint("TOPRIGHT", -24, -28)
  S.when:SetWidth(150)
  S.when:SetJustifyH("RIGHT")
  S.when:SetWordWrap(false)
  S.whenHit = CreateFrame("Frame", nil, S)
  S.whenHit:SetAllPoints(S.when)
  Look.TipIfCut(S.whenHit, S.when)
  local rule = S:CreateTexture(nil, "ARTWORK")
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", 24, -52)
  rule:SetPoint("TOPRIGHT", -24, -52)
  rule:SetColorTexture(Look.INK[1], Look.INK[2], Look.INK[3], 0.7)
  S.name = Look.Text(S, "hand", 22, Look.INK)
  S.name:SetPoint("TOPLEFT", 24, -64)
  S.name:SetWidth(304)
  S.name:SetJustifyH("LEFT")
  S.name:SetWordWrap(false)
  S.nameHit = CreateFrame("Frame", nil, S)
  S.nameHit:SetAllPoints(S.name)
  Look.TipIfCut(S.nameHit, S.name)
  S.who = Look.Text(S, "type", 11, Look.INK)
  S.who:SetTextColor(C(Look.INK, Look.TONE.sub))
  S.who:SetPoint("TOPLEFT", S.name, "BOTTOMLEFT", 0, -4)
  S.who:SetWidth(304)
  S.who:SetJustifyH("LEFT")
  S.who:SetWordWrap(false)
  S.sum = Look.Text(S, "type", 46, (Look.Meaning("gold")))   -- the type font: the sum reads right in every script (not a 3 for з)
  -- F3: last seen ("Last seen: 8 min ago · Stranglethorn Vale") under level and class
  S.seen = Look.Text(S, "type", 11, Look.INK)
  S.seen:SetTextColor(C(Look.INK, Look.TONE.sub))
  S.seen:SetPoint("TOPLEFT", S.who, "BOTTOMLEFT", 0, -3)
  S.seen:SetWidth(304)
  S.seen:SetJustifyH("LEFT")
  S.seen:SetWordWrap(false)
  S.seenHit = CreateFrame("Frame", nil, S)
  S.seenHit:SetAllPoints(S.seen)
  Look.TipIfCut(S.seenHit, S.seen)
  S.sum:SetPoint("TOPLEFT", S.seen, "BOTTOMLEFT", 0, -6)
  S.sum:SetWidth(304)
  S.sum:SetJustifyH("LEFT")
  S.sum:SetWordWrap(false)
  S.coin = S:CreateTexture(nil, "ARTWORK")   -- 2.0.0 face: the coin right of the sum
  S.coin:SetSize(26, 26)
  S.coin:Hide()
  S.lines = {}
  for i = 1, BU.LINES do
    local l = Look.Text(S, "type", 13, Look.INK)
    l:SetPoint("TOPLEFT", i == 1 and S.sum or S.lines[i - 1], "BOTTOMLEFT", 0, i == 1 and -8 or -3)
    l:SetWidth(304)
    l:SetJustifyH("LEFT")
    l:SetWordWrap(false)
    l.hit = CreateFrame("Frame", nil, S)
    l.hit:SetAllPoints(l)
    Look.TipIfCut(l.hit, l)
    S.lines[i] = l
  end
  S.tiny = Look.Text(S, "type", 11, Look.INK)
  S.tiny:SetTextColor(C(Look.INK, Look.TONE.sub))
  S.tiny:SetPoint("BOTTOMLEFT", 24, 106)
  S.tiny:SetWidth(304)
  S.tiny:SetJustifyH("LEFT")
  S.tiny:SetSpacing(2)
  -- F3: the buttons are equally wide and stand in one column (laid out from the bottom in Page)
  S.bA = k.InkButton(S, "", BU.BTN_W * 2 + 8, 24, nil)
  S.bB = k.InkButton(S, "", BU.BTN_W * 2 + 8, 24, nil)
  S.bC = k.InkButton(S, "", BU.BTN_W * 2 + 8, 24, nil)
  S:Hide()
  P.bounty = S
  return S, P
end
BU.Sheet = SheetOf

local function SetButton(b, text, fn)
  if not text then b:Hide(); b.fn = nil; return end
  b:SetLabel(text)
  b.fn = function() Look.Sound("click"); fn() end
  b:Show()
end

-- head, when, name, who, sum, lines, tiny; buttons { text, fn } A, B, C (C: the wide one above)
local function Page(o)
  local k = kit()
  local _, _, RP = k.Frames()
  local S, P = SheetOf()
  if not S then return end
  RP.empty:Hide()
  P.enemy:Hide(); P.death:Hide()
  if P.record then P.record:Hide() end
  if P.feud then P.feud:Hide() end
  P.pin:Hide()
  if P.dnPin then P.dnPin:Hide() end
  P.card:Show()
  Look.FitText(S.head, o.head or "", BU.FIT_HEAD)
  Look.FitText(S.when, o.when or "", BU.FIT_WHEN)
  Look.FitText(S.name, o.name or "", BU.FIT_NAME)
  S.who:SetText(o.who or "")
  Look.FitText(S.seen, o.seen or "", BU.FIT_WHEN)
  Look.FitText(S.sum, o.sum or "", o.sumFit or BU.FIT_SUM)
  local sw = math.ceil(k.TextWidth(S.sum, 120))
  if o.sum and o.sum ~= "" and sw + 36 <= S.sum:GetWidth() and Look.Sign(S.coin, "gold") then
    S.coin:ClearAllPoints()
    S.coin:SetPoint("LEFT", S.sum, "LEFT", sw + 8, 0)
  else
    S.coin:Hide()
  end
  for i, l in ipairs(S.lines) do
    local s = o.lines and o.lines[i]
    Look.FitText(l, s or "", BU.FIT_LINE)
    l:SetShown(s ~= nil)
    l.hit:SetShown(s ~= nil)
  end
  Look.FitText(S.tiny, o.tiny or "", BU.FIT_TINY)
  SetButton(S.bA, o.a and o.a[1], o.a and o.a[2])
  SetButton(S.bB, o.b and o.b[1], o.b and o.b[2])
  SetButton(S.bC, o.c and o.c[1], o.c and o.c[2])
  local y = 10
  for _, b in ipairs({ S.bB, S.bA, S.bC }) do
    b:ClearAllPoints()
    if b:IsShown() then b:SetPoint("BOTTOMLEFT", 20, y); y = y + 30 end
  end
  P:Show()
  S:Show()
end

-- may a bounty be posted on this target at all? (not on an own char, a guildmate or friend with the book)
local function Ours(key)
  local G = ns.Guild
  local P = G and G.Proto
  if not (P and P.ValidKey and G.WhoIs) then return false end
  local n, s = P.ValidKey(key)
  return n ~= nil and G.WhoIs(n, s) ~= nil
end

function BU.PostedPage(item)
  local k = kit()
  local e, src = Info(item.key)
  local lines = {}
  for i, x in ipairs(item.rows) do
    if i > BU.POSTERS_SHOWN then
      lines[#lines] = Fmt(L.NAMES_PLUS, { name = lines[#lines], count = #item.rows - BU.POSTERS_SHOWN + 1 })
      break
    end
    lines[#lines + 1] = Fmt(L.BU_POSTER_LINE, { name = x.mine and L.BU_YOU or First(x.char), gold = Gold(x.g) })
    -- 1.10.0 debts: the poster's paying habits, small, only with a history ("pays reliably: 4 paid out")
    local DU = ns.DebtUI
    local m = not x.mine and DU and DU.MoraleShort and DU.MoraleShort(x.char) or nil
    if m then lines[#lines] = Look.Join(lines[#lines], m) end
  end
  -- fixer E6: level and class from the book, else from the ring "Seen"; "unknown" only when no source has them
  local ring = Ring(item.key)
  local lvl = (e and Num(e.level)) or (ring and (ring.skull and "??" or Num(ring.level))) or nil
  local cls = (e and e.class and k.ClassName(e)) or (ring and Str(ring.class) and k.ClassName(ring)) or nil
  local who = (lvl or cls) and Look.Join(lvl and Fmt(L.POSTER_LEVEL, { level = lvl }) or nil, cls) or (not e and L.BU_NO_BOOK or nil)
  if who == "" then who = nil end
  -- F3: last seen: the reader of package 2 (ns.Seen.Last) when there is one, else the book's own "last seen"
  local st, sz
  if ring then st, sz = Num(ring.t), Str(ring.zone) end
  if not st and e and type(e.lastSeen) == "table" then st, sz = Num(e.lastSeen.t), Str(e.lastSeen.zone) end
  if not st then st = item.seen end
  local seen = st and (sz and Fmt(L.BU_SEEN_LINE, { time = Look.Ago(st), zone = sz })
    or Fmt(L.BU_SEEN_LINE_NOZONE, { time = Look.Ago(st) })) or nil
  local own = ns.Bounty and ns.Bounty.Own and ns.Bounty.Own(item.key)
  local a, b, c
  -- fix jk07: never on a pardoned one (the sheet would refuse any amount); "Take yours back" stays
  if not Ours(item.key) and not (e and src == "own" and e.status == "pardoned") then
    a = { own and L.BU_CHANGE or L.ACT_POST_BOUNTY, function() BU.OpenPost(item.key) end }
  end
  if own then
    b = { L.BU_TAKEBACK, function()
      local G = ns.Guild
      local ok, why = G.SetBounty(item.key, 0)
      if ns.Util and ns.Util.BountyReport then ns.Util.BountyReport(item.name, 0, ok, why) end
      k.Refresh()
    end }
  end
  local undo = src == "own" and BU.UndoAct(item.key)
  if undo then
    c = undo
  elseif src == "own" then
    c = { L.ACT_OPEN_OWN, function()   -- fixer D7: one word for one thing (Wanted, guild)
      if ns.UI and ns.UI.ShowEnemy then ns.UI.ShowEnemy(item.key) end end }
  elseif not Ours(item.key) then
    c = { L.ACT_TO_OWN_BOOK, function() BU.ToOwnBook(item.key) end }
  end
  Page({ head = L.POSTER_BOUNTY, when = "",
    name = item.name, who = who, seen = seen, sum = Gold(item.sum), lines = lines,
    tiny = L.BU_NOTE_PAYS .. ((src == "own") and "" or (" " .. L.BU_NOTE_ALARM)), a = a, b = b, c = c })
end

local SIDE_WORD = { earned = "BU_SIDE_EARNED", owed = "BU_SIDE_OWED" }
function BU.CashedPage(item)
  local lines = {}
  lines[#lines + 1] = Fmt(L.BU_TARGET, { name = item.name })
  for _, p in ipairs(item.parts) do
    local st = p.state and STATE_WORD[p.state] and L[STATE_WORD[p.state]] or nil
    local owner = (p.side == "owed") and L.BU_YOU or First(p.owner)
    if p.side == "heard" and (p.n or 1) > 1 then owner = Fmt(L.NAMES_PLUS, { name = owner, count = p.n - 1 }) end
    lines[#lines + 1] = Look.Join(Fmt(L.BU_POSTER_LINE, { name = owner, gold = Gold(p.g) }), st)
    if #lines >= BU.LINES - 1 then break end
  end
  if #item.helpers > 0 then lines[#lines + 1] = Fmt(L.BU_WITH, { names = BU.Names(item.helpers) }) end
  local tiny
  if item.mine == "earned" then tiny = L.BU_NOTE_EARNED
  elseif item.mine == "owed" then tiny = L.BU_NOTE_OWED
  elseif item.with then tiny = L.BU_NOTE_WITH
  else tiny = L.BU_NOTE_HEARD end
  local a
  if item.mine then a = { L.VIEW_CLAIMS, function() BU.SetView("claims") end } end
  -- fix 1.9.0 (jk25, F2): an own kill not yet announced keeps the button "Announce in guild chat" here (a line planned
  -- but lost by a reload is never sent by itself; the click is the sure way)
  local b
  local Pd = ns.Payday
  if item.mine == "earned" and Pd and Pd.Said and Pd.Kill and Pd.Say and not Pd.Said(item.key, item.t) and Look.HasGuild() then
    local Cl = ns.Claim
    local rec
    for _, x in ipairs(Cl and Cl.Earned and Cl.Earned() or NONE) do
      if type(x) == "table" and x.key == item.key and Num(x.t) and math.abs(x.t - item.t) < 120 then rec = x; break end
    end
    if rec then
      b = { L.ACT_PAYDAY_SAY, function()
        local k = Pd.Kill(rec)
        if not k then return end
        local ok, why = Pd.Say(k, "click")
        if not ok and ns.Util and ns.Util.Print then ns.Util.Print(L[BU.SAY_WHY[why] or "BU_SAY_FAILED"] or L.BU_SAY_FAILED) end
        local kk = kit()
        if kk then kk.Refresh() end
      end }
    end
  end
  local by = item.mine == "earned" and L.BU_YOU or First(item.by)
  Page({ head = L.VIEW_CASHED, when = Look.When(item.t), name = Fmt(L.BU_CASHED_BY, { name = by }),
    who = "", sum = Gold(item.g), lines = lines, tiny = tiny, a = a, b = b })
end

function BU.ShowRight()
  local k = kit()
  if not k or k.state.filter ~= "bounty" or BU.view == "claims" then return nil end
  local data = k.Data()
  if #data == 0 then return nil end
  if BU.view == "posted" then
    local item
    for _, x in ipairs(data) do if x.key == BU.sel then item = x; break end end
    if not item then item = data[1]; BU.sel = item.key; k.BindRows() end
    BU.PostedPage(item)
    return true
  end
  local item
  for _, x in ipairs(data) do if x.id == BU.csel then item = x; break end end
  if not item then item = data[1]; BU.csel = item.id; k.BindRows() end
  BU.CashedPage(item)
  return true
end

---------------------------------------------------------------------------
-- Into the own book (K3): taking over from the guild or friends' book (the existing way, Guild.Adopt), else a name
-- known only by a bounty is written in by hand (Store.AddManual, the rules of /dn add). Then the alarm knows him.
---------------------------------------------------------------------------
-- { word, function } while "Undo" is offered for this entry, else nil (2.0.0: the poster of the tab in reach too)
function BU.UndoAct(key)
  local u = BU.undo
  if not (u and u.key == key and GetTime() - u.at < BU.UNDO_SECONDS) then return nil end
  return { L.ACT_UNDO, function()
    if GetTime() - u.at < 0.5 then return end      -- the second click of a double click
    BU.undo = nil
    local S = ns.Store
    local x = S and S.Get(u.key)
    if x and (tonumber(x.kills) or 0) == 0 and #(x.deaths or NONE) == 0 then S.Remove(u.key) end
    kit().Refresh()
  end }
end
function BU.ToOwnBook(key)
  local S = ns.Store
  if not (S and S.Get) or type(key) ~= "string" then return nil end
  if S.Get(key) then return key end
  local k = Look.GCall("Adopt", key, {})
  if type(k) ~= "string" or not S.Get(k) then
    local n, s = ns.Util.SplitKey(key)
    local e = Info(key)
    -- fix jk03: the realm part of a placeholder key is no surname (the rule of Guild.Adopt)
    if s == ns.Util.OwnRealm() then s = nil end
    local surname = e and e.surname or s
    k = S.AddManual(n, surname)
  end
  if type(k) == "string" and S.Get(k) and ns.Util and ns.Util.Print then
    ns.Util.Print(Fmt(L.CHAT_ADDED, { name = ns.Util.Display(S.Get(k)) }))
    -- fix B3: "Undo" for a few seconds, as after "Take over" (struck only while the entry got nothing of its own)
    local u = { key = k, at = GetTime() }
    BU.undo = u
    local A = _G.C_Timer and _G.C_Timer.After
    if A then A(BU.UNDO_SECONDS, function() if BU.undo == u then BU.undo = nil; local kk = kit(); if kk then kk.Refresh() end end end) end
  end
  local kk = kit()
  if kk then kk.Refresh() end
  return k
end

---------------------------------------------------------------------------
-- The sheet "Post a bounty" (K4): name, gold, who will see it, why it is refused
---------------------------------------------------------------------------
BU.post = nil       -- { name, gold, key, msg }
local function Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- the name of the hostile player in the target, or nil
function BU.TargetName()
  local U = ns.Util
  local function G(n) return rawget(_G, n) end
  local isP = U.Call(G("UnitIsPlayer"), "target")
  if Look.Secret(isP) or isP ~= true then return nil end
  local enemy = U.Call(G("UnitIsEnemy"), "player", "target")
  if Look.Secret(enemy) or enemy ~= true then return nil end
  local n, s = U.Call(G("UnitName"), "target")
  if Look.Secret(n) or Look.Secret(s) or not Str(n) then return nil end
  return Str(s) and (n .. " " .. s) or n
end

-- who will see a bounty: holders of the book in the guild (heard lately, not me) and friends who answered
function BU.Audience()
  local g, f = 0, 0
  local GL = ns.GuildLog
  -- fix jk01: only who will really get it: guild holders while the book sends to the guild (sharing on, bound list),
  -- friends who answered (Friends.Peers is empty while sharing with friends is off)
  local G = ns.Guild
  local B = G and G.Bridge
  local toGuild = B and B.canSendGuild and B.canSendGuild() and B.guildList and B.guildList() ~= nil
  if toGuild and GL and GL.Holders then
    local ok, list = pcall(GL.Holders)
    if ok and type(list) == "table" then for _, h in ipairs(list) do if not h.me then g = g + 1 end end end
  end
  local F = ns.Friends
  if F and F.Peers then
    local ok, list = pcall(F.Peers)
    if ok and type(list) == "table" then f = #list end
  end
  return g, f
end
function BU.AudienceLine()
  local g, f = BU.Audience()
  if g == 0 and f == 0 then return L.BU_SEES_NONE end
  if f == 0 then return Fmt(L.BU_SEES_GUILD, { guild = g }) end
  if g == 0 then return Fmt(L.BU_SEES_FRIENDS, { friends = f }) end
  return Fmt(L.BU_SEES_BOTH, { guild = g, friends = f })
end

-- checks a name and an amount; returns key (nil when it is new), name, gold or nil, the reason's sentence
function BU.Check(name, goldText)
  local U, G, S = ns.Util, ns.Guild, ns.Store
  name = Trim(name)
  if name == "" then return nil, nil, nil, L.BU_ERR_NAME end
  if name:find("%d") then return nil, nil, nil, L.BU_ERR_NAME end
  local g = tostring(goldText or ""):match("^%s*(%d+)%s*$")
  local gold = g and #g <= 6 and tonumber(g) or nil
  if not gold or gold < 1 or gold > (G.C and G.C.BOUNTY_GOLD_MAX or 99999) then
    return nil, name, nil, L.BU_ERR_GOLD
  end
  local key = G.FindTarget and G.FindTarget(name)
  local inBook = key and ((S.Get(key)) or G.Get(key, "all") or G.Hunt(key, "all") or (G.HasBounty and G.HasBounty(key)))
  if not inBook then key = nil end
  local probe = key or U.KeyFor(name)
  if not probe then return nil, name, gold, L.BU_ERR_NAME end
  local n, s = G.Proto.ValidKey(probe)
  if not n then return nil, name, gold, L.BU_ERR_NAME end
  local who = G.WhoIs and G.WhoIs(n, s)
  if who == "self" then return nil, name, gold, L.BU_ERR_SELF end
  if who then return nil, name, gold, L.BU_ERR_OURS end
  local e = key and S.Get(key)
  if e and e.status == "pardoned" then return nil, name, gold, L.BU_ERR_PARDONED end
  local own = key and G.OwnBounty and G.OwnBounty(key)
  if not own then
    local X = ns.Bounty
    local list = X and X.OwnList and X.OwnList() or NONE
    if #list >= (G.C and G.C.BOUNTY_PER_SENDER or 20) then
      return nil, name, gold, Fmt(L.BU_ERR_CAP, { count = G.C and G.C.BOUNTY_PER_SENDER or 20 })
    end
  end
  return key or false, name, gold, nil
end

-- 1.10.0 input: the sheet made clearer. A preset target stands in the head ("Bounty on Grimm Bart"); the gold field is
-- large, framed, focused, shows a pale "50" while empty and takes digits only; below it quick picks 10 · 50 · 100 · 500;
-- the button says what happens ("Post 50g", "Change to 50g"); with an own bounty "Take yours back" is a button of its
-- own (0 or an empty field still take it back). Enter posts, Esc leaves the field, a second Esc the sheet.
BU.QUICK = { 10, 50, 100, 500 }
BU.GOLD_HINT = "50"
BU.FIT_POST_HEAD = { sizes = { 26, 22, 19, 16 } }
BU.FIT_POST_BTN = { sizes = { 10, 9 } }
-- only the digits of a text (the field takes no other key; a pasted "50g" keeps its 50)
function BU.Digits(t)
  t = tostring(t or "")
  if Look.Secret(t) then return "" end
  return (t:gsub("%D", ""))
end
local function BuildPost()
  local k = kit()
  local _, _, RP = k.Frames()
  local R = k.PageLayer(RP)
  RP.bountyPost = R
  R.head = k.SheetHead(R, L.ACT_POST_BOUNTY)
  local nameL = k.Label(R, L.BU_POST_NAME)
  nameL:SetPoint("TOPLEFT", 34, -70)
  local function Box(parent, maxLetters, size)
    local eb = CreateFrame("EditBox", nil, parent)
    eb:SetHeight(20)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(maxLetters)
    Look.Font(eb, "hand", size or 16)
    eb:SetTextColor(C(Look.INK))
    -- 1.10.0 input (fix N2): the sheet is a short dialog: Esc in its field closes it in one step, the book stays
    eb:SetScript("OnEscapePressed", function(self)
      self:ClearFocus()
      local kk = kit()
      if kk and kk.state.panel == "bounty" then kk.ClosePanel() end
    end)
    -- 1.10.0 input (hunt O1): check first; refused, the field keeps the keyboard (text marked) and the reason stands
    -- in red; only a posted bounty closes the sheet (that hides the field and so frees the keyboard)
    eb:SetScript("OnEnterPressed", function(self)
      -- (hunt JN4) Enter in the name with the gold still empty goes on to the gold, like Tab, without a red line
      if self == R.name and Trim(R.gold:GetText()) == "" then
        R.msg:SetText("")
        R.gold:SetFocus()
        return
      end
      local ok, done = pcall(BU.DoPost)
      if ok and done then
        if self:HasFocus() then self:ClearFocus() end
      else
        if not ok and ns.ReportError then ns.ReportError(done) end
        self:HighlightText()
      end
    end)
    eb:SetScript("OnTextChanged", function() BU.FillPost(true) end)
    if Look.TypingScript then Look.TypingScript(eb) end
    return eb
  end
  R.name = Box(R, 60)
  R.name:SetPoint("TOPLEFT", 34, -86)
  R.name:SetPoint("TOPRIGHT", R, "TOPRIGHT", -34, -86)
  local ul = R.name:CreateTexture(nil, "BACKGROUND")
  ul:SetColorTexture(C(Look.INK, 0.35))
  ul:SetHeight(1)
  ul:SetPoint("BOTTOMLEFT", 0, 1); ul:SetPoint("BOTTOMRIGHT", 0, 1)
  R.name:SetScript("OnTabPressed", function() R.gold:SetFocus() end)
  local goldL = k.Label(R, L.BU_POST_GOLD)
  goldL:SetPoint("TOPLEFT", 34, -120)
  -- the gold field: a framed box (the fill of the text box of Back up the book), large hand, a pale hint while empty
  local frame = CreateFrame("Frame", nil, R, "BackdropTemplate")
  frame:SetPoint("TOPLEFT", 34, -136)
  frame:SetSize(132, 36)
  frame:SetBackdrop({ bgFile = Look.TEX.white, edgeFile = Look.TEX.white, edgeSize = 1 })
  frame:SetBackdropColor(C(Look.COLOR.editFill))
  frame:SetBackdropBorderColor(C(Look.INK, 0.6))
  frame:EnableMouse(true)
  R.goldFrame = frame
  R.gold = Box(frame, 6, 26)
  R.gold:SetPoint("TOPLEFT", 8, -2)
  R.gold:SetPoint("BOTTOMRIGHT", -8, 2)
  if R.gold.SetNumeric then R.gold:SetNumeric(true) end   -- ForeverRecipes/Filters/RecipeFilters.lua:390
  frame:SetScript("OnMouseDown", function() R.gold:SetFocus() end)
  R.gold:SetScript("OnTabPressed", function() R.name:SetFocus() end)
  R.gold:SetScript("OnTextChanged", function(self, user)
    -- digits only: anything else typed or pasted is not taken (no error line for it)
    local t = self:GetText() or ""
    if user and not Look.Secret(t) and t:find("%D") then self:SetText(BU.Digits(t)); return end
    BU.FillPost(true)
  end)
  R.hint = Look.Text(frame, "hand", 26, Look.INK)
  R.hint:SetPoint("LEFT", 9, 0)
  R.hint:SetTextColor(C(Look.INK, Look.TONE.hint))
  R.hint:SetText(BU.GOLD_HINT)
  R.unit = Look.Text(R, "type", 13, Look.INK)
  R.unit:SetPoint("LEFT", frame, "RIGHT", 8, 0)
  R.unit:SetWidth(170)
  R.unit:SetJustifyH("LEFT")
  R.unit:SetText(L.BU_POST_UNIT)
  -- quick picks: fill the field, the focus stays in it
  R.quick = {}
  for i, g in ipairs(BU.QUICK) do
    local b = k.InkButton(R, tostring(g), 52, 20, function()
      R.gold:SetText(tostring(g))
      R.gold:SetFocus()
      BU.FillPost(true)
    end)
    b:SetPoint("TOPLEFT", 34 + (i - 1) * 60, -180)
    b.gold = g
    R.quick[i] = b
  end
  R.sees = Look.Text(R, "type", 13, Look.INK)
  R.sees:SetPoint("TOPLEFT", 34, -214)
  R.sees:SetWidth(312)
  R.sees:SetJustifyH("LEFT")
  R.new = Look.Text(R, "type", 11, Look.INK)
  R.new:SetTextColor(C(Look.INK, Look.TONE.hint))
  R.new:SetPoint("TOPLEFT", R.sees, "BOTTOMLEFT", 0, -10)
  R.new:SetWidth(312)
  R.new:SetJustifyH("LEFT")
  R.note = Look.Text(R, "type", 11, Look.INK)
  R.note:SetTextColor(C(Look.INK, Look.TONE.hint))
  R.note:SetPoint("TOPLEFT", R.new, "BOTTOMLEFT", 0, -10)
  R.note:SetWidth(312)
  R.note:SetJustifyH("LEFT")
  R.msg = Look.Text(R, "body", 11, Look.RED_INK)
  R.msg:SetPoint("BOTTOM", 0, 44)
  R.msg:SetWidth(330)
  R.msg:SetMaxLines(2)
  R.go = k.InkButton(R, L.BU_POST_GO, 124, 22, function() BU.DoPost() end)
  R.take = k.InkButton(R, L.BU_TAKEBACK, 104, 22, function() BU.TakeBack() end)
  R.back = k.InkButton(R, L.BTN_BACK, 84, 22, function() k.ClosePanel() end)
  return R
end
BU.FIT_POST_LINE = { sizes = { 13, 11 }, lines = 2, wrapFirst = true }
BU.FIT_POST_SMALL = { sizes = { 11, 10 }, lines = 3, wrapFirst = true }

-- the buttons at the foot: "Post 50g" | "Change to 50g" (follows the field), "Take yours back" only with an own bounty
function BU.PostButtons(R, own)
  local g = tonumber(BU.Digits(R.gold:GetText()))
  local label
  if g and g > 0 and L.BU_POST_GO_GOLD then
    label = Fmt(own and L.BU_POST_CHANGE_GOLD or L.BU_POST_GO_GOLD, { gold = Gold(g) })
  else
    label = L.BU_POST_GO
  end
  R.go:SetLabel(label)
  R.take:SetShown(own and true or false)
  R.go:ClearAllPoints(); R.take:ClearAllPoints(); R.back:ClearAllPoints()
  if own then
    R.go:SetPoint("BOTTOMLEFT", 22, 12)
    R.take:SetPoint("BOTTOM", 18, 12)
    R.back:SetPoint("BOTTOMRIGHT", -22, 12)
  else
    R.go:SetPoint("BOTTOM", -57, 12)
    R.back:SetPoint("BOTTOM", 67, 12)
  end
end

-- the own bounty on the name in the field (or nil)
function BU.PostOwn(R)
  local name = Trim(R.name:GetText())
  if name == "" then return nil end
  local G = ns.Guild
  local key = G and G.FindTarget and G.FindTarget(name)
  local own = key and G.OwnBounty and G.OwnBounty(key)
  return own and key or nil, own
end

-- live: called while typing (only the hint lines change, the red line goes)
function BU.FillPost(live)
  local k = kit()
  local _, _, RP = k.Frames()
  local R = RP and RP.bountyPost
  if not R or not R:IsShown() then return end
  Look.FitText(R.sees, BU.AudienceLine(), BU.FIT_POST_LINE)
  Look.FitText(R.note, L.BU_NOTE_PAYS, BU.FIT_POST_SMALL)
  local name = Trim(R.name:GetText())
  local key
  if name ~= "" then key = BU.Check(name, "1") end
  -- fix jk02: a name without a surname: the book adds the surname at the next sighting (the bounty follows the entry)
  local half = name ~= "" and not name:find("[%s%-]")
  if key == false then
    local txt = Fmt(L.BU_POST_NEW, { name = name })
    if half then txt = txt .. " " .. L.BU_POST_HALF end
    Look.FitText(R.new, txt, BU.FIT_POST_SMALL)
  elseif half and key then
    local e = ns.Store and ns.Store.Get and ns.Store.Get(key)
    if e and not e.surname then Look.FitText(R.new, L.BU_POST_HALF, BU.FIT_POST_SMALL) else R.new:SetText("") end
  else
    R.new:SetText("")
  end
  local gt = R.gold:GetText() or ""
  R.hint:SetShown(gt == "")
  BU.PostButtons(R, BU.PostOwn(R) ~= nil)
  if live then R.msg:SetText("") end
end

function BU.OpenPost(key)
  local k = kit()
  if not k then return end
  local _, _, RP, P = k.Frames()
  if not RP then return end
  local R = RP.bountyPost or BuildPost()
  k.HideMenu()
  k.ClosePanel(true)
  k.SetPanel("bounty")
  P:Hide(); RP.empty:Hide()
  local name, gold = "", ""
  if type(key) == "string" then
    local e = Info(key)
    name = NameOf(key, e)
    local own = ns.Bounty and ns.Bounty.Own and ns.Bounty.Own(key)
    if own then gold = tostring(own) end
  else
    name = BU.TargetName() or ""
  end
  R:Show()
  -- 1.10.0 input: a preset target is the head ("Bounty on Grimm Bart"); without one the head says what the sheet is
  if name ~= "" and L.BU_POST_HEAD_ON then
    Look.FitText(R.head, Fmt(L.BU_POST_HEAD_ON, { name = name }), BU.FIT_POST_HEAD)
  else
    Look.FitText(R.head, L.ACT_POST_BOUNTY, BU.FIT_POST_HEAD)
  end
  R.name:SetText(name)
  R.gold:SetText(gold)
  R.msg:SetText("")
  BU.FillPost()
  if name == "" then R.name:SetFocus() else R.gold:SetFocus(); R.gold:HighlightText() end
end

-- 1.10.0 input: the sheet for a name typed somewhere (/dn bounty <name>, the key binding without a target): the book
-- opens on the tab Bounties with the sheet, the name in its field, the focus in the gold
function BU.OpenFor(key, name, later)
  local UIm = ns.UI
  if UIm and UIm.Open then UIm.Open() end
  local k = kit()
  if not k then return end
  if k.state.filter ~= "bounty" and UIm and UIm.SetFilter then UIm.SetFilter("bounty") end
  BU.OpenPost(key)
  local _, _, RP = k.Frames()
  local R = RP and RP.bountyPost
  if R and not key and type(name) == "string" and name ~= "" then
    R.name:SetText(name)
    Look.FitText(R.head, Fmt(L.BU_POST_HEAD_ON, { name = name }), BU.FIT_POST_HEAD)
    BU.FillPost()
    R.gold:SetFocus()
  end
  -- (key binding) the key that opened the sheet must not land as a letter in the field: the focus one frame later
  if R and later then
    local box = (R.name:HasFocus() and R.name) or (R.gold:HasFocus() and R.gold) or nil
    if box then
      box:ClearFocus()
      local T = C_Timer
      if T and T.After then
        T.After(0, function() if R:IsShown() and not (R.name:HasFocus() or R.gold:HasFocus()) then box:SetFocus() end end)
      else
        box:SetFocus()
      end
    end
  end
  return R
end

-- the own bounty taken back with its own button (the same way as 0 in the field)
function BU.TakeBack()
  local k = kit()
  local _, _, RP = k.Frames()
  local R = RP and RP.bountyPost
  if not R then return end
  R.gold:SetText("")
  return BU.DoPost()
end

function BU.DoPost()
  local k = kit()
  local _, _, RP = k.Frames()
  local R = RP and RP.bountyPost
  if not R then return end
  BU.FillPost()
  -- fix jk06: 0 or nothing takes an own bounty back (as on the poster and with /dn bounty); without one it says why
  local gt = Trim(R.gold:GetText())
  if gt == "" or gt:match("^0+$") then
    local G = ns.Guild
    local k0 = Trim(R.name:GetText()) ~= "" and G.FindTarget and G.FindTarget(Trim(R.name:GetText())) or nil
    if not (k0 and G.OwnBounty and G.OwnBounty(k0)) then R.msg:SetText(L.BU_ERR_ZERO); return false end
    local ok0, res0 = G.SetBounty(k0, 0)
    if ns.Util and ns.Util.BountyReport then ns.Util.BountyReport(NameOf(k0, Info(k0)), 0, ok0, res0) end
    if not ok0 then R.msg:SetText(L.BU_ERR_ZERO); return false end
    BU.sel = k0
    k.ClosePanel(true)
    k.Refresh()
    return true
  end
  local key, name, gold, why = BU.Check(R.name:GetText(), R.gold:GetText())
  if why then R.msg:SetText(why); return false end
  local S, G = ns.Store, ns.Guild
  if key == false then
    -- a name in no book: into the own book by hand first (the rules of /dn add, also for a missing surname)
    key = S.AddManual(name)
    if not key then R.msg:SetText(L.BU_ERR_NAME); return false end
    if ns.Util and ns.Util.Print then ns.Util.Print(Fmt(L.CHAT_ADDED, { name = ns.Util.Display(S.Get(key)) })) end
  end
  local ok, res = G.SetBounty(key, gold)
  local e = Info(key)
  if ns.Util and ns.Util.BountyReport then ns.Util.BountyReport(NameOf(key, e), gold, ok, res) end
  if not ok then
    local map = { ours = L.BU_ERR_OURS, cap = Fmt(L.BU_ERR_CAP, { count = G.C and G.C.BOUNTY_PER_SENDER or 20 }),
      gold = L.BU_ERR_GOLD }
    R.msg:SetText(map[res] or L.BU_ERR_NAME)
    return false
  end
  BU.view, BU.sel = "posted", key
  k.ClosePanel(true)
  if k.state.filter ~= "bounty" and ns.UI and ns.UI.SetFilter then ns.UI.SetFilter("bounty") else k.Refresh() end
  return true
end

---------------------------------------------------------------------------
-- The notices (K5, K6) and the chat line of a heard payday (K8)
---------------------------------------------------------------------------
-- the points of the kill on the rap sheet (its last row for this target, when the rap sheet is kept)
local function PointsOf(key, t)
  local Lg = ns.Ledger
  if not (Lg and Lg.Log and Look.Setting("ledger.enabled", true) ~= false and Look.KillPoints) then return nil end
  local ok, log = pcall(Lg.Log)
  if not ok or type(log) ~= "table" then return nil end
  for _, row in ipairs(log) do
    if type(row) == "table" and row.key == key and Num(row.t) and math.abs(row.t - t) < 60 then
      local okp, p = pcall(Look.KillPoints, row)
      if okp and Str(p) then return Fmt(L.BU_POINTS, { points = p }) end
      return nil
    end
  end
  return nil
end

-- the shooter's notice: list = the records of one kill, sum = gold, top = the biggest
function BU.PaydayNotice(list, sum, top)
  local X = ns.Extras
  if not (X and X.Payday) or type(top) ~= "table" then return false end
  local FD = ns.FeudUI
  local target = FD and FD.ETarget and FD.ETarget(top) or "?"
  local who = FD and FD.EOwner and FD.EOwner(top) or "?"
  if #list > 1 then who = Fmt(L.NAMES_PLUS, { name = who, count = #list - 1 }) end
  local Pd = ns.Payday
  local t = Num(top.t) or time()
  local helpers = Pd and Pd.Helpers and Pd.Helpers(top.key, top.char, t) or NONE
  local line = Look.Join(target, Fmt(L.BU_FROM, { names = who }))
  local extra = {}
  if #helpers > 0 then extra[#extra + 1] = Fmt(L.BU_WITH, { names = BU.Names(helpers) }) end
  local pts = PointsOf(top.key, t)
  if pts then extra[#extra + 1] = pts end
  local say
  if Pd and Pd.Say and Pd.Kill and Look.HasGuild() then
    say = function()
      local k = Pd.Kill(top) or { key = top.key, name = top.name, char = top.char, t = t, g = sum, recs = list }
      k.helpers = Pd.Helpers(top.key, top.char, t)
      local ok, why = Pd.Say(k, "click")
      if not ok and ns.Util and ns.Util.Print then
        ns.Util.Print(L[BU.SAY_WHY[why] or "BU_SAY_FAILED"] or L.BU_SAY_FAILED)
      end
      return ok or why == "said"
    end
  end
  return X.Payday({ sum = Gold(sum), line = line, points = (#extra > 0) and table.concat(extra, "  \194\183  ") or nil,
    key = Str(top.key), say = say, said = function() return Pd and Pd.Said and Pd.Said(top.key, t) or false end,
    open = function() if FD and FD.ShowClaims then FD.ShowClaims(top) end end })
end
BU.SAY_WHY = { combat = "BU_SAY_COMBAT", lockdown = "BU_SAY_COMBAT", cooldown = "BU_SAY_WAIT", instance = "BU_SAY_INSTANCE",
  noguild = "BU_SAY_NOGUILD", said = "BU_SAY_SAID" }

function BU.ShowCashed(e)
  if ns.UI and ns.UI.Open then
    ns.UI.Open()
    BU.view = "cashed"
    if type(e) == "table" then BU.csel = table.concat({ e.key, tostring(e.by), tostring(e.t) }, "\0") end
    if ns.UI.SetFilter then ns.UI.SetFilter("bounty") end
    local k = kit()
    if k then k.Refresh() end
  end
end

local function Print(s) if ns.Util and ns.Util.Print then ns.Util.Print(s) end end
-- the one who took part: a small slip "Bounty shared" and a chat line
function BU.OnWith(e, rows)
  if type(e) ~= "table" then return end
  local owner = (type(rows) == "table" and rows[1]) and First(rows[1].char) or First(e.owner)
  if type(rows) == "table" and #rows > 1 then owner = Fmt(L.NAMES_PLUS, { name = owner, count = #rows - 1 }) end
  local name = e.name or NameOf(e.key, Info(e.key))
  local line = Fmt(L.BU_WITH_LINE, { name = First(e.by), gold = Gold(e.g), owner = owner })
  Print(Fmt(L.CHAT_BU_WITH, { target = name, line = line }))
  local X = ns.Extras
  if X and X.Slip then X.Slip(L.BANNER_WITH, name, nil, line, e.key, function() BU.ShowCashed(e) end) end
  local k = kit()
  if k then k.Refresh() end
end
-- guild and friends: one quiet chat line under the news switch (never for a kill I took part in: my notice said it)
function BU.OnHeard(e)
  if type(e) ~= "table" then return end
  local k = kit()
  if k then k.Refresh() end
  if Look.GuildSetting("announceHunt") == false then return end
  local Pd = ns.Payday
  if e.with or (Pd and Pd.WasWith and Pd.WasWith(e.key, e.by, e.t)) then return end
  local owner = First(e.owner)
  if (e.n or 1) > 1 then owner = Fmt(L.NAMES_PLUS, { name = owner, count = e.n - 1 }) end
  Print(Fmt(L.CHAT_BU_HEARD, { name = First(e.by), target = e.name or NameOf(e.key, Info(e.key)), gold = Gold(e.g),
    owner = owner }))
end

local function Safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
end
ns:On("PAYDAY_WITH", Safe(BU.OnWith))
ns:On("PAYDAY_HEARD", Safe(BU.OnHeard))
ns:On("PAYDAY_SAID", Safe(function(kill)
  local X = ns.Extras
  if X and X.PaydaySaid and type(kill) == "table" then X.PaydaySaid(kill.key) end
end))
for _, ev in ipairs({ "PAYDAY_HELP", "GUILD_UPDATED", "EARNED_CHANGED", "CLAIMS_CHANGED", "REALM_CLAIM_NEW" }) do
  ns:On(ev, function()
    local k = kit()
    if k and k.state.filter == "bounty" then k.Refresh() end
  end)
end

ns:On("READY", function()
  local k = kit()
  if k and k.EMPTY then
    k.EMPTY.buposted = { "EMPTY_BUPOSTED", 2 }
    k.EMPTY.bucashed = { "EMPTY_BUCASHED", 2 }
  end
end)
