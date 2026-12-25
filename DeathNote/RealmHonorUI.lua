local ADDON, ns = ...

-- 2.0.0 reach: the view Avengers of the tab "in reach" (RealmUI.lua): the board of everybody who took down wanted players
-- (RealmHonor.lua). It hangs itself in with RealmUI.RegisterView; while the realm part is off nothing here is built.
--   left   picture and name of the board (own ones per cover, the same places), this week or all time, the rows (place,
--          name, rank of the rap sheet, catches, points; the first three with a star), at the foot always my own line
--   right  the sheet of the selected avenger: badges, his catches with what confirms them, "thank" where a catch hit
--          somebody who had killed me; on mine what an unconfirmed catch still needs, and who thanked me
--   the notice of my own fresh catch once it is confirmed: his photo, a stroke over it, the stamp
-- Reads ns.RealmHonor (List, Mine, Catches, CanThank, Thanks); the only thing it does is RealmHonor.Thank, on a click.
-- No number beside the word of the view: nothing here waits for the player.

local Look = ns.Look
local L, Fmt = ns.L, ns.F
local RU = ns.RealmUI
if not RU then return end

local HU = {}
ns.RealmHonorUI = HU

HU.span = "week"             -- "week" | "all"
HU.sel = nil                 -- key of the avenger on the right
HU.asked = nil               -- my own line was clicked: my sheet stands even while the board is empty
HU.offset = 0
HU.fail = nil                -- the catch whose thanks did not go out
-- measures of the left area (380 x 412), the same in every cover
HU.PIC, HU.LIST_Y, HU.ROW_H, HU.ROWS, HU.FOOT_Y = 42, -54, 44, 7, -368
HU.TOP = 3                   -- so many places carry a star
HU.FIT_BOARD = { sizes = { 22, 19, 16 } }
HU.FIT_NAME = { sizes = { 22, 19, 16, 13 } }
HU.FIT_LINE = { sizes = { 11, 10, 9 } }
HU.FIT_WORD = { sizes = { 11, 10, 9 } }
HU.FIT_BADGE = { sizes = { 10, 9 } }
HU.FIT_TARGET = { sizes = { 16, 13 } }
HU.FIT_ME = { sizes = { 16, 13, 11 } }
HU.STAR = "sign_star.tga"
HU.SPANS = { { "week", "AV_WEEK" }, { "all", "AV_ALL" } }
HU.TARGET_X, HU.THANK_W = 42, 76

local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end
local function kit() return ns.UI.Kit end
local function H() return ns.RealmHonor end
-- the server's clock, as the kills carry it (RealmHonor.lua)
local function now()
  local f = rawget(_G, "GetServerTime")
  local ok, t = pcall(f or time)
  return ok and type(t) == "number" and not Look.Secret(t) and t > 1e9 and t or time()
end

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------
-- points may be halves and quarters; the plural rules know whole numbers only
HU.POINT = { enUS = true, koKR = true, zhCN = true, zhTW = true }
function HU.Points(n)
  n = tonumber(n) or 0
  if n == math.floor(n) then return Fmt(L.RANKING_POINTS, { points = n }) end
  local text = ("%.2f"):format(n):gsub("0$", "")
  if not HU.POINT[ns.Locale.code] then text = text:gsub("%.", ",") end
  return (Fmt(L.RANKING_POINTS, { points = 2 }):gsub("2", text, 1))
end
function HU.Catches(n) return Fmt(L.AV_CATCHES, { count = n or 0 }) end
-- his title, by the ranks of the rap sheet; short = the number of the rank. nil when he does not share it
function HU.Title(row, short)
  local Rk = ns.Ranks
  if not (Rk and type(row.rankTier) == "number") then return nil end
  return not short and Rk.Name(row.rankTier, row.rankPath) or Fmt(L.RECORD_RANK_N, { tier = row.rankTier })
end
-- badge -> sign, word, sentence of the tooltip
HU.BADGE = {
  first_of_week = { "star", "AV_B_FIRST", "AV_B_FIRST_TIP" },
  most_wanted = { "skull", "AV_B_MOST" },
  paid = { "gold", "AV_B_PAID" },
  three_targets = { "done", "AV_B_THREE" },
  catches_10 = { "done", "AV_B_COUNT", count = 10 },
  catches_25 = { "done", "AV_B_COUNT", count = 25 },
  catches_50 = { "done", "AV_B_COUNT", count = 50 },
}
-- the star in the colour of the board; without the picture it stays away (place and head say the same)
local function Star(tex)
  local c = Look.TINT.board or Look.INK
  if tex:SetTexture(Look.MEDIA .. HU.STAR) == false then tex:Hide(); return false end
  tex:SetTexCoord(0, 1, 0, 1)
  tex:SetVertexColor(C(c))
  tex:Show()
  return true
end
local function Sign(tex, kind)
  if kind == "star" then return Star(tex) end
  if kind == "skull" then
    tex:SetTexCoord(0, 1, 0, 1)
    Look.Skin(tex, "skull")
    tex:SetVertexColor(C(Look.COLOR.skullTint))
    tex:Show()
    return true
  end
  return Look.Sign(tex, kind)
end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
HU.rows = {}
function HU.Load()
  HU.rows = H().List(HU.span)
  HU.mine = H().Mine(HU.span)
end
function HU.Row(key)
  for _, r in ipairs(HU.rows) do if r.key == key then return r end end
  if HU.mine and HU.mine.key == key then return HU.mine end
end
-- the row on the right: the selected one, else the first, else mine while something of mine is waiting
function HU.Current()
  local r = HU.sel and HU.Row(HU.sel)
  if r and r.me then
    -- my sheet from the board carries what only I know, too
    if #HU.rows > 0 or HU.asked or (HU.mine.open or 0) > 0 then return HU.mine end
  elseif r then return r end
  if HU.rows[1] then return HU.rows[1].me and HU.mine or HU.rows[1] end
  if HU.mine and (HU.mine.open or 0) > 0 then return HU.mine end
  return nil
end
-- the catches on his sheet: those of the span; the second value: how many confirmed ones are too old to be listed
function HU.List(row)
  local out, counted = {}, 0
  local from = HU.span == "week" and now() - H().C.WEEK_DAYS * 86400 or 0
  for _, c in ipairs(H().Catches(row.key)) do
    if c.t > from then
      out[#out + 1] = c
      if (c.points or 0) > 0 then counted = counted + 1 end
    end
  end
  return out, HU.span == "all" and math.max(0, (row.catches or 0) - counted) or 0
end
-- had he killed me? (my own book: only such a catch is mine to thank for)
function HU.KilledMe(key)
  local e = ns.Store.Get(key)
  return type(e) == "table" and (tonumber(e.kills) or 0) > 0
end
-- "Anna thanks you", "Anna and 2 more thank you"; t: only for the catch of that time (nil: the newest of all)
function HU.Thanked(key, t)
  local first, n = nil, 0
  for _, x in ipairs(H().Thanks("got")) do
    if not t or (x.target == key and x.t == t) then first = first or x; n = n + 1 end
  end
  if not first then return nil end
  if n == 1 then return Fmt(L.AV_GOT, { name = first.name }) end
  return Fmt(L.AV_GOT_MORE, { name = first.name, count = n - 1 })
end

---------------------------------------------------------------------------
-- Left: the board
---------------------------------------------------------------------------
local A
function HU.Select(key, asked)
  HU.sel, HU.asked, HU.fail = key, asked, nil
  local k = kit()
  if k.state.panel then k.ClosePanel(true) end
  k.HideMenu()
  if HU.sheet then HU.sheet.page:Top() end
  k.Refresh()
end
function HU.SetSpan(span)
  if HU.span == span then return end
  HU.span, HU.offset, HU.fail = span, 0, nil
  if HU.sheet then HU.sheet.page:Top() end
  kit().Refresh()
end

local function RowTip(x)
  return { x.name, Look.Join(Fmt(L.REACH_PLACE, { place = x.place }), HU.Catches(x.catches), HU.Points(x.points)),
    Look.Join(HU.Title(x), kit().ClassName({ class = x.class })), x.firstOfWeek and L.AV_B_FIRST_TIP or nil }
end
local function BuildRow(i)
  local k = kit()
  local r = k.UX.MakeRow(A.list, i)
  r:ClearAllPoints()
  r:SetPoint("TOPLEFT", 4, -(i - 1) * HU.ROW_H)
  r.star = r:CreateTexture(nil, "ARTWORK")
  r.star:SetSize(13, 13)
  r.star:SetPoint("TOPRIGHT", r, "TOPLEFT", 31, -24)
  r.star:Hide()
  r:SetScript("OnClick", function(self)
    if not self.item then return end
    if k.UX.Shift() and k.UX.InsertIntoChat(self.item.name) then return end
    Look.Sound("click")
    HU.Select(self.item.key)
  end)
  return r
end
function HU.BindRow(r, x)
  local k = kit()
  k.SetRowMode(r, "normal")
  k.SetRank(r, x.place)
  r.skull:Hide(); r.strike:Hide(); r.coin:Hide()
  local full, short = HU.Title(x), HU.Title(x, true)
  local n = HU.Catches(x.catches)
  k.SetRow(r, x.me and Fmt(L.GLOG_ME, { name = Look.First(x.name) }) or x.name, { Look.Join(n, full), Look.Join(n, short), n },
    HU.Points(x.points), x.me and "red" or "normal")
  if x.class then k.RowClass(r, x.class) else r.icon:Hide() end
  -- the first three: a star under the place and a band of ink (never a colour alone)
  local top = x.place <= HU.TOP
  r.band:SetShown(top)
  if top then Star(r.star) else r.star:Hide() end
  r.tipFn = RowTip
  r.under:SetShown(HU.shown == x.key)
  r.under:SetWidth(k.InkWidth(r.name))
end
function HU.BindList()
  local max = math.max(0, #HU.rows - HU.ROWS)
  HU.offset = math.max(0, math.min(max, HU.offset))
  for i = 1, HU.ROWS do
    local x, r = HU.rows[HU.offset + i], A.rows[i]
    if x then
      if not r then r = BuildRow(i); A.rows[i] = r end
      r.item = x
      HU.BindRow(r, x)
      r:Show()
    elseif r then
      r.item = nil
      r:Hide()
    end
  end
  A.scroll:SetMinMaxValues(0, max)
  A.scroll:SetValue(HU.offset)
  A.scroll:SetShown(max > 0)
end
function HU.Scroll(o)
  o = math.max(0, math.min(math.max(0, #HU.rows - HU.ROWS), math.floor((o or 0) + 0.5)))
  if o == HU.offset then return end
  HU.offset = o
  kit().HideMenu()
  HU.BindList()
end

-- my own line: "You · Place 3 · 2 catches", below it what is still without a witness and who thanked me
function HU.BindMe()
  local m, me = HU.mine, A.me
  me:SetShown(m ~= nil)
  if not m then return end
  Look.FitText(me.text, Look.Join(L.AV_YOU, m.place and Fmt(L.REACH_PLACE, { place = m.place }),
    m.catches > 0 and HU.Catches(m.catches) or L.AV_YOU_NONE), HU.FIT_ME)
  local open = (m.open or 0) > 0 and Fmt(L.AV_OPEN_N, { count = m.open }) or nil
  local thanks = HU.Thanked()
  Look.FitText(me.sub, Look.Join(open, thanks), HU.FIT_BADGE)
  me.under:SetShown(HU.shown == m.key)
  me.under:SetWidth(kit().InkWidth(me.text))
end

local function BuildLeft(left)
  local k = kit()
  A = left
  A.pic = A:CreateTexture(nil, "ARTWORK")
  A.pic:SetSize(HU.PIC, HU.PIC)
  A.pic:SetPoint("TOPLEFT", 40, -3)
  Look.Skin(A.pic, "board")
  A.head = Look.Text(A, "head", 22, Look.INK)
  A.head:SetPoint("TOPLEFT", 92, -2)
  A.head:SetWidth(270)
  A.head:SetJustifyH("LEFT")
  A.head:SetWordWrap(false)
  A.headHit = CreateFrame("Frame", nil, A)
  A.headHit:SetPoint("TOPLEFT", 92, 0)
  A.headHit:SetSize(270, 26)
  Look.TipIfCut(A.headHit, A.head)
  A.spans = {}
  for i, s in ipairs(HU.SPANS) do
    local b = k.WordTab(A, L[s[2]], 80, function(self) HU.SetSpan(self.span) end)
    b.span = s[1]
    b.text:SetWordWrap(false)
    if i == 1 then b:SetPoint("TOPLEFT", 90, -28) else b:SetPoint("LEFT", A.spans[i - 1], "RIGHT", 10, 0) end
    Look.TipIfCut(b, b.text)
    A.spans[i] = b
  end
  A.list = CreateFrame("Frame", nil, A)
  A.list:SetPoint("TOPLEFT", 0, HU.LIST_Y)
  A.list:SetSize(RU.AREA.w, HU.ROWS * HU.ROW_H)
  A.list:EnableMouseWheel(true)
  A.list:SetScript("OnMouseWheel", function(_, delta) HU.Scroll(HU.offset - delta * 2) end)
  A.rows = {}
  -- the scroll bar of the other lists of this tab
  local sc = CreateFrame("Slider", nil, A.list)
  sc:SetOrientation("VERTICAL")
  sc:SetSize(14, HU.ROWS * HU.ROW_H - 8)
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
  sc:SetScript("OnValueChanged", function(_, v) HU.Scroll(v) end)
  A.scroll = sc
  -- my own line, always there
  local me = CreateFrame("Button", nil, A)
  me:SetSize(RU.AREA.w - 24, 42)
  me:SetPoint("TOPLEFT", 4, HU.FOOT_Y)
  local hl = me:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(C(Look.INK, 0.06))
  local rule = me:CreateTexture(nil, "ARTWORK")
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", 6, 0); rule:SetPoint("TOPRIGHT", -6, 0)
  rule:SetColorTexture(C(Look.INK, 0.5))
  me.text = Look.Text(me, "hand", 16, Look.INK)
  me.text:SetPoint("TOPLEFT", 40, -5)
  me.text:SetWidth(300)
  me.text:SetJustifyH("LEFT")
  me.text:SetWordWrap(false)
  me.sub = Look.Text(me, "body", 10, Look.INK)
  me.sub:SetTextColor(C(Look.INK, Look.TONE.sub))
  me.sub:SetPoint("TOPLEFT", 42, -26)
  me.sub:SetWidth(298)
  me.sub:SetJustifyH("LEFT")
  me.sub:SetWordWrap(false)
  me.under = me:CreateTexture(nil, "OVERLAY")
  me.under:SetHeight(8)
  me.under:SetPoint("TOPLEFT", me.text, "BOTTOMLEFT", -4, 4)
  Look.Skin(me.under, "ink")
  me.under:SetVertexColor(C(Look.INK, 0.95))
  Look.TipShows(me, me.text); Look.TipShows(me, me.sub)
  me:SetScript("OnEnter", function(self)
    if k.Truncated(self.text) or k.Truncated(self.sub) then k.Tip(self, { self.text.full or self.text:GetText(), self.sub.full }) end
  end)
  me:SetScript("OnLeave", function() GameTooltip:Hide() end)
  me:SetScript("OnClick", function() if HU.mine then Look.Sound("click"); HU.Select(HU.mine.key, true) end end)
  A.me = me
end

function HU.FillLeft()
  local k = kit()
  Look.FitText(A.head, L.AV_BOARD, HU.FIT_BOARD)
  for i, b in ipairs(A.spans) do
    local w = math.max(34, math.min(130, math.ceil(k.GF.MeasureAt(b.text, L[HU.SPANS[i][2]], 11) or 50) + 8))
    b:SetSize(w, 20)
    b.text:SetWidth(w - 4)
    Look.FitText(b.text, L[HU.SPANS[i][2]], HU.FIT_WORD)
    b:SetOn(b.span == HU.span)
  end
  HU.BindList()
  HU.BindMe()
end

---------------------------------------------------------------------------
-- Right: the sheet of an avenger
---------------------------------------------------------------------------
local function Line(parent, size)
  local fs = Look.Text(parent, "body", size, Look.INK)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  fs:SetTextColor(C(Look.INK, Look.TONE.sub))
  return fs
end
local function BuildSheet(right)
  local k = kit()
  local S = right
  HU.sheet = S
  local f = CreateFrame("Frame", nil, S)
  f:SetSize(54, 54)
  f:SetPoint("TOPLEFT", 24, -18)
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(C(Look.INK, 0.85))
  local sheet = f:CreateTexture(nil, "BORDER")
  sheet:SetPoint("TOPLEFT", 1, -1); sheet:SetPoint("BOTTOMRIGHT", -1, 1)
  Look.Skin(sheet, "mugshot")
  S.photo, S.face = f, Look.NewFace(f, { size = 50, badge = 18, live = false })
  S.name = Look.Text(S, "head", 22, Look.INK)
  S.name:SetPoint("TOPLEFT", 90, -16)
  S.name:SetWidth(240)
  S.name:SetJustifyH("LEFT")
  S.name:SetWordWrap(false)
  S.title, S.sum = Line(S, 11), Line(S, 11)
  S.title:SetPoint("TOPLEFT", 90, -42)
  S.sum:SetPoint("TOPLEFT", 90, -58)
  S.title:SetWidth(240); S.sum:SetWidth(240)
  S.hits = {}
  for i, x in ipairs({ { S.name, 26 }, { S.title, 15 }, { S.sum, 15 } }) do
    local h = CreateFrame("Frame", nil, S)
    h:SetSize(240, x[2])
    h:SetPoint("TOPLEFT", x[1], "TOPLEFT", 0, 0)
    Look.TipIfCut(h, x[1])
    S.hits[i] = h
  end
  k.Rule(S, -80, 24, 24, 0.7)
  S.page = Look.Page(S, { top = 84, foot = 14, w = 352, h = 452, paper = "paper" })
  local B = S.page.body
  S.badges, S.catches = {}, {}
  S.say = Look.Text(B, "type", 11, Look.INK)
  S.say:SetWidth(296)
  S.say:SetJustifyH("LEFT")
  S.say:SetSpacing(2)
  S.label = k.Label(B, L.AV_L_CATCHES)
  S.label:SetWidth(296)
  S.label:SetJustifyH("LEFT")
  S.older = Line(B, 10)
  S.older:SetWidth(296)
end
local function Badge(i)
  local S = HU.sheet
  local b = S.badges[i]
  if b then return b end
  b = CreateFrame("Frame", nil, S.page.body)
  b:SetSize(146, 16)
  b:EnableMouse(true)
  b.sign = b:CreateTexture(nil, "ARTWORK")
  b.sign:SetSize(12, 12)
  b.sign:SetPoint("LEFT", 0, 0)
  b.text = Look.Text(b, "body", 10, Look.INK)
  b.text:SetPoint("LEFT", 16, 0)
  b.text:SetWidth(128)
  b.text:SetJustifyH("LEFT")
  b.text:SetWordWrap(false)
  Look.TipShows(b, b.text)
  b:SetScript("OnEnter", function(self)
    if self.tip or kit().Truncated(self.text) then kit().Tip(self, { self.word, self.tip }, "ANCHOR_TOP") end
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  S.badges[i] = b
  return b
end
local function Catch(i)
  local S = HU.sheet
  local r = S.catches[i]
  if r then return r end
  local k = kit()
  r = CreateFrame("Button", nil, S.page.body)
  r.sign = r:CreateTexture(nil, "ARTWORK")
  r.sign:SetSize(12, 12)
  r.sign:SetPoint("TOPLEFT", 1, -5)
  r.name = Look.Text(r, "hand", 16, Look.INK)
  r.name:SetPoint("TOPLEFT", 18, -1)
  r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.line = r:CreateTexture(nil, "ARTWORK")
  r.line:SetColorTexture(C(Look.INK, 0.6))
  r.line:SetHeight(1)
  r.line:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1)
  r.line:Hide()
  r.sub, r.got = Line(r, 10), Line(r, 10)
  r.sub:SetPoint("TOPLEFT", 18, -20)
  r.sub:SetWidth(278)
  r.got:SetPoint("TOPLEFT", 18, -34)
  r.got:SetWidth(278)
  for _, fs in ipairs({ r.name, r.sub, r.got }) do Look.TipShows(r, fs) end
  r:SetScript("OnEnter", function(self)
    if self.target then self.line:Show() end
    local cut
    for _, fs in ipairs({ self.name, self.sub, self.got }) do cut = cut or (fs:IsShown() and k.Truncated(fs)) end
    if cut or self.sub:GetText() ~= self.subFull then k.Tip(self, { self.name.full or self.name:GetText(), self.subFull, self.gotFull }) end
  end)
  r:SetScript("OnLeave", function(self) self.line:Hide(); GameTooltip:Hide() end)
  -- somebody who is still wanted: a click opens his poster
  r:SetScript("OnClick", function(self)
    if self.target then Look.Sound("click"); RU.Open("wanted", self.target) end
  end)
  r.thank = k.InkButton(r, L.AV_THANK, HU.THANK_W, 18, function() HU.Thank(r.catch) end)
  r.thank:SetPoint("TOPRIGHT", 0, -1)
  r.thank:HookScript("OnEnter", function(self) k.Tip(self, { L.AV_THANK, L.AV_THANK_TIP }) end)
  r.thank:HookScript("OnLeave", function() GameTooltip:Hide() end)
  r.done = Line(r, 10)
  r.done:SetPoint("TOPRIGHT", 0, -5)
  r.done:SetJustifyH("RIGHT")
  Look.TipShows(r, r.done)
  S.catches[i] = r
  return r
end
function HU.Thank(c)
  if not (c and HU.shown) then return end
  local ok = H().Thank(HU.shown, c.key, c.t)
  HU.fail = not ok and c.key .. c.t or nil
  kit().Refresh()
end
-- what stands behind a catch: sign, word
function HU.Proof(c)
  if c.paid then return "gold", L.AV_PAID end
  if c.open then return "open", L.AV_NOWITNESS end
  return "done", Fmt(L.AV_WITNESS, { count = c.witnesses })
end
local function FillCatch(r, c, row)
  local k = kit()
  r.catch = c
  local kind, word = HU.Proof(c)
  Sign(r.sign, kind)
  local may = not row.me and HU.KilledMe(c.key)
  local ask = may and not c.thanked and H().CanThank(row.key, c.key, c.t) == true
  local said = may and c.thanked
  r.thank:SetShown(ask)
  if ask then r.thank:SetLabel(L.AV_THANK) end
  r.done:SetShown(said)
  local room = 278
  if ask then room = room - HU.THANK_W - 8
  elseif said then
    r.done:SetWidth(100)
    Look.FitText(r.done, L.AV_THANKED, HU.FIT_BADGE)
    room = room - 108
  end
  r.target = c.name and ns.Realm.Get(c.key) and not ns.Realm.Hidden(c.key) and c.key or nil
  r.name:SetWidth(room)
  Look.FitText(r.name, c.name or L.AV_GONE, HU.FIT_TARGET)
  r.name:SetTextColor(C(Look.INK, c.name and 1 or Look.TONE.hand))
  r.line:SetWidth(math.min(room, math.ceil(k.TextWidth(r.name, 60))))
  r.line:Hide()
  local ago = Look.Ago(c.t)
  local zone = (c.map or 0) > 0 and ns.Call and ns.Call.MapName and ns.Call.MapName(c.map) or nil
  local most = c.tier == 2 and L.REACH_MOST or nil
  -- the longest form that fits; whole in the tooltip
  r.subFull = Look.Join(ago, word, most, zone)
  r.sub:SetText(r.subFull)
  for _, s in ipairs({ Look.Join(ago, word, most), Look.Join(ago, word) }) do
    if not k.Truncated(r.sub) then break end
    r.sub:SetText(s)
  end
  local got = HU.fail == c.key .. c.t and L.AV_THANK_FAIL or (row.me and HU.Thanked(c.key, c.t)) or nil
  r.gotFull = got
  r.got:SetShown(got ~= nil)
  if got then Look.FitText(r.got, got, HU.FIT_BADGE) end
  local h = got and 50 or 36
  r:SetSize(296, h)
  r:Show()
  return h
end
function HU.FillSheet(row)
  local S = HU.sheet
  local e = ns.Store.Get(row.key)
  Look.Face(S.face, { class = row.class, race = e and e.race, sex = e and e.sex })
  Look.FitText(S.name, row.name, HU.FIT_NAME)
  Look.FitText(S.title, Look.Join(HU.Title(row), kit().ClassName({ class = row.class })), HU.FIT_LINE)
  Look.FitText(S.sum, Look.Join(row.place and Fmt(L.REACH_PLACE, { place = row.place }), HU.Catches(row.catches), HU.Points(row.points)), HU.FIT_LINE)
  local y, n = 4, 0
  for _, id in ipairs(row.badges or {}) do
    local d = HU.BADGE[id]
    if d then
      n = n + 1
      local b = Badge(n)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", (n % 2 == 1) and 24 or 176, -(y + math.floor((n - 1) / 2) * 18))
      Sign(b.sign, d[1])
      b.word = Fmt(L[d[2]], { count = d.count })
      b.tip = d[3] and L[d[3]] or nil
      Look.FitText(b.text, b.word, HU.FIT_BADGE)
      b:Show()
    end
  end
  for i = n + 1, #S.badges do S.badges[i]:Hide() end
  if n > 0 then y = y + math.ceil(n / 2) * 18 + 6 end
  -- mine: what a catch without a witness still needs, or how to get on the board at all
  local list, older = HU.List(row)
  local say
  if row.me and (row.open or 0) > 0 then say = Fmt(L.AV_OPEN, { count = row.open })
  elseif row.me and #list == 0 and older == 0 then say = Fmt(L.AV_HOW, { wanted = L.REACH_V_WANTED }) end
  S.say:SetShown(say ~= nil)
  if say then
    S.say:SetText(say)
    S.say:ClearAllPoints()
    S.say:SetPoint("TOPLEFT", 24, -y)
    y = y + math.ceil(Look.TextH(S.say)) + 12
  end
  S.label:SetShown(#list > 0)
  if #list > 0 then
    S.label:ClearAllPoints()
    S.label:SetPoint("TOPLEFT", 24, -y)
    y = y + 18
  end
  for i, c in ipairs(list) do
    local r = Catch(i)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 24, -y)
    y = y + FillCatch(r, c, row) + 2
  end
  for i = #list + 1, #S.catches do S.catches[i]:Hide() end
  S.older:SetShown(older > 0)
  if older > 0 then
    S.older:SetText(Fmt(L.AV_OLDER, { count = older }))
    S.older:ClearAllPoints()
    S.older:SetPoint("TOPLEFT", 42, -y)
    y = y + 16
  end
  S.page:Layout(y)
end

---------------------------------------------------------------------------
-- The view
---------------------------------------------------------------------------
local spec = { empty = "avengers" }
function spec.build(left, right)
  local k = kit()
  k.EMPTY.avengers = { "EMPTY_AVENGERS", 2 }
  k.EMPTY.avengersall = { "EMPTY_AVENGERSALL", 1 }
  local step = { "REACH_V_WANTED", function() RU.SetView("wanted") end }
  k.GF.EMPTY_STEP.avengers, k.GF.EMPTY_STEP.avengersall = step, step
  BuildLeft(left)
  BuildSheet(right)
end
function spec.show()
  HU.Load()
  local row = HU.Current()
  HU.shown = row and row.key or nil
  HU.FillLeft()
  if not row then
    spec.empty = HU.span == "all" and "avengersall" or "avengers"
    return "empty"
  end
  HU.FillSheet(row)
end
function spec.hide() HU.asked, HU.fail = nil, nil end      -- the selected avenger stays for the session
HU.spec = spec
if H() then RU.RegisterView("avengers", spec) end

ns:On("REALM_HONOR_CHANGED", function()
  local k = kit()
  if k and k.state.filter == "reach" and RU.view == "avengers" then k.UX.RequestSeenRefresh() end
end)

---------------------------------------------------------------------------
-- The notice of my own catch, once it is confirmed: the notice of the stock (Extras.Notice: queued, never in combat),
-- his photo at its left end, a stroke of the cover over it, then the stamp; under two seconds, then it stands still.
-- Switch: "report hit list news: new, taken down" (guild.announceHunt), as for every other target taken down. In an
-- instance there is none (the board has it).
---------------------------------------------------------------------------
HU.PHOTO = 50
HU.STROKE = { 0.4, 0.12 }     -- the stroke waits, then it is drawn; the stamp falls at 0.6 (Extras.lua)
local Extras = ns.Extras
local function BuildPhoto(banner)
  local f = CreateFrame("Frame", nil, banner)
  f:SetSize(HU.PHOTO, HU.PHOTO)
  f:SetPoint("RIGHT", banner, "LEFT", 20, 0)      -- the names of the notice begin 24 from its left end
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(C(Look.INK, 0.85))
  local sheet = f:CreateTexture(nil, "BORDER")
  sheet:SetPoint("TOPLEFT", 1, -1); sheet:SetPoint("BOTTOMRIGHT", -1, 1)
  Look.Skin(sheet, "mugshot")
  f.face = Look.NewFace(f, { size = HU.PHOTO - 4, badge = 17, live = false })
  f.strike = f:CreateTexture(nil, "OVERLAY")
  f.strike:SetSize(HU.PHOTO + 10, HU.PHOTO + 10)
  f.strike:SetPoint("CENTER")
  Look.Skin(f.strike, "strike")
  local g = f.strike:CreateAnimationGroup()
  Look.AlphaAnim(g, 0, 0, HU.STROKE[1], 1)
  Look.AlphaAnim(g, 0, 1, HU.STROKE[2], 2)
  f.anim = g
  return f
end
function HU.Dress(banner, e)
  local left = banner:GetLeft()
  local f = banner.dnCatch
  -- dragged to the left edge of the screen: no room for the photo, the notice stands without it
  if type(left) == "number" and not Look.Secret(left) and left < HU.PHOTO - 20 then return end
  if not f then f = BuildPhoto(banner); banner.dnCatch = f end
  Look.Face(f.face, e)
  f:Show()
  f.anim:Stop(); f.anim:Play()
end
if Extras and Extras.STAMPS then
  Extras.STAMPS.catch = { img = "hunt", key = "STAMP_CATCH", ang = 8, rgb = Look.STAMP_INK[1], text = true }
end
ns:On("REALM_HONOR_CATCH", function(x)
  if type(x) ~= "table" or not x.mine or not x.fresh or not RU.On() then return end
  if not (Extras and Extras.Notice) or Look.GuildSetting("announceHunt") == false then return end
  if ns.Util.IsOpenWorld and not ns.Util.IsOpenWorld() then return end
  local row = ns.Realm.Get(x.key)
  local e = ns.Store.Get(x.key)
  local name = row and row.name or e and Look.Name(e)
  if not name then return end
  local who = { class = row and row.class or e and e.class, race = e and e.race, sex = e and e.sex }
  Extras.Notice(L.AV_BOARD, name, L.AV_BANNER_LINE, "catch", function() HU.sel, HU.asked = x.avenger, true; RU.Open("avengers") end, nil,
    function(banner) HU.Dress(banner, who) end)
end)
