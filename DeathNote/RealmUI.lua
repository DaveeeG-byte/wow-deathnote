local ADDON, ns = ...

-- 2.0.0 reach: the tab "in reach" (Most Wanted, screen). It exists only while ns.Realm.Available(): off, nothing here
-- makes a frame, registers a client event or changes a page.
--   the first question   (Realm.Joined() == nil, or false: "guild and friends only"): on the left what the list is, on the
--                        right one question, two buttons, what is sent and what never. Nothing pops up, nothing is joined
--                        before the yes
--   three views          Wanted · Bounties · Avengers, the words at the top right as in every tab. Wanted is built here,
--                        the other two hang themselves in with RU.RegisterView
--   Wanted               the situation in one sentence, the rows (Realm.List), filter and level at the foot; on the right
--                        his poster: the book's own when he is in the book, else one from the realm's data alone (name,
--                        class, level, guild, zones of the deeds; never where he is now, never a note)
-- Reads ns.Realm, ns.RealmNet.State, ns.RealmBounty.Total only; writes nothing but Realm.SetJoin and Realm.Hide.
-- UI.lua calls in through UX.RU under pcall. Everything on the screen goes through UI.Kit and Look.

local Look = ns.Look
local L, Fmt = ns.L, ns.F

local RU = {}
ns.RealmUI = RU

RU.VIEWS = { { "wanted", "REACH_V_WANTED" }, { "bounty", "REACH_V_BOUNTY" }, { "avengers", "REACH_V_AVENGERS" } }
RU.view = "wanted"
RU.sel = nil                 -- key of the selected row
RU.what, RU.band = "all", 1  -- the filter, kept for the session
RU.sheet = nil               -- "rules" while the page of the rules lies on the right
RU.offset = 0
RU.WHATS = { { "all", "FILTER_ALL" }, { "zone", "REACH_F_ZONE" }, { "me", "REACH_F_ME" }, { "bounty", "REACH_F_BOUNTY" } }
RU.BANDS = { { nil, nil }, { 1, 29 }, { 30, 49 }, { 50, nil } }      -- the first: every level
-- measures (the same in every cover). The left page is 380 x 490: the views at the top, one row for the situation, the
-- list, the filter and the foot line. The area of a view that hangs itself in: RU.AREA (left), 352 x 452 (right, the paper)
RU.AREA = { x = 0, y = -42, w = 380, h = 412 }
RU.LIST_Y, RU.LIST_H, RU.ROW_H, RU.HEAD_H, RU.ROWS = -86, 308, 44, 22, 7
RU.FACE, RU.EDGE = 28, 36     -- the photo of a row; the room it keeps free at the right
RU.FIT_VIEW = { sizes = { 11, 10, 9 } }
RU.FIT_SAY = { sizes = { 11, 10 }, lines = 2, wrapFirst = true }
RU.FIT_WORD = { sizes = { 11, 10 } }
RU.FIT_SMALL = { sizes = { 10, 9 } }
RU.FIT_HEAD = { sizes = { 26, 22, 19 } }
RU.FIT_BIG = { sizes = { 22, 19, 16 }, lines = 2, wrapFirst = 2 }
RU.FIT_ASK = { sizes = { 11, 10 }, lines = 6, wrapFirst = true }

local K
local function kit()
  if not K then K = ns.UI and ns.UI.Kit end
  return K
end
local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end
local function R() return ns.Realm end

-- is the tab there at all?
function RU.On()
  local X = R()
  return X ~= nil and X.Available() == true
end
function RU.Joined() return RU.On() and R().Joined() or nil end
function RU.SetJoin(on)
  if not RU.On() then return end
  RU.left = not on and RU.Joined() and RU.LeaveLines() or nil     -- the page says afterwards what stays open
  RU.sure = nil
  R().SetJoin(on and true or false)
  RU.sheet, RU.offset, RU.dirty = nil, 0, true
  local k = kit()
  if k then k.Refresh() end
end
-- the check box in the House Rules: before the first answer it only leads to the question (what is sent stands there);
-- ticked off with something open it leads to the page Rules with the question of its button asked
function RU.Switch(on)
  if not on and RU.Joined() and #RU.LeaveLines() > 0 then
    kit().ClosePanel(true)
    RU.Open("wanted")
    RU.sheet, RU.sure = "rules", GetTime()
    kit().Refresh()
    return
  end
  if on and RU.On() and RU.Mode() == "ask" then
    kit().ClosePanel(true)
    RU.Open("wanted")
    return
  end
  RU.SetJoin(on)
end
-- what stays open when I stop now, one sentence each: my bounties, gold I owe, gold owed to me. Empty: nothing
function RU.LeaveLines()
  local out, B = {}, ns.RealmBounty
  if not B then return out end
  local function gold(list, open)
    local sum = 0
    for _, x in ipairs(list) do if open[x.state] then sum = sum + (tonumber(x.g) or 0) end end
    return sum > 0 and kit().GF.Gold(sum) or nil
  end
  if #B.OwnList() > 0 then out[1] = Fmt(L.REACH_LEAVE_BOUNTY, { days = R().C.BOUNTY_DAYS }) end
  local owe = gold(B.Claims(), { open = true })
  if owe then out[#out + 1] = Fmt(L.REACH_LEAVE_DEBT, { gold = owe, tab = L.TAB_BOUNTY, view = L.VIEW_CLAIMS }) end
  local earned = gold(B.Earned(), { sent = true, open = true, reported = true })
  if earned then out[#out + 1] = Fmt(L.REACH_LEAVE_EARNED, { gold = earned }) end
  return out
end
-- the button on the page Rules: with something open the first click only asks, in the same button
function RU.Leave()
  if not RU.sure and #RU.LeaveLines() > 0 then
    RU.sure = GetTime()
    RU.FillRules()
    return
  end
  if RU.sure and GetTime() - RU.sure < 0.5 then return end      -- the second click of a double click is no answer
  RU.SetJoin(false)
end
-- "ask" (never answered), "out" (guild and friends only), "in"
function RU.Mode()
  local j = R().Joined()
  if j == nil then return "ask" end
  return j and "in" or "out"
end

---------------------------------------------------------------------------
-- Data (Wanted)
---------------------------------------------------------------------------
-- the zone I stand in, as the deeds carry it (Core.lua writes the same map into a death)
local function MyMap()
  local CM = rawget(_G, "C_Map")
  if not (CM and CM.GetBestMapForUnit) then return nil end
  local ok, id = pcall(CM.GetBestMapForUnit, "player")
  if not ok or Look.Secret(id) or type(id) ~= "number" then return nil end
  return id
end
function RU.Filter(what, band)
  what, band = what or RU.what, RU.BANDS[band or RU.band] or RU.BANDS[1]
  local f = { minLevel = band[1], maxLevel = band[2] }
  if what == "zone" then f.zone = MyMap() or -1     -- no zone known (an instance): nobody, not everybody
  elseif what == "me" then f.killedMe = true
  elseif what == "bounty" then f.bounty = true
  elseif what == "hidden" then f.hidden = true end
  return f
end
function RU.HiddenCount()
  local db = ns.Store.DB and ns.Store.DB()
  local r = type(db) == "table" and db.realm
  if not (type(r) == "table" and type(r.hidden) == "table" and next(r.hidden)) then return 0 end
  return #R().List({ hidden = true })
end

-- the rows of the page: { row = <Realm row> } and heads { head = "most" | "wanted" } as soon as there is a Most Wanted
-- player. Read from Realm only when something changed (RU.dirty), never while the tab is closed
RU.items, RU.n, RU.dirty = {}, 0, true
function RU.Load()
  if not RU.dirty then return end
  RU.dirty = false
  RU.hiddenN = RU.HiddenCount()
  if RU.what == "hidden" and RU.hiddenN == 0 then RU.what = "all" end
  local rows = R().List(RU.Filter())
  local out, most, any = {}, false, false
  for i = 1, #rows do
    local x = rows[i]
    if x.tier == 2 and not most then most = true; out[#out + 1] = { head = "most" } end
    if x.tier ~= 2 and most and not any then any = true; out[#out + 1] = { head = "wanted" } end
    local e = ns.Store.Get(x.key)            -- race and sex only the own book knows
    out[#out + 1] = { row = x, key = x.key, race = e and e.race, sex = e and e.sex }
  end
  RU.items, RU.n = out, #rows
end

-- race and sex for his photo: what the own book knows, else what the client says about his GUID (nil: the class picture).
-- The GUID is the victims' word: it only counts when the client names the same player
function RU.RaceSex(x, known)
  if known and known.race then return known.race, known.sex end
  if type(x.guid) ~= "string" then return nil end
  local U = ns.Util
  local _, _, _, race, sex, name = U.Call(rawget(_G, "GetPlayerInfoByGUID"), x.guid)
  name = U.Str(name)      -- (the first name only, Attribution.lua)
  if not name or name:match("^%S+") ~= x.name:match("^%S+") then return nil end
  return U.Str(race), U.Num(sex)
end

-- his price: the sum of the standing bounties in reach, nil without one
function RU.Price(key)
  local B = ns.RealmBounty
  if not (B and B.Total) then return nil end
  local ok, g = pcall(B.Total, key)
  return ok and type(g) == "number" and g > 0 and g or nil
end

-- the sentence under a name; short = the one that always fits
function RU.Why(x, short)
  local key, v, g, d = R().Why(x)
  if not key then return "" end
  local s = Fmt(short and L.REACH_WHY_SHORT or L[key], { victims = v, guilds = g, days = d })
  -- the list keeps so many victims at most: more is "20+" (the victims stand first in every language)
  if v >= R().C.MAX_VICTIMS then s = s:gsub(tostring(v), "%0+", 1) end
  return s
end

---------------------------------------------------------------------------
-- The situation (one sentence per state)
---------------------------------------------------------------------------
RU.SAY = { waiting = "REACH_ST_WAIT", off = "REACH_ST_WAIT", alone = "REACH_ST_ALONE", blocked = "REACH_ST_BLOCKED",
  full = "REACH_ST_FULL", moved = "REACH_ST_MOVED", starting = "REACH_ST_START", noside = "REACH_ST_NOSIDE" }
function RU.State()
  local s = R().Stats()
  -- joined and switched on, yet not running: the client has not named the side of this character (Realm.lua, noSide)
  if R().Joined() and not R().Enabled() then return "noside", s end
  if s.starting then return "starting", s end
  local N = ns.RealmNet
  local ok, st
  if N and N.State then ok, st = pcall(N.State) end
  if not (ok and type(st) == "string") then st = s.state end
  return st, s
end
function RU.Situation()
  local st, s = RU.State()
  local from
  if (s.senders or 0) > 0 and s.last then from = Fmt(L.REACH_FROM, { count = s.senders, time = Look.Ago(s.last) }) end
  local key = RU.SAY[st]
  if key and not (from and (st == "alone" or st == "moved")) then return L[key], st end
  return from or L.REACH_ST_ALONE, st
end

---------------------------------------------------------------------------
-- Left page
---------------------------------------------------------------------------
local A      -- the area on the left page (all of it)
local function Words(parent, onClick)      -- a word with a triangle that opens a menu (the form of the filter of Wanted)
  local k = kit()
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(80, 18)
  b.tri = k.Tri(b, 9, -1.5708)
  b.text = Look.Text(b, "body", 11, Look.INK)
  b.text:SetWordWrap(false)
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetColorTexture(C(Look.INK, 0.6))
  b.line:SetHeight(1)
  b.line:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, -1)
  b.line:SetPoint("TOPRIGHT", b.text, "BOTTOMRIGHT", 0, -1)
  b.line:Hide()
  b:SetScript("OnEnter", function(self) self.line:Show() end)
  b:SetScript("OnLeave", function(self) self.line:Hide() end)
  b:SetScript("OnClick", function(self) Look.Sound("click"); onClick(self) end)
  Look.TipIfCut(b, b.text)
  return b
end
-- the word of a menu button: as wide as it needs, at most max; right: it ends at its right edge
local function SetWord(b, text, max, right, on)
  local k = kit()
  b.text:SetWidth(max - 14)
  Look.FitText(b.text, text, RU.FIT_WORD)
  local w = math.min(max - 14, math.ceil(k.TextWidth(b.text, 60)) + 3)
  b.text:SetWidth(w)
  b:SetWidth(w + 14)
  b.text:SetTextColor(C(on and Look.RED_INK or Look.INK, on and 1 or Look.TONE.sub))
  b.text:ClearAllPoints(); b.tri:ClearAllPoints()
  b.text:SetJustifyH(right and "RIGHT" or "LEFT")
  b.tri:SetPoint("RIGHT", 0, 0)
  b.text:SetPoint("RIGHT", b.tri, "LEFT", -2, 0)
end

local function Select(item)
  RU.sel, RU.sheet, RU.sure = item.key, nil, nil
  local k = kit()
  if k.state.panel then k.ClosePanel(true) end
  RU.BindList()
  k.ShowRight()
end

local function RowTip(item)
  local x = item.row
  local t = { x.name }
  t[#t + 1] = Look.Join(x.tier == 2 and L.REACH_MOST or L.REACH_V_WANTED, x.place and Fmt(L.REACH_PLACE, { place = x.place }))
  t[#t + 1] = RU.Why(x)
  local cls = kit().ClassName({ class = x.class })
  t[#t + 1] = Look.Join((x.level or 0) > 0 and Fmt(L.POSTER_LEVEL, { level = x.level }), cls)
  if x.guild ~= "" then t[#t + 1] = Fmt(L.POSTER_GUILD, { guild = x.guild }) end
  return t
end

local function BuildRow(i)
  local k = kit()
  local r = k.UX.MakeRow(A.list, i)
  r.edge = RU.EDGE
  r.price:ClearAllPoints()
  r.price:SetPoint("BOTTOMRIGHT", -6 - RU.EDGE, 2)
  r.mark:ClearAllPoints()
  r.mark:SetPoint("BOTTOMRIGHT", -6 - RU.EDGE, 8)
  r.right:ClearAllPoints()
  r.right:SetPoint("TOPRIGHT", -6 - RU.EDGE, -6)
  r.skull:ClearAllPoints()
  r.skull:SetSize(15, 15)
  r.skull:SetPoint("TOPRIGHT", r, "TOPLEFT", 31, -24)
  -- his photo at the right edge, where the other lists carry the class picture
  local f = CreateFrame("Frame", nil, r)
  f:SetSize(RU.FACE, RU.FACE)
  f:SetPoint("TOPRIGHT", -8, -6)
  local edge = f:CreateTexture(nil, "BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(C(Look.INK, 0.85))
  local sheet = f:CreateTexture(nil, "BORDER")
  sheet:SetPoint("TOPLEFT", 1, -1); sheet:SetPoint("BOTTOMRIGHT", -1, 1)
  Look.Skin(sheet, "mugshot")
  r.photo = f
  r.face = Look.NewFace(f, { size = RU.FACE - 2, badge = 13, live = false })
  r:SetScript("OnClick", function(self, mouse)
    if not self.item then return end
    if mouse == "RightButton" then
      Select(self.item)
      RU.Menu(self.item.row, self)
      return
    end
    if k.UX.Shift() and k.UX.InsertIntoChat(self.item.row.name) then return end
    Look.Sound("click")
    Select(self.item)
  end)
  return r
end

function RU.BindRow(r, item)
  local k = kit()
  local x = item.row
  k.SetRowMode(r, "normal")
  k.SetRank(r, x.place)
  r.rank:SetTextColor(C(Look.INK))
  -- the level stands at the right of the name, the name ends before it
  local lvl = (x.level or 0) > 0 and Fmt(L.POSTER_LEVEL, { level = x.level }) or ""
  r.right:SetText(lvl)
  r.right:SetShown(lvl ~= "")
  local inset = 6 + RU.EDGE + (lvl ~= "" and math.ceil(k.TextWidth(r.right, 50)) + 8 or 0)
  r.name:ClearAllPoints()
  r.name:SetPoint("TOPLEFT", 40, -1)
  r.name:SetPoint("RIGHT", -inset, 0)
  r.nameInset = inset
  local price = RU.Price(x.key)
  k.SetRow(r, x.name, { RU.Why(x), RU.Why(x, true) }, price and { price = k.GF.Gold(price) } or nil, "normal")
  k.RowClass(r, x.class)
  r.icon:Hide()                                -- the photo carries it
  local race, sex = RU.RaceSex(x, item)
  Look.Face(r.face, { class = x.class, race = race, sex = sex })
  r.coin:Hide(); r.strike:Hide()
  -- Most Wanted: a skull under the place and a band of ink, beside the head above them (never a colour alone)
  r.skull:SetShown(x.tier == 2)
  r.band:SetShown(x.tier == 2)
  r.tipFn = RowTip
  r.under:SetShown(RU.sel == x.key)
  r.under:SetWidth(k.InkWidth(r.name))
end

local function BuildHead(i)
  local h = CreateFrame("Frame", nil, A.list)
  h:SetSize(RU.AREA.w - 24, RU.HEAD_H)
  h.skull = h:CreateTexture(nil, "ARTWORK")
  h.skull:SetSize(15, 15)
  h.skull:SetPoint("LEFT", 17, 0)
  Look.Skin(h.skull, "skull")
  h.skull:SetVertexColor(C(Look.COLOR.skullTint))
  h.text = Look.Text(h, "body", 11, Look.INK)
  h.text:SetPoint("LEFT", 42, 0)
  h.text:SetWidth(RU.AREA.w - 24 - 54)
  h.text:SetJustifyH("LEFT")
  h.text:SetWordWrap(false)
  h.rule = h:CreateTexture(nil, "ARTWORK")
  h.rule:SetHeight(1)
  h.rule:SetPoint("BOTTOMLEFT", 6, 0); h.rule:SetPoint("BOTTOMRIGHT", -6, 0)
  h.rule:SetColorTexture(C(Look.INK, 0.5))
  h:Hide()
  return h
end

local function heightOf(item) return item.head and RU.HEAD_H or RU.ROW_H end
-- how far the list can be turned: the last item stands at the bottom then
function RU.MaxOffset()
  local n, h = #RU.items, 0
  for i = n, 1, -1 do
    h = h + heightOf(RU.items[i])
    if h > RU.LIST_H then return i end
  end
  return 0
end
function RU.BindList()
  if not A then return end
  local max = RU.MaxOffset()
  RU.offset = math.max(0, math.min(max, RU.offset))
  local y, r, h = 0, 0, 0
  for i = RU.offset + 1, #RU.items do
    local item = RU.items[i]
    local ih = heightOf(item)
    if y + ih > RU.LIST_H then break end
    if item.head then
      h = h + 1
      A.heads[h] = A.heads[h] or BuildHead(h)
      local f = A.heads[h]
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", 4, -y)
      f.skull:SetShown(item.head == "most")
      Look.FitText(f.text, item.head == "most" and L.REACH_MOST or L.REACH_V_WANTED, RU.FIT_WORD)
      f:Show()
    else
      r = r + 1
      A.rows[r] = A.rows[r] or BuildRow(r)
      local f = A.rows[r]
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", 4, -y)
      f.item = item
      RU.BindRow(f, item)
      f:Show()
    end
    y = y + ih
  end
  for i = r + 1, #A.rows do A.rows[i].item = nil; A.rows[i]:Hide() end
  for i = h + 1, #A.heads do A.heads[i]:Hide() end
  A.scroll:SetMinMaxValues(0, max)
  A.scroll:SetValue(RU.offset)
  A.scroll:SetShown(max > 0)
end

-- the menu of a row (and of his poster)
function RU.Menu(x, anchor)
  if type(x) ~= "table" or not x.key then return end
  local spec = {}
  local own = ns.Store.Get(x.key) ~= nil
  if own then spec[1] = { L.ACT_OPEN_OWN, function() ns.UI.ShowEnemy(x.key) end }
  elseif RU.CanBook() then spec[1] = { L.ACT_TO_OWN_BOOK, function() RU.ToBook(x.key) end } end
  spec[#spec + 1] = RU.HideAct(x.key)
  if own then spec[#spec + 1] = { L.ACT_STRIKE, function() ns.UI.ConfirmDelete(x.key) end } end
  kit().OpenMenu(spec, anchor)
end
function RU.CanBook() return ns.BountyUI ~= nil and type(ns.BountyUI.ToOwnBook) == "function" end
function RU.ToBook(key)
  local x = R().Get(key)
  local k = ns.BountyUI.ToOwnBook(key)      -- the book's one way in (Guild.Adopt, else by hand), says it in the chat, refreshes
  local e = k and ns.Store.Get(k)
  if not (e and x) then return end
  -- what the list knows of him goes along, only where the book knows nothing
  if not e.class and x.class then e.class = x.class end
  if (tonumber(e.level) or 0) == 0 and (x.level or 0) > 0 then e.level = x.level end
  if (e.guild or "") == "" and x.guild ~= "" then e.guild = x.guild end
  if not e.race then
    local race, sex = RU.RaceSex(x)
    if race then e.race, e.sex = race, e.sex or sex end
  end
  kit().Refresh()
end
function RU.HideAct(key)
  local hidden = R().Hidden(key)
  return { hidden and L.REACH_UNHIDE or L.REACH_HIDE, function()
    R().Hide(key, not hidden)
    RU.dirty = true
    if RU.sel == key then RU.sel = nil end
    kit().Refresh()
  end }
end

function RU.SetWhat(what, band)
  RU.what, RU.band = what or RU.what, band or RU.band
  RU.offset, RU.dirty = 0, true
  kit().Refresh()
end
function RU.WhatMenu(btn)
  local spec = {}
  local function add(id, text)
    spec[#spec + 1] = { (RU.what == id and "• " or "") .. text, function() RU.SetWhat(id) end }
  end
  for _, w in ipairs(RU.WHATS) do
    if w[1] ~= "bounty" or ns.RealmBounty then add(w[1], L[w[2]]) end
  end
  local n = RU.HiddenCount()
  if n > 0 then add("hidden", L.REACH_F_HIDDEN .. " (" .. n .. ")") end
  kit().OpenMenu(spec, btn)
end
function RU.BandWord(i)
  local b = RU.BANDS[i]
  if not (b[1] or b[2]) then return L.REACH_LEVELS_ALL end
  return Fmt(L.REACH_LEVELS, { range = b[2] and (b[1] .. "-" .. b[2]) or (b[1] .. "+") })
end
function RU.BandMenu(btn)
  local spec = {}
  for i in ipairs(RU.BANDS) do
    spec[i] = { (RU.band == i and "• " or "") .. RU.BandWord(i), function() RU.SetWhat(nil, i) end }
  end
  kit().OpenMenu(spec, btn)
end
function RU.WhatWord()
  if RU.what == "hidden" then return L.REACH_F_HIDDEN end
  for _, w in ipairs(RU.WHATS) do if w[1] == RU.what then return L[w[2]] end end
  return L.FILTER_ALL
end

function RU.SetView(v)
  for _, x in ipairs(RU.VIEWS) do
    if x[1] == v then
      if RU.view == v and not RU.sheet then return end
      RU.view, RU.sheet, RU.sure = v, nil, nil
      local k = kit()
      k.HideMenu()
      if k.state.panel then k.ClosePanel(true) end
      k.Refresh()
      return
    end
  end
end
-- the way into the tab from outside (a notice, a key): the view, and in Wanted the player
function RU.Open(view, key)
  if not RU.On() or not ns.UI.Open then return false end
  RU.view, RU.sheet, RU.sure = view or "wanted", nil, nil
  if key then RU.what, RU.band, RU.sel, RU.dirty = "all", 1, key, true end
  ns.UI.Open()
  local k = kit()
  if k.state.filter == "reach" then k.Refresh() else ns.UI.SetFilter("reach") end
  return true
end
function RU.ShowRules()
  local k = kit()
  RU.sheet, RU.sure = RU.sheet ~= "rules" and "rules" or nil, nil
  if k.state.panel then k.ClosePanel(true) end
  k.ShowRight()
end

---------------------------------------------------------------------------
-- The other two views hang themselves in:
--   RU.RegisterView("bounty" | "avengers", {
--     build = function(left, right) end,   once, at the first look: left = the list's side (380 x 412, its top is the
--                                          first line under the views), right = the paper on the right (352 x 452)
--     show  = function(left, right) end,   every time the view is shown or the book refreshes; may return "empty", then
--                                          the right side shows the empty page of the view (EMPTY kind in spec.empty)
--     hide  = function() end,              the view is left
--     count = function() return n end,     the number beside its word (0 or nil: none)
--     sees = false,                        its list holds rows only I know of: no label "seen by all"
--     empty = "<kind of UI.Kit.EMPTY>" })
-- Until then the page says that it is still to come.
---------------------------------------------------------------------------
RU.specs, RU.hosts = {}, {}
function RU.RegisterView(id, spec)
  if (id ~= "bounty" and id ~= "avengers") or type(spec) ~= "table" or type(spec.build) ~= "function" then return false end
  RU.specs[id], RU.hosts[id] = spec, nil
  local k = kit()
  if k and k.state.filter == "reach" then k.Refresh() end
  return true
end
local function safe(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok then return v end
  if ns.ReportError then ns.ReportError(v) end
  return nil
end
local function Host(id)
  local h, spec = RU.hosts[id], RU.specs[id]
  if h or not spec then return h end
  h = { left = CreateFrame("Frame", nil, A), right = CreateFrame("Frame", nil, RU.RightFrame()) }
  h.left:SetSize(RU.AREA.w, RU.AREA.h)
  h.left:SetPoint("TOPLEFT", RU.AREA.x, RU.AREA.y)
  h.right:SetSize(352, 452)
  h.right:SetPoint("TOPLEFT", 0, 0)
  h.left:Hide(); h.right:Hide()
  RU.hosts[id] = h
  safe(spec.build, h.left, h.right)
  return h
end
local function LeaveViews(keep)
  for id, h in pairs(RU.hosts) do
    if id ~= keep and h.on then
      h.on = false
      h.left:Hide(); h.right:Hide()
      safe(RU.specs[id].hide)
    end
  end
end

---------------------------------------------------------------------------
-- Building and filling the left page
---------------------------------------------------------------------------
local function Build(LP)
  local k = kit()
  -- the empty pages and the stamp of this tab
  k.EMPTY.reach = { "EMPTY_REACH", 2 }
  k.EMPTY.reachhidden = { "EMPTY_REACH_HID", 1 }
  k.GF.EMPTY_STEP.reachhidden = { "REACH_SHOW_HIDDEN", function() RU.SetWhat("hidden", 1) end }
  k.EMPTY.reachsoon = { "EMPTY_REACH_SOON", 1 }
  k.EMPTY.reachfiltered = { "EMPTY_FILTERED", 2 }
  k.GF.EMPTY_STEP.reachfiltered = { "SORT_ALL_ROWS", function() RU.SetWhat("all", 1) end }
  k.GF.EMPTY_STEP.reach = { "REACH_RULES", function() RU.ShowRules() end }
  k.GF.STAMPS.most = { "STAMP_MOST", 8, 1, "hunt" }

  -- the filter "my zone" follows me
  ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", function() if RU.what == "zone" then RU.Changed() end end)

  A = CreateFrame("Frame", nil, LP)
  A:SetAllPoints()
  LP.reach = A
  A.rules = k.InkButton(A, L.REACH_RULES, 84, 22, function() RU.ShowRules() end)
  A.rules:SetPoint("TOPLEFT", 16, -11)
  A.views = {}
  local prev
  for i = #RU.VIEWS, 1, -1 do
    local v = RU.VIEWS[i]
    local b = k.WordTab(A, L[v[2]], 70, function(self) RU.SetView(self.view) end)
    b.view, b.label = v[1], L[v[2]]
    b.text:SetWordWrap(false)
    if prev then b:SetPoint("RIGHT", prev, "LEFT", -8, 0) else b:SetPoint("TOPRIGHT", -14, -11) end
    Look.TipIfCut(b, b.text)
    A.views[i] = b
    prev = b
  end
  -- the situation: the first row of the page
  A.say = Look.Text(A, "body", 11, Look.INK)
  A.say:SetPoint("TOPLEFT", 46, -47)
  A.say:SetWidth(316)
  A.say:SetJustifyH("LEFT")
  A.say:SetTextColor(C(Look.INK, Look.TONE.sub))
  A.sayHit = CreateFrame("Frame", nil, A)
  A.sayHit:SetPoint("TOPLEFT", 46, -44)
  A.sayHit:SetSize(316, 40)
  Look.TipIfCut(A.sayHit, A.say)
  -- the list
  A.list = CreateFrame("Frame", nil, A)
  A.list:SetPoint("TOPLEFT", 0, RU.LIST_Y)
  A.list:SetSize(RU.AREA.w, RU.LIST_H)
  A.list:EnableMouseWheel(true)
  A.list:SetScript("OnMouseWheel", function(_, delta)
    local o = math.max(0, math.min(RU.MaxOffset(), RU.offset - delta * 2))
    if o ~= RU.offset then RU.offset = o; k.HideMenu(); RU.BindList() end
  end)
  A.rows, A.heads = {}, {}
  local sc = CreateFrame("Slider", nil, A.list)
  sc:SetOrientation("VERTICAL")
  sc:SetSize(14, RU.LIST_H - 8)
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
  sc:SetScript("OnValueChanged", function(_, v)
    v = math.floor((v or 0) + 0.5)
    if v ~= RU.offset then RU.offset = v; k.HideMenu(); RU.BindList() end
  end)
  A.scroll = sc
  -- the foot: what is shown, which levels
  A.what = Words(A, function(b) RU.WhatMenu(b) end)
  A.what:SetPoint("BOTTOMLEFT", 44, 34)
  A.band = Words(A, function(b) RU.BandMenu(b) end)
  A.band:SetPoint("BOTTOMRIGHT", -14, 34)
  -- the foot line: who sees this, and at the right how many I have hidden: a click shows them, another one everybody again
  A.sees = CreateFrame("Frame", nil, A, "BackdropTemplate")
  A.sees:SetPoint("BOTTOMLEFT", 44, 8)
  A.sees:SetHeight(20)
  A.sees:SetBackdrop({ edgeFile = Look.TEX.white, edgeSize = 1 })
  A.sees:SetBackdropBorderColor(C(Look.INK, 0.45))
  A.sees.text = Look.Text(A.sees, "body", 10, Look.INK)
  A.sees.text:SetTextColor(C(Look.INK, Look.TONE.sub))
  A.sees.text:SetPoint("LEFT", 6, 0)
  A.sees.text:SetJustifyH("LEFT")
  A.sees.text:SetWordWrap(false)
  A.sees:EnableMouse(true)
  A.sees:SetScript("OnEnter", function(self) k.Tip(self, { L.REACH_SEES, L.REACH_SEES_TIP }, "ANCHOR_TOP") end)
  A.sees:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Look.TipShows(A.sees, A.sees.text)
  A.hidden = k.WordButton(A, "", "body", 11)
  A.hidden:SetPoint("BOTTOMRIGHT", -14, 8)
  A.hidden:SetScript("OnClick", function() Look.Sound("click"); RU.SetWhat(RU.what == "hidden" and "all" or "hidden", 1) end)
  Look.TipIfCut(A.hidden, A.hidden.text)
  -- before the yes: what the list is
  A.big = Look.Text(A, "head", 22, Look.INK)
  A.big:SetPoint("TOP", 0, -108)
  A.big:SetWidth(RU.AREA.w - 100)
  A.small = Look.Text(A, "hand", 16, Look.INK)
  A.small:SetTextColor(C(Look.INK, Look.TONE.ink))
  A.small:SetPoint("TOP", A.big, "BOTTOM", 0, -14)
  A.small:SetWidth(RU.AREA.w - 100)
  A.small:SetSpacing(3)
  RU.area = A
end

-- widths of the top line: the button "Rules" takes what its word needs, the views share the rest
local function LayoutTop()
  local k = kit()
  local pw = math.max(64, math.min(110, math.ceil(k.GF.MeasureAt(A.rules.text, L.REACH_RULES, 10) or 50) + 20))
  A.rules:SetWidth(pw)
  A.rules:SetLabel(L.REACH_RULES)
  local on = RU.Mode() == "in"
  local room = RU.AREA.w - 14 - 16 - pw - 12
  local ws, size, total = {}, nil, nil
  for _, s in ipairs(RU.FIT_VIEW.sizes) do
    total = 16
    for i, b in ipairs(A.views) do
      local spec = RU.specs[b.view]
      local n = spec and tonumber(safe(spec.count)) or 0
      b.full = n > 0 and (b.label .. "  " .. n) or b.label
      ws[i] = math.max(30, math.ceil(k.GF.MeasureAt(b.text, b.full, s) or 50) + 7)
      total = total + ws[i]
    end
    size = s
    if total <= room then break end
  end
  local f = total > room and (room - 16) / (total - 16) or 1
  local fit = k.GF.FIT_AT[size]
  for i, b in ipairs(A.views) do
    local w = math.floor(ws[i] * f)
    b:SetSize(w, 20)
    b.text:SetWidth(w - 4)
    Look.FitText(b.text, b.full, fit)
    b:SetOn(b.view == RU.view and not RU.sheet)
    b:SetShown(on)
  end
end

function RU.Layout(on)
  local k = kit()
  if not k then return end
  local _, LP = k.Frames()
  if not LP then return end
  if not on then
    if A and A:IsShown() then
      A:Hide()
      LeaveViews()
      RU.sheet, RU.sure, RU.left, RU.dirty = nil, nil, nil, true      -- the next visit reads the list again
    end
    return
  end
  if not A then Build(LP) end
  if not A:IsShown() then A:Show(); RU.dirty = true end
  local mode = RU.Mode()
  local inside = mode == "in"
  local wanted = inside and RU.view == "wanted"
  LayoutTop()
  A.say:SetShown(wanted); A.sayHit:SetShown(wanted)
  A.list:SetShown(wanted); A.what:SetShown(wanted); A.band:SetShown(wanted)
  -- the label only where it is true: not under my own claims, not under the ones I have hidden
  local spec = inside and RU.specs[RU.view]
  if wanted then RU.Load() end
  local hidden = wanted and RU.hiddenN > 0
  A.sees:SetShown(inside and not (spec and spec.sees == false) and not (wanted and RU.what == "hidden"))
  A.hidden:SetShown(hidden)
  A.big:SetShown(not inside); A.small:SetShown(not inside)
  if inside then
    local lw = 0
    if hidden then
      local word = RU.what == "hidden" and L.SORT_ALL_ROWS or L.REACH_F_HIDDEN .. " (" .. RU.hiddenN .. ")"
      A.hidden.text:SetWidth(140)
      Look.FitText(A.hidden.text, word, RU.FIT_WORD)
      lw = math.min(140, math.ceil(k.TextWidth(A.hidden.text, 60)) + 3)
      A.hidden.text:SetWidth(lw)
      A.hidden:SetWidth(lw)
    end
    local room = RU.AREA.w - 44 - 14 - lw - 10
    A.sees.text:SetWidth(room - 12)
    Look.FitText(A.sees.text, L.REACH_SEES, RU.FIT_SMALL)
    local w = math.min(room - 12, math.ceil(k.TextWidth(A.sees.text, 120)) + 3)
    A.sees.text:SetWidth(w)
    A.sees:SetWidth(w + 12)
  else
    Look.FitText(A.big, L.TAB_REACH, RU.FIT_BIG)
    A.small:SetText(L.REACH_PITCH)
  end
  LeaveViews(spec and RU.view or nil)
  if spec then
    local h = Host(RU.view)
    h.on = true
    h.left:Show()
  end
  if not wanted then return end
  Look.FitText(A.say, (RU.Situation()), RU.FIT_SAY)
  SetWord(A.what, RU.WhatWord(), 170, false, RU.what ~= "all")
  SetWord(A.band, RU.BandWord(RU.band), 130, true, RU.band ~= 1)
  RU.BindList()
end

---------------------------------------------------------------------------
-- Right page
---------------------------------------------------------------------------
-- the frame over the paper that carries every sheet of this tab
function RU.RightFrame()
  local _, _, _, P = kit().Frames()
  if not P.reach then
    P.reach = CreateFrame("Frame", nil, P)
    P.reach:SetAllPoints()
  end
  return P.reach
end
-- UI.lua, before every page of the right side: nothing of this tab stays on it
function RU.HideRight()
  local _, _, _, P = kit().Frames()
  if RU.ask then RU.ask:Hide() end
  if RU.rules then RU.rules:Hide() end
  for _, h in pairs(RU.hosts) do h.right:Hide() end
  local E = P.enemy
  if E.reachHide then E.reachHide:Hide() end
  if RU.HideMore then safe(RU.HideMore, E) end      -- (RealmBountyUI.lua)
end

local function SheetHead(S, text)
  local h = Look.Text(S, "head", 26, Look.INK)
  h:SetPoint("TOPLEFT", 24, -16)
  h:SetWidth(304)
  h:SetJustifyH("LEFT")
  Look.FitText(h, text, RU.FIT_HEAD)
  Look.TipIfCut(S, h)
  kit().Rule(S, -52, 24, 24, 0.7)
  return h
end

-- the first question, and the same page while I stay out
local function AskSheet()
  if RU.ask then return RU.ask end
  local k = kit()
  local S = CreateFrame("Frame", nil, RU.RightFrame())
  S:SetAllPoints()
  RU.ask = S
  S.head = SheetHead(S, L.REACH_ASK)
  S.now = Look.Text(S, "type", 11, Look.INK)
  S.now:SetPoint("TOPLEFT", 24, -60)
  S.now:SetWidth(304)
  S.now:SetJustifyH("LEFT")
  S.yes = k.InkButton(S, L.REACH_JOIN, 148, 26, function() RU.SetJoin(true) end)
  S.no = k.InkButton(S, L.REACH_STAY, 148, 26, function() RU.SetJoin(false) end)
  -- what is sent and what never, in short print that rolls when a language needs more room
  S.page = Look.Page(S, { top = 126, foot = 18, w = 352, h = 452, paper = "paper" })
  S.parts = {}
  for i, key in ipairs({ "", "REACH_L_SENT", "REACH_SENT_1", "REACH_SENT_2", "REACH_SENT_3", "REACH_L_NEVER", "REACH_NEVER", "REACH_HONEST" }) do
    local label = key:find("_L_") ~= nil
    local fs = label and k.Label(S.page.body, L[key]) or Look.Text(S.page.body, "type", 11, Look.INK)
    fs:SetWidth(296)
    fs:SetJustifyH("LEFT")
    if not label then
      fs:SetSpacing(2)
      if key ~= "" then fs:SetText(Fmt(L[key], { days = R().C.WINDOW_DAYS })) end
    end
    fs.label = label
    S.parts[i] = fs
  end
  return S
end
function RU.FillAsk()
  local S = AskSheet()
  local out = RU.Mode() == "out"
  Look.FitText(S.now, out and L.REACH_OUT or "", RU.FIT_SAY)
  S.now:SetShown(out)
  -- answered with no: only the way in is left to press
  S.yes:ClearAllPoints(); S.no:ClearAllPoints()
  S.no:SetShown(not out)
  S.yes:SetWidth(out and 304 or 148)
  S.yes:SetLabel(L.REACH_JOIN)
  S.yes:SetPoint("TOPLEFT", 24, -92)
  S.no:SetPoint("TOPLEFT", 180, -92)
  -- stopped just now with something open: what becomes of it stands first
  local open = out and RU.left and table.concat(RU.left, "\n") or ""
  S.parts[1]:SetText(open)
  S.parts[1]:SetTextColor(C(Look.RED_INK))
  local y = 2
  for i, fs in ipairs(S.parts) do
    fs:SetShown(i > 1 or open ~= "")
    if fs:IsShown() then
      if y > 2 then y = y + (fs.label and 10 or 6) end
      fs:ClearAllPoints()
      fs:SetPoint("TOPLEFT", 24, -y)
      y = y + math.ceil(Look.TextH(fs))
    end
  end
  S.page:Layout(y)
  S:Show()
end

-- the rules: one sentence each, the numbers straight from the core (Realm.C)
RU.RULES = 12
RU.RULE_ORDER = { 1, 2, 3, 4, 8, 9, 5, 11, 10, 12, 6, 7 }   -- the page: sentence i is REACH_RULE_<n>
-- the sentence REACH_RULE_<n>, filled (the manual shows the same sentences, UI.lua UX.MANUAL_REACHR)
function RU.RuleSentence(n)
  local X = R().C
  local t = n == 2 and X.T2 or X.T1
  local a = { victims = t.victims, guilds = t.guilds, days = t.days, hide = L.REACH_HIDE, level = X.MIN_VICTIM_LEVEL,
    points = X.HONOR.POINTS[1], most = X.HONOR.POINTS[2] }
  if n == 5 then a.days = X.WINDOW_DAYS
  elseif n == 10 then a.days, a.count = X.BOUNTY_DAYS, X.BOUNTY_OPEN_MAX
  elseif n == 12 then a.days, a.unpaid, a.count = X.DEBT_BLOCK_DAYS, X.BOUNTY.UNPAID_DAYS, X.UNPAID_SHOOTERS end
  return Fmt(L["REACH_RULE_" .. n], a)
end
function RU.RuleText(i) return i .. ". " .. RU.RuleSentence(RU.RULE_ORDER[i]) end
local function RulesSheet()
  if RU.rules then return RU.rules end
  local k = kit()
  local S = CreateFrame("Frame", nil, RU.RightFrame())
  S:SetAllPoints()
  RU.rules = S
  S.head = SheetHead(S, L.REACH_RULES)
  S.page = Look.Page(S, { top = 56, foot = 42, w = 352, h = 452, paper = "paper" })
  S.lines = {}
  for i = 1, RU.RULES do
    local fs = Look.Text(S.page.body, "type", 11, Look.INK)
    fs:SetWidth(296)
    fs:SetJustifyH("LEFT")
    fs:SetSpacing(2)
    S.lines[i] = fs
  end
  S.back = k.InkButton(S.page.foot, L.BTN_BACK, 104, 22, function() RU.sheet, RU.sure = nil, nil; k.Refresh() end)
  -- the way out (only while I am in): what stays open stands right above the two buttons
  S.leave = k.InkButton(S.page.foot, L.REACH_LEAVE, 148, 22, function() RU.Leave() end)
  S.leave:SetPoint("BOTTOMRIGHT", -24, 10)
  S.ask = Look.Text(S.page.foot, "type", 11, Look.RED_INK)
  S.ask:SetPoint("BOTTOMLEFT", 24, 40)
  S.ask:SetWidth(304)
  S.ask:SetJustifyH("LEFT")
  S.ask:SetSpacing(2)
  return S
end
function RU.FillRules()
  local S = RulesSheet()
  local y = 6
  for i, fs in ipairs(S.lines) do
    fs:SetText(RU.RuleText(i))
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", 24, -y)
    y = y + math.ceil(Look.TextH(fs)) + 9
  end
  local inside = RU.Mode() == "in"
  local ask = inside and RU.sure and table.concat(RU.LeaveLines(), "\n") or ""
  S.back:ClearAllPoints()
  if inside then S.back:SetPoint("BOTTOMLEFT", 24, 10) else S.back:SetPoint("BOTTOM", 0, 10) end
  S.leave:SetShown(inside)
  S.leave:SetLabel(ask ~= "" and L.REACH_LEAVE_SURE or L.REACH_LEAVE)
  S.ask:SetText(ask)
  S.ask:SetShown(ask ~= "")
  S.page:SetFoot(ask ~= "" and 40 + math.ceil(Look.TextH(S.ask)) + 10 or 42)
  S.page:Layout(y - 9)
  S:Show()
end

local function ZoneName(id)
  local n = ns.Call and ns.Call.MapName and ns.Call.MapName(id)
  return n or L.PLACE_UNKNOWN
end

-- His poster. In the book: the book's own poster, as in Wanted. Not in the book: the same poster from the realm's data
-- alone. On both, the sentence why he is wanted under the head, the stamp of a Most Wanted, the bounty in reach, and
-- "hide for me" in the place of "strike out" (this list strikes nobody).
local scratch = {}
function RU.FillPoster(x)
  local k = kit()
  local T, GF = k.Poster, k.GF
  local _, _, _, P = k.Frames()
  local E = P.enemy
  RU.RightFrame()      -- (UI.lua clears this tab's words off the poster only once that frame is there)
  local own = ns.Store.Get(x.key)
  T.Mode(false)
  if own then
    T.Enemy(own)
  else
    local first, rest = x.name:match("^(%S+)%s+(.+)$")
    local e = { key = x.key, name = first or x.name, surname = rest, display = x.name, class = x.class, level = x.level, guild = x.guild }
    e.race, e.sex = RU.RaceSex(x)
    E.current = e
    E.chron.key = nil
    E.chron:Hide()
    E.listHit:Hide()
    T.Photo(E, e)
    E.tallyHit.standTip = nil
    Look.FitText(E.tally, Look.Join(x.tier == 2 and L.REACH_MOST or L.REACH_V_WANTED,
      x.place and Fmt(L.REACH_PLACE, { place = x.place })), RU.FIT_TALLY)
    local info = {}
    local who = Look.Join((x.level or 0) > 0 and Fmt(L.POSTER_LEVEL, { level = x.level }), k.ClassName(e))
    if who ~= "" then info[#info + 1] = who end
    if x.guild ~= "" then info[#info + 1] = Fmt(L.POSTER_GUILD, { guild = x.guild }) end
    local ago = Look.Ago(x.last)
    if ago then info[#info + 1] = Fmt(L.REACH_LAST, { time = ago }) end
    if (x.served or 0) > 0 then info[#info + 1] = Fmt(L.REACH_SERVED, { times = Look.Times(x.served) }) end
    T.Info(E, info, scratch)
    GF.PlaceBountyLine(E)
    E.bountyLabel:SetText("")
    T.Bounty(E, Look.Count(x.victims, L.ROW_VICTIMS), false)
    E.bounty:SetTextColor(C(Look.INK))
    T.Place(E, false)
    E.bountyHit.key, E.bountyHit.tip = nil, nil
    E.bountyHit:Hide()
    GF.BountySlot(E, x.key)
    E.postBounty:Hide()
    E.fileLabel:SetText(k.Spaced(L.REACH_ZONES))
    T.Lines(E, x.maps or {}, ZoneName, nil, L.PLACE_UNKNOWN)
    E.noteLabel:SetText("")
    if E.note:HasFocus() then E.note:ClearFocus() end
    E.note.key = nil
    E.note:Hide()
    E.victims:Hide(); E.victimsHit:Hide()
    GF.ShowStamp(E.stampNr1, false); GF.ShowStamp(E.stampOther, false); GF.ShowStamp(E.stampRache, false)
    E.racheCount:Hide()
    GF.SetHuntWord(E, nil)
    local sig = "r\0" .. x.key
    if E.specSig ~= sig then
      E.specSig = sig
      T.Buttons(E, RU.CanBook() and { { L.ACT_TO_OWN_BOOK, function() RU.ToBook(x.key) end } } or {})
    end
  end
  if own then
    -- in the book without a deed of its own: what the list knows of him stays on the poster
    if #(own.deaths or scratch) == 0 and (tonumber(own.kills) or 0) == 0 then
      E.fileLabel:SetText(k.Spaced(L.REACH_ZONES))
      T.Lines(E, x.maps or {}, ZoneName, nil, L.PLACE_UNKNOWN)
      if select(2, GF.BountyRows(x.key)) == 0 then
        E.bountyLabel:SetText("")
        T.Bounty(E, Look.Count(x.victims, L.ROW_VICTIMS), false)
        E.bounty:SetTextColor(C(Look.INK))
        T.Place(E, E.stampRache:IsShown() and true or false)
      end
    end
    -- taken in just now: the way back for a few seconds, in the place of the first button
    local undo = ns.BountyUI and ns.BountyUI.UndoAct and ns.BountyUI.UndoAct(x.key)
    if undo then
      E.buttons[1]:SetLabel(undo[1]); E.buttons[1].fn = undo[2]; E.buttons[1]:Show()
      E.specSig = nil
    end
  end
  -- the bounty in reach takes the large place when the book itself knows of none
  local gold = RU.Price(x.key)
  if gold and not (own and select(2, GF.BountyRows(x.key)) > 0) then
    E.bountyLabel:SetText(k.Spaced(L.POSTER_BOUNTY))
    T.Bounty(E, T.Gold(gold * 10000), gold >= 1000, true)
    Look.MeanInk(E.bounty, "gold")
    T.Place(E, E.stampRache:IsShown() and true or false)
    GF.BountySlot(E, x.key)
    if own then GF.PostButton(E, own) end
  end
  if x.tier == 2 then
    GF.ShowStamp(E.stampNr1, false)
    GF.SetHuntWord(E, nil)
    GF.Stamp(E.stampOther, "most")
    GF.ShowStamp(E.stampOther, true)
  end
  -- the strip under the head: why he is wanted ("Show" gives way to it; GF.ShareWord lays it out anew on other pages)
  E.share.item, E.share.kind = nil, nil
  E.share:Hide()
  E.doa.dnShrunk = true
  E.doa:ClearAllPoints()
  E.doa:SetPoint("TOP", 0, -61)
  E.doa:SetWidth(304)
  Look.FitText(E.doa, RU.Why(x), GF.FIT_DOA)
  -- hide for me / show again
  if not E.reachHide then
    local b = k.WordButton(E, "", "hand", 13)
    b:SetPoint("BOTTOMRIGHT", -20, 11)
    b:SetScript("OnClick", function(self) Look.Sound("click"); if self.key then RU.HideAct(self.key)[2]() end end)
    -- "Hide" works only for me: the tooltip says so
    b:HookScript("OnEnter", function(self)
      local word = self.text.full or self.text:GetText()
      k.Tip(self, { word, Fmt(L.REACH_RULE_7, { hide = L.REACH_HIDE }) }, "ANCHOR_TOP")
    end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
    Look.TipShows(b, b.text)
    E.reachHide = b
  end
  E.strike.key = nil
  E.strike:Hide()
  local b = E.reachHide
  local w = E.strike:GetWidth()
  b.key = x.key
  b:SetSize(w, 20)
  b.text:SetWidth(w)
  Look.FitText(b.text, RU.HideAct(x.key)[1], GF.FIT_STRIKE)
  b:Show()
  if RU.PosterMore then safe(RU.PosterMore, x, E) end      -- the bounty for all (RealmBountyUI.lua)
  GF.ShowEnemyPoster()
end
RU.FIT_TALLY = { sizes = { 16, 13 }, lines = 2 }

-- the empty page with the sentence of the state alone: nothing can be heard yet, so never "quiet around here"
local function SayState()
  kit().ShowEmpty("reach")
  local _, _, RP = kit().Frames()
  RP.empty.big:SetText((RU.Situation()))
  RP.empty.small:SetText("")
end

function RU.ShowRight()
  local k = kit()
  if not k or k.state.filter ~= "reach" then return nil end
  local _, _, RP, P = k.Frames()
  RP.empty:Hide()
  if RU.sheet == "rules" then
    k.Poster.Mode(true)
    RU.FillRules()
    return true
  end
  if RU.Mode() ~= "in" then
    k.Poster.Mode(true)
    RU.FillAsk()
    return true
  end
  if RU.view ~= "wanted" then
    local spec = RU.specs[RU.view]
    if not spec then k.ShowEmpty("reachsoon"); return true end
    local h = Host(RU.view)
    k.Poster.Mode(true)
    h.right:Show()
    if safe(spec.show, h.left, h.right) == "empty" then
      h.right:Hide()
      if RU.State() == "noside" then SayState() else k.ShowEmpty(k.EMPTY[spec.empty] and spec.empty or "reach") end
    end
    return true
  end
  local x
  for _, item in ipairs(RU.items) do if item.key and item.key == RU.sel then x = item.row; break end end
  if not x then
    for _, item in ipairs(RU.items) do if item.row then x = item.row; break end end
    if x then RU.sel = x.key; RU.BindList() end
  end
  if not x then
    -- (hidden by myself, or nothing can be heard yet: never "quiet around here")
    local st = RU.State()
    if st == "noside" then SayState()
    elseif RU.what ~= "all" or RU.band ~= 1 then k.ShowEmpty("reachfiltered")
    elseif (RU.hiddenN or 0) > 0 then k.ShowEmpty("reachhidden")
    elseif RU.SAY[st] and st ~= "alone" and st ~= "moved" then SayState()
    else k.ShowEmpty("reach") end
    return true
  end
  RU.FillPoster(x)
  return true
end

---------------------------------------------------------------------------
-- Events (bus only; nothing fires while the realm part is off)
---------------------------------------------------------------------------
local function Changed()
  RU.dirty = true
  local k = kit()
  if k and k.state.filter == "reach" then k.UX.RequestSeenRefresh() end      -- bundled, and only while the book is open
end
RU.Changed = Changed
ns:On("REALM_LIST_CHANGED", Changed)
ns:On("REALM_BOUNTY_CHANGED", Changed)
ns:On("REALM_STATE", function()
  RU.dirty = true
  local k = kit()
  if not k then return end
  local F = k.Frames()
  if not F then return end
  -- the sheet "Bounty on X" goes with the right to post one (stopped, or the switch is off)
  if RU.HidePost and not (RU.On() and RU.Joined()) then safe(RU.HidePost) end
  k.UX.ReachTab()
  k.Refresh()
end)
