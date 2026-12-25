local ADDON, ns = ...

-- Tooltip line "WANTED" or "GUILD ENEMY" and on-screen notices after death, revenge and guild death.

local Look = ns.Look
local Extras = {}
ns.Extras = Extras
local ready = false
-- Texts (1.2.0): read L.KEY inside functions only (ns.L is filled from ADDON_LOADED on)
local L, Fmt = ns.L, ns.F

-- Head line of the notice letter-spaced: "NEW ENTRY" -> "N E W   E N T R Y" (UTF-8 aware);
-- Chinese and Korean stay unspaced
local NO_SPACING = { koKR = true, zhCN = true, zhTW = true }
local function Spaced(s)
  if type(s) ~= "string" then return "" end
  if ns.Locale and NO_SPACING[ns.Locale.code] then return s end
  local out, n = {}, 0
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1; out[n] = ch end
  return table.concat(out, " ", 1, n)
end
Extras.Spaced = Spaced

-- Stamp of the notice: German shows the images as in 1.1.0, every other language the empty frame
-- (same look) with the text from the language table on top, turned like the image (degrees, ImageMagick
-- clockwise). FontString:SetRotation is used only where it exists (as in Details/Libs/DF/fw.lua).
-- rgb: the theme's stamp ink (Look.STAMP_INK[1], filled in place by the theme)
local STAMPS = {
  nr1   = { img = "nr1",   key = "STAMP_NR1",     ang = -11, rgb = Look.STAMP_INK[1] },
  rache = { img = "rache", key = "STAMP_REVENGE", ang = 9,   rgb = Look.STAMP_INK[1] },
  hunt  = { img = "hunt",  key = "STAMP_HUNT",    ang = 8,   rgb = Look.STAMP_INK[1] },
  -- 1.9.0 bounty: "BOUNTY CASHED" on the empty frame in every language (no picture with burnt-in text)
  payday = { img = "hunt", key = "STAMP_PAYDAY", ang = 8, rgb = Look.STAMP_INK[1], text = true },   -- fix jk40: the angle of its frame
  -- 1.9.0 overview: a new rank and a new notch; the frame of another stamp with the words of the language table in
  -- every language and cover (no picture with burnt-in text exists for them)
  promoted = { img = "nr1",  key = "STAMP_PROMOTED", ang = -9, rgb = Look.STAMP_INK[1], blank = true },
  notch    = { img = "hunt", key = "STAMP_NOTCH",    ang = 7,  rgb = Look.STAMP_INK[1], blank = true },
}
Extras.STAMPS = STAMPS
local function StampImage(kind)
  local st = STAMPS[kind]
  if not st then return nil end
  -- 1.3.0: the picture with burnt-in text only where the theme has one (the black book, German)
  local baked = Look.StampTex(st.img)
  if baked and not st.text and not st.blank and (not ns.Locale or ns.Locale.code == "deDE") then return baked, nil, st end
  return Look.StampTex(st.img, true), L[st.key], st
end

------------------------------------------------------------------------
-- Tooltip
------------------------------------------------------------------------
-- "IN THE BOOK: 2× killed · 1× involved · rank 1 · revenge 2×" (the same words as in the book)
local function TooltipText(e)
  local rank = e.status == "wanted" and ns.Store.Rank(e.key) or nil
  local rv = tonumber(e.revenge) or 0
  -- 1.3.0: "IN THE BOOK: Score 1 : 2 · rank 3" (the revenge is in the score; settled: "Score 2 : 2 · even")
  local m, h, score
  if Look.Stand then m, h, score = Look.Stand(e) end
  if m and e.status ~= "suspect" and (m > 0 or h > 0) then
    local st = Look.ScoreState(m, h)
    local a = Look.Assists(e)
    local s = Look.Join(e.status == "pardoned" and L.TIP_PARDONED or nil, Fmt(L.STAND_LINE, { score = score }),
      (e.status == "wanted" and st ~= "open") and L[Look.STATE_WORD[st]] or nil,
      a > 0 and Fmt(L.TALLY_ASSISTED, { times = Look.Times(a) }) or nil,
      Look.AttackedWord and Look.AttackedWord(e) or nil, rank and Fmt(L.TIP_RANK, { rank = rank }))
    return Look.HEX.tipLabel .. L.TIP_IN_BOOK .. "|r " .. Look.HEX.tipText .. s .. "|r"
  end
  local s = Look.Join(e.status == "pardoned" and L.TIP_PARDONED or nil, Look.Tally(e),
                      rank and Fmt(L.TIP_RANK, { rank = rank }), rv > 0 and Fmt(L.TIP_REVENGE, { times = Look.Times(rv) }))
  return Look.HEX.tipLabel .. L.TIP_IN_BOOK .. "|r " .. Look.HEX.tipText .. s .. "|r"
end

-- Unit token of the tooltip: GetUnit, else through the GUID of the tooltip data; secrets drop out
local function TooltipUnit(tt, data)
  local ok, _, unit = pcall(tt.GetUnit, tt)
  if ok and type(unit) == "string" and not Look.Secret(unit) then return unit end
  if type(data) == "table" and not Look.Secret(data) and UnitTokenFromGUID then
    local guid = data.guid
    if type(guid) == "string" and not Look.Secret(guid) then
      local ok2, u = pcall(UnitTokenFromGUID, guid)
      if ok2 and type(u) == "string" and not Look.Secret(u) then return u end
    end
  end
end

local tipNames = {}

local function OnTooltipUnit(tt, data)
  if not ready or tt ~= GameTooltip then return end
  if tt.IsForbidden and tt:IsForbidden() then return end
  if not Look.Setting("tooltip", true) then return end
  local unit = TooltipUnit(tt, data)
  if not unit then return end
  local key = ns.Util.KeyOfUnit(unit)   -- nil for a secret or a non-player
  if not key then return end
  -- 1.3.0: the GUID beats the first name. A namesake of another GUID (first name only on his plate) is not the book's
  -- entry under "Name-Realm"; the book or the rap sheet may know him by his GUID under another key
  local guid = ns.Util.GUIDOfUnit and ns.Util.GUIDOfUnit(unit)
  -- Hit list target (1.2.0): a line of its own, also when he is in the own book
  local h = Look.HasGuild() and Look.GCall("Hunt", key, "all")
  if type(h) == "table" and type(h.names) == "table" and #h.names > 0 then
    tt:AddLine(Look.HEX.tipLabel .. L.TIP_HUNT .. "|r " .. Look.HEX.tipText .. Fmt(L.HUNT_LINE_BY, { names = Look.NameList(h.names, 2) }) .. "|r")
  end
  local e = ns.Store.Get(key)
  local eg = e and type(e.guid) == "string" and e.guid or nil
  if guid and eg and eg ~= guid then
    local bk = ns.Store.ByGUID and ns.Store.ByGUID(guid)
    e = bk and ns.Store.Get(bk) or nil
  end
  if not e then
    -- Guild enemy (1.2.0: or a killer from the friends' book) who is not (yet) in the own book
    local g = Look.HasGuild() and Look.GCall("Get", key, "all")
    if type(g) == "table" and (g.kills or 0) > 0 then
      tt:AddLine(Look.HEX.tipLabel .. L.TIP_GUILDBOOK .. "|r " .. Look.HEX.tipText .. Fmt(L.GUILD_LINE_KILLED_GUILD, { kills = Look.GKills(g.kills) }) .. "|r")
    elseif type(g) == "table" and Look.ListedOnly(g) then
      local names = Look.ListedNames(g, tipNames)
      if #names > 0 then
        tt:AddLine(Look.HEX.tipListed .. L.TIP_GUILDBOOK .. "|r " .. Look.HEX.tipText .. Fmt(L.TIP_LISTED_BY, { names = Look.NameList(names, 2) }) .. "|r")
      end
    end
    -- 1.3.0: a victim of the rap sheet (not in the own book): "RAP SHEET: killed by you 3×, last yesterday"
    local Lg = ns.Ledger
    local on = Lg and Lg.Enabled and Lg.Enabled() and Lg.Victim
    local vk = on and guid and Lg.KeyOfGUID and Lg.KeyOfGUID(guid) or key
    local v = on and Lg.Victim(vk)
    if type(v) == "table" and guid and type(v.guid) == "string" and v.guid ~= guid then v = nil end
    if type(v) == "table" then
      tt:AddLine(Look.HEX.tipLabel .. L.TIP_IN_RECORD .. "|r " .. Look.HEX.tipText
        .. Fmt(L.TIP_RECORD_LINE, { times = Look.Times(v.n), time = Look.Ago(v.last) or "?" }) .. "|r")
    end
    return
  end
  tt:AddLine(TooltipText(e))
  local note = Look.NoteOf(e)
  if note ~= "" then tt:AddLine(Look.HEX.tipNote .. Fmt(L.TIP_NOTE, { note = note }) .. "|r", nil, nil, nil, true) end
end

local hooked = false
local function HookTooltip()
  if hooked then return end
  hooked = true
  local function safe(tt, data)
    local ok, err = pcall(OnTooltipUnit, tt, data)
    if not ok and Look.Setting("debug", false) and ns.Util.Print then ns.Util.Print("Tooltip: " .. tostring(err)) end
  end
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
     and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, safe)
  elseif GameTooltip and GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetUnit") then
    GameTooltip:HookScript("OnTooltipSetUnit", safe)
  end
end

------------------------------------------------------------------------
-- On-screen notice (a slip from the book in the middle of the screen)
------------------------------------------------------------------------
-- 1.3.0: no black strip any more: a narrow strip torn out of a page (texture "slip", tinted like the paper of the
-- theme), ink on it
local banner
local BANNER_W, BANNER_H, BANNER_Y = 352, 64, -310
-- 1.9.0 bounty: the notice "Bounty cashed" is taller (the sum large, two lines, the button); curH = the height now
local PAY_H = 106
local curH = BANNER_H
-- the strip of a dry remark (Humor.lua) hangs below the notice; wider than the slip: Humor fits its one line at
-- 11 or 10 pt, and the longest remark needs about 420 px at 10 pt (the ends of the slip fade, so it reads narrower)
local QUIP_GAP, QUIP_H, QUIP_W = 2, 22, 440
-- the stamp keeps its size of 1.2.2 (120 x 60: the longest stamp words of the 21 languages need its 96 px of text)
-- and sits on the right end of the slip, over its top edge (red ink on paper, readable on any ground)
local STAMP_W, STAMP_H, STAMP_X, STAMP_Y = 120, 60, 16, 14
local NAME_W, NAME_W_STAMP, NAME_X_STAMP = 300, 232, -36    -- name next to the stamp: shifted left, narrower
local NAME_Y, LINE_W = -20, 300
Extras.BANNER_SIZE = { w = BANNER_W, h = BANNER_H, quip = QUIP_GAP + QUIP_H }
local guildQueue = {}     -- waiting guild notices; the own notice always goes first
local GUILD_QUEUE_MAX = 3
-- waiting rap sheet notices (rank, awards): no cap, they are few (one per rank, one per award) and never repeat;
-- one kill gives at most two of them (see the end of the file)
local sheetQueue = {}
local NextGuild -- forward declaration
-- fixer 2 1.7.0 (JN-7): a slip pushed away waits in a place of its own, never in one of the guild queue's places
local pendingSlip
local function Waiting() return #guildQueue > 0 or #sheetQueue > 0 or pendingSlip ~= nil end

-- The class colour as ink on the slip: 30 % class colour in 70 % ink keeps a hint of the hue and stays readable
-- on paper even at 13 pt (the white of a priest becomes a dark grey; contrast guard in tests/ui/gesamtschau.lua)
Extras.SLIP_CLASS_SHARE = 0.3
function Extras.SlipInk(rgb)
  local ink = Look.INK
  if type(rgb) ~= "table" then return { ink[1], ink[2], ink[3] } end
  local a = Extras.SLIP_CLASS_SHARE
  return { rgb[1] * a + ink[1] * (1 - a), rgb[2] * a + ink[2] * (1 - a), rgb[3] * a + ink[3] * (1 - a) }
end

-- colours of kicker, name and line: ink on the slip
local function Colours()
  return Look.RED_INK, Look.INK, Look.INK
end

-- The quip strip of Humor.lua: built here in the style of the notice (Humor.lua takes banner.dnQuip as it is)
local function BuildQuip()
  local q = CreateFrame("Frame", nil, banner)
  q:SetSize(QUIP_W, QUIP_H)
  q:SetPoint("TOP", banner, "BOTTOM", 0, -QUIP_GAP)
  local _, _, line = Colours()
  local bg = q:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  Look.Skin(bg, "slip")
  local t = Look.TINT.slip or Look.TINT.paper
  Look.Tint(bg, t)
  q.bg = bg
  q.text = Look.Text(q, "body", 11, line)
  q.text:SetPoint("CENTER", 0, 0)
  q.text:SetWidth(QUIP_W - 10)
  q.text:SetWordWrap(false)
  q:Hide()
  banner.dnQuip = q
end

-- The name next to the stamp (also called by Humor.lua for its surprise stamp)
function Extras.NameBesideStamp(b, beside)
  b = b or banner
  if not (b and b.name) then return end
  b.name:ClearAllPoints()
  b.name:SetPoint("TOP", beside == false and 0 or NAME_X_STAMP, NAME_Y)
  b.name:SetWidth(beside == false and NAME_W or NAME_W_STAMP)
  -- a name fitted before (Humor's stamp comes after the notice) is fitted again to the new width
  if b.name.fit and type(b.name.full) == "string" then Look.FitText(b.name, b.name.full, Extras.FIT_NAME) end
end

-- Built once (at READY, see the end of the file): textures and fonts are set long before the first notice,
-- so the first notice looks like every later one
local function BuildBanner()
  banner = CreateFrame("Frame", "DeathNoteBanner", UIParent)
  banner:SetSize(BANNER_W, BANNER_H)
  banner:SetPoint("TOP", UIParent, "TOP", 0, BANNER_Y)   -- below the alarm popup (moves above it only when there is no room below, see further down)
  banner:SetClampedToScreen(true)
  banner:SetFrameStrata("HIGH")
  banner:EnableMouse(false)
  banner:SetAlpha(0)
  banner:Hide()
  local kickerC, nameC, lineC = Colours()
  -- Notices after the own death can be clicked (you are dead, it disturbs no fight):
  -- left click opens the killer or the case, right click closes
  -- Stop() does not fire OnFinished in the client: clean up after a click ourselves, else the click
  -- state stays and waiting guild notices never get their turn
  local function Dismiss(self)
    self.inAnim:Stop(); self.anim:Stop(); self:Hide(); self:SetAlpha(0)
    self.open, self.key, self.guild = nil, nil, false
    self:EnableMouse(false)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    if Waiting() then C_Timer.After(0.4, NextGuild) end
  end
  banner:SetScript("OnMouseUp", function(self, mouse)
    -- 1.6.4 move: on the sample of the placing mode a right click ends the mode
    if self.sample then
      if mouse == "RightButton" then Extras.SampleDone("click") end
      return
    end
    if not self.open then return end
    local open = self.open
    Dismiss(self)
    if mouse ~= "RightButton" then open() end
  end)
  -- hover over a clickable notice: the kicker turns full red, a tooltip says what the click does
  banner:SetScript("OnEnter", function(self)
    if not self.open then return end
    local c = Look.RED
    self.kicker:SetTextColor(c[1], c[2], c[3], 1)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText(self.tip and self.tip() or L.BANNER_TIP)   -- 1.5.0 scene: a guildmate's death may say "map"
    GameTooltip:Show()
  end)
  banner:SetScript("OnLeave", function(self)
    local c = Colours()
    self.kicker:SetTextColor(c[1], c[2], c[3], 1)
    GameTooltip:Hide()
  end)
  -- the slip: one texture with ragged ends that fade out; no edge, no fill around it
  local bg = banner:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  Look.Skin(bg, "slip")
  local t = Look.TINT.slip or Look.TINT.paper    -- a theme without its own slip tint colours it like its paper
  Look.Tint(bg, t)
  banner.bg = bg

  banner.kicker = Look.Text(banner, "body", 10, kickerC)
  banner.kicker:SetPoint("TOP", 0, -7)
  banner.kicker:SetWidth(LINE_W)
  banner.kicker:SetWordWrap(false)
  banner.name = Look.Text(banner, "head", 19, nameC)
  banner.name:SetPoint("TOP", 0, NAME_Y)
  banner.name:SetWidth(NAME_W)
  banner.name:SetWordWrap(false)
  banner.line = Look.Text(banner, "body", 10, lineC)
  banner.line:SetPoint("BOTTOM", 0, 7)
  banner.line:SetWidth(LINE_W)
  banner.line:SetWordWrap(false)

  -- the stamp hangs over the top right corner
  banner.stamp = banner:CreateTexture(nil, "OVERLAY")
  banner.stamp:SetSize(STAMP_W, STAMP_H)
  banner.stamp:SetPoint("TOPRIGHT", banner, "TOPRIGHT", STAMP_X, STAMP_Y)
  banner.stamp:SetAlpha(0.95)
  banner.stamp:Hide()
  -- stamp text for every language except German (on the empty frame)
  banner.stampText = Look.Text(banner, "title", 11, Look.STAMP_INK[1])
  banner.stampText:SetPoint("CENTER", banner.stamp, "CENTER", 0, 0)
  banner.stampText:SetWidth(STAMP_W - 24)
  banner.stampText:SetJustifyH("CENTER")
  banner.stampText:SetMaxLines(2)   -- (Extras.FitStamp sets the lines per text)
  banner.stampText:Hide()
  BuildQuip()

  -- Calm in and out, alpha only, never more opaque than the standing notice: the frame waits at alpha 0,
  -- fades in (0.3 s), then a second group stays 4.5 s and fades out (0.8 s). Each group ends on its final
  -- alpha, set by hand as well (clients without SetToFinalAlpha), so no frame flashes at full alpha.
  local gi = banner:CreateAnimationGroup()
  Look.AlphaAnim(gi, 0, 1, 0.3, 1)
  local g = banner:CreateAnimationGroup()
  Look.AlphaAnim(g, 1, 0, 0.8, 1, 4.5)   -- stay 4.5 s, then fade out
  if gi.SetToFinalAlpha then gi:SetToFinalAlpha(true) end
  if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end   -- no flash at alpha 1 at the end
  gi:SetScript("OnFinished", function()
    banner:SetAlpha(1)
    g:Play()
  end)
  g:SetScript("OnFinished", function()
    banner:Hide()
    banner:SetAlpha(0)
    banner.open = nil
    banner:EnableMouse(false)
    banner.guild = false
    banner.key = nil
    if Waiting() then C_Timer.After(0.4, NextGuild) end
  end)
  banner.inAnim, banner.anim = gi, g

  -- 1.6.4 move: dragged only as the sample of the placing mode (the notice itself stays click-through); the place
  -- is kept in notice.point
  banner:SetMovable(true)
  banner:RegisterForDrag("LeftButton")
  banner:SetScript("OnDragStart", function(self)
    if not self.sample or (InCombatLockdown and InCombatLockdown()) then return end
    self.moving = true
    self:StartMoving()
  end)
  banner:SetScript("OnDragStop", function(self)
    if not self.moving then return end
    Extras.EndBannerDrag()
    if ns.Place and ns.Place.Moved then pcall(ns.Place.Moved, "notice") end
  end)

  -- Name: keep it invisible for a moment, then fade in (alpha jumps back to 1 afterwards)
  local ng = banner.name:CreateAnimationGroup()
  Look.AlphaAnim(ng, 0, 0, 0.2, 1)
  Look.AlphaAnim(ng, 0, 1, 0.7, 2)
  banner.nameAnim = ng

  -- the stamp follows with a soft thud (a little larger than its place, never more opaque)
  local sg = banner.stamp:CreateAnimationGroup()
  Look.AlphaAnim(sg, 0, 0, 0.6, 1)
  Look.AlphaAnim(sg, 0, 0.95, 0.1, 2)
  Look.ScaleAnim(sg, 1.25, 1, 0.14, 2)
  banner.stampAnim = sg
  local tg = banner.stampText:CreateAnimationGroup()
  Look.AlphaAnim(tg, 0, 0, 0.6, 1)
  Look.AlphaAnim(tg, 0, 0.95, 0.1, 2)
  banner.stampTextAnim = tg

  -- measure once while hidden: every size of the ladders on a sample, so the fonts are set up before the
  -- first notice (the client measures a font string the same whether shown or not)
  local sample = "Mmmmmmmm Wwwwwwww"
  for _, p in ipairs({ { banner.name, Extras.FIT_NAME }, { banner.line, Extras.FIT_LINE }, { banner.stampText, Extras.FIT_STAMP } }) do
    local fs, sizes = p[1], p[2].sizes
    for i = #sizes, 1, -1 do Look.Font(fs, fs.fontKind, sizes[i], fs.fontFlags); fs:SetText(sample); pcall(fs.GetStringWidth, fs) end
    fs:SetText("")
  end
end
Extras.BuildBanner = function() if not banner then BuildBanner() end return banner end

-- The notice never lies on the alarm popup: when they overlap (larger alarm, moved popup), the notice
-- moves below the popup, and when there is no room there, above it.
-- All in UIParent units; both hang on UIParent, so its scale (e.g. 0.6) cancels out.
local GAP, STAMP_TOP = 10, STAMP_Y

-- 1.6.4 move: the place the player dragged the notice to (notice.point), computed from the kept point and the known
-- size (never measured: the notice is still hidden when it is placed, and a client may not measure hidden frames).
-- It is kept on the screen together with what belongs to it: the stamp over the top right corner, and with Humor on
-- the remark's strip below (wider than the slip). Returns the offset of its top centre from the top centre of the
-- screen (x, y), nil when there is none or it lies off the screen (then the default place of 1.6.3).
local ANCHOR = { TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 }, LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 },
  RIGHT = { 1, 0.5 }, BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 } }
Extras.EDGE = 16    -- less of the slip than this on the screen: off the screen
function Extras.HeldRect(W, H)
  local p, rp, hx, hy = Look.Point(Look.Setting("notice.point"))
  if not p then return nil end
  local a, q = ANCHOR[rp], ANCHOR[p]
  local l = W * a[1] + hx - BANNER_W * q[1]
  local b = H * a[2] + hy - curH * q[2]
  local e = Extras.EDGE
  if l + BANNER_W < e or l > W - e or b + curH < e or b > H - e then return nil end
  local strip = (ns.Humor and ns.Humor.On and ns.Humor.On()) and (QUIP_GAP + QUIP_H) or 0
  local side = strip > 0 and (QUIP_W - BANNER_W) / 2 or 0
  l = math.max(side, math.min(l, W - BANNER_W - math.max(side, STAMP_X)))
  b = math.max(strip, math.min(b, H - curH - STAMP_TOP))
  return l, b
end
local function HeldPlace(W, H)
  local l, b = Extras.HeldRect(W, H)
  if not l then return nil end
  return l + BANNER_W / 2 - W / 2, b + curH - H
end

function Extras.PlaceBanner()
  if not banner or banner.moving then return end
  local W, H = UIParent:GetWidth(), UIParent:GetHeight()
  local y = BANNER_Y
  local hx
  if type(W) == "number" and type(H) == "number" and not Look.Secret(W) and not Look.Secret(H) then
    local hy
    hx, hy = HeldPlace(W, H)
    if hx then y = hy end
    local cx = W / 2 + (hx or 0)
    local bl, br = cx - BANNER_W / 2, cx + BANNER_W / 2
    -- the strip of a dry remark hangs below the message
    local strip = (ns.Humor and ns.Humor.On and ns.Humor.On()) and (QUIP_GAP + QUIP_H) or 0
    -- design fix 1.6.0: the alarm, then the slip of a help call (it hangs below the alarm): the notice goes below
    -- each one it meets, above it only without room below
    local CU = ns.CallUI
    for _, rect in ipairs({ ns.Alert and ns.Alert.Rect or false, CU and CU.Rect or false }) do
      local l, b, r, t = nil, nil, nil, nil
      if rect then l, b, r, t = rect() end
      if l then
        local bt = H + y + STAMP_TOP
        local bb = H + y - curH - strip
        if l < br and r > bl and b < bt and t > bb then
          if b - GAP - STAMP_TOP - curH >= 0 then
            y = (b - GAP - STAMP_TOP) - H              -- below it
          else
            y = (t + GAP + curH + strip) - H       -- above it
          end
        end
      end
    end
  end
  if hx then
    -- a kept place: anchored at its top centre (the same spot, moved below or above the alarm when they meet)
    banner.y = nil
    banner:ClearAllPoints()
    banner:SetPoint("TOP", UIParent, "TOP", hx, y)
    return
  end
  if banner.y ~= y then
    banner.y = y
    banner:ClearAllPoints()
    banner:SetPoint("TOP", UIParent, "TOP", 0, y)
  end
end

-- 1.4.0 grudge: is the notice on the screen (whoever it shows)? The grudge notice waits for it after a death
function Extras.BannerBusy()
  return banner ~= nil and banner:IsShown() and not banner.sample and true or false
end

-- does the notice show this player right now?
function Extras.BannerShows(key)
  return banner ~= nil and banner:IsShown() and banner.key ~= nil and banner.key == key
end

---------------------------------------------------------------------------
-- 1.6.4 move: the sample of the placing mode (Place.lua): a notice with a made-up name that stays until the mode
-- ends, takes the mouse only for the drag and the right click, and says "Drag to move" on its own line
---------------------------------------------------------------------------
Extras.SAMPLE_NAME = "Grimmzahn"
Extras.SAMPLE_STAMP_ALPHA, Extras.SAMPLE_STRIP_ALPHA = 0.35, 0.6
function Extras.EndBannerDrag()
  if not (banner and banner.moving) then return end
  banner.moving = nil
  banner:StopMovingOrSizing()
  if banner.SetUserPlaced then pcall(banner.SetUserPlaced, banner, false) end
  local p, _, rp, x, y = banner:GetPoint(1)
  if p and ns.Store and ns.Store.Setting then ns.Store.Setting("notice.point", { p, rp, x, y }) end
  Extras.PlaceBanner()
end

function Extras.ShowSample()
  if not banner then BuildBanner() end
  Extras.PlainMode()
  -- a real notice on the screen gives way (waiting ones follow after the mode; a real one ends the mode)
  banner.inAnim:Stop(); banner.anim:Stop(); banner.stampAnim:Stop(); banner.stampTextAnim:Stop()
  if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(banner) then GameTooltip:Hide() end
  banner.sample = true
  banner.open, banner.key, banner.guild, banner.kind, banner.tip = nil, nil, false, nil, nil
  if banner.dnShare then banner.dnShare:Hide() end
  if banner.dnCatch then banner.dnCatch:Hide() end   -- 2.0.0 reach: the photo of a confirmed catch (RealmHonorUI.lua)
  if banner.dnQuip then banner.dnQuip:Hide() end
  banner.line:ClearAllPoints()
  banner.line:SetPoint("BOTTOM", 0, 7)
  banner.line:SetWidth(LINE_W)
  local kc, nc = Colours()
  banner.kicker:SetTextColor(kc[1], kc[2], kc[3], 1)
  -- the anchor's name in its head (a sample of the notice and one of the help call's slip look alike otherwise)
  Look.FitText(banner.kicker, Spaced(L.MOVE_NAME_NOTICE), Extras.FIT_KICKER)
  Extras.NameBesideStamp(banner, false)
  Look.FitText(banner.name, Extras.SAMPLE_NAME, Extras.FIT_NAME)
  banner.name:SetTextColor(nc[1], nc[2], nc[3], 1)
  Look.FitText(banner.line, L.MOVE_DRAG, Extras.FIT_LINE)
  -- the room the real notice needs: its stamp (faint, the frame without words) and, with Humor on, the remark's strip
  banner.stampText:Hide()
  local tex = StampImage("rache")
  if tex then
    Look.StampSkin(banner.stamp, Look.StampTex(STAMPS.rache.img, true) or tex, "stampNotice")
    banner.stamp:SetAlpha(Extras.SAMPLE_STAMP_ALPHA)
    banner.stamp:Show()
  else
    banner.stamp:Hide()
  end
  local q = banner.dnQuip
  if q and ns.Humor and ns.Humor.On and ns.Humor.On() then
    if q.text then q.text:SetText("") end
    q:SetAlpha(Extras.SAMPLE_STRIP_ALPHA)
    q:Show()
  end
  banner:EnableMouse(true)
  banner:SetAlpha(1)
  Extras.PlaceBanner()
  banner:Show()
  return true
end

function Extras.EndSample()
  if not (banner and banner.sample) then return end
  Extras.EndBannerDrag()
  banner.sample = nil
  banner.stamp:Hide()
  banner.stamp:SetAlpha(0.95)
  if banner.dnQuip then banner.dnQuip:Hide(); banner.dnQuip:SetAlpha(1) end
  banner:Hide()
  banner:SetAlpha(0)
  banner:EnableMouse(false)
  banner.open, banner.key, banner.guild = nil, nil, false
  if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(banner) then GameTooltip:Hide() end
  if Waiting() then C_Timer.After(0.4, NextGuild) end
end

function Extras.SampleShown() return banner ~= nil and banner.sample == true and banner:IsShown() end

function Extras.SampleDone(why)
  local P = ns.Place
  if P and P.Stop then pcall(P.Stop, why) end
  if banner and banner.sample then Extras.EndSample() end
end

function Extras.ResetPosition()
  if ns.Store and ns.Store.Setting then ns.Store.Setting("notice.point", nil) end
  if banner then banner.y = nil; Extras.PlaceBanner() end
end

local function Silence(key)
  if type(key) == "string" and ns.Alert and ns.Alert.Silence then ns.Alert.Silence(key) end
end

-- open: function for the click (only notices after the own death), else not clickable.
-- kicker is the unspaced text (1.2.0, spacing happens here); stamp: kind from STAMPS or nil
-- 1.3.0: the name steps 19, 16, 13 pt (300 px, 232 px next to the stamp); the line steps 10, 9 pt, and a line
-- given as { full, short } falls back to the short one (zone left out) before it would be cut;
-- the stamp text steps 11, 10, 9 pt on up to two lines, then three lines at 9 pt (no tooltip on the stamp:
-- the notice may come in combat, mouse off; "JAVNI / NEPRIJATELJ / BR. 1" in hrHR)
Extras.FIT_NAME, Extras.FIT_LINE = { sizes = { 19, 16, 13 }, kind = "head" }, { sizes = { 10, 9 } }   -- fix jk45: the name's own font, also after the sum of "Bounty cashed"
Extras.FIT_KICKER = { sizes = { 10, 9 } }
Extras.FIT_STAMP = { sizes = { 11, 10, 9 }, lines = 2, wrapFirst = true }
Extras.FIT_STAMP_LAST = { sizes = { 9 }, lines = 3 }
function Extras.FitStamp(fs, text)
  return Look.FitText(fs, text, Extras.FIT_STAMP) or Look.FitText(fs, text, Extras.FIT_STAMP_LAST)
end
local slipArgs                -- fixer 1.7.0: set by Extras.Slip for the one Banner call it makes
local function Banner(kicker, name, nameRGB, line, stamp, guild, key, open)
  local stampTex, stampText, st = StampImage(stamp)
  kicker = Spaced(kicker)
  if not banner then BuildBanner() end
  -- fixer 1.7.0 (JU-13): a slip (Extras.Slip) that stood for less than Extras.SLIP_KEEP seconds and is pushed away by a
  -- notice that does not wait (an own death, a revenge) goes back to the front of the queue and comes again after it.
  -- Only slips: every other notice behaves as in 1.6.4.
  local again = banner:IsShown() and not banner.sample and banner.slip
  if again and GetTime() - (banner.slipAt or 0) < Extras.SLIP_KEEP then
    -- one place: a second slip pushed away while one waits there is dropped (its chat line and list entry stay)
    if not pendingSlip then pendingSlip = banner.slip end
  end
  banner.slip, banner.slipAt = slipArgs, slipArgs and GetTime() or nil
  slipArgs = nil
  Extras.PlainMode()
  -- 1.6.4 move: a real notice ends the placing mode first (the sample goes, the notice comes as always)
  if banner.sample then Extras.SampleDone("notice") end
  -- the frame waits invisible: alpha 0 before it is shown, the fade brings it to 1
  banner.inAnim:Stop()
  banner.anim:Stop()
  banner.stampAnim:Stop()
  banner:SetAlpha(0)
  banner.guild = guild and true or false
  banner.key = key
  banner.kind = stamp
  banner.open = open
  banner.tip = nil
  banner:EnableMouse(open ~= nil)
  -- 1.5.0 share: the button "Show" of a payback notice goes with it, the line takes its place again
  if banner.dnShare then
    banner.dnShare:Hide()
    banner.line:ClearAllPoints()
    banner.line:SetPoint("BOTTOM", 0, 7)
    banner.line:SetWidth(LINE_W)
  end
  if banner.dnCatch then banner.dnCatch:Hide() end   -- 2.0.0 reach
  local kc = Colours()
  banner.kicker:SetTextColor(kc[1], kc[2], kc[3], 1)
  Look.FitText(banner.kicker, kicker, Extras.FIT_KICKER)
  -- with a stamp the name moves a bit to the left, so long names stay clear of it
  Extras.NameBesideStamp(banner, stampTex ~= nil)
  Look.FitText(banner.name, name, Extras.FIT_NAME)
  local c = nameRGB and nameRGB ~= Look.BONE and Extras.SlipInk(nameRGB) or Look.INK
  banner.name:SetTextColor(c[1], c[2], c[3], 1)
  if type(line) == "table" then
    if not Look.FitText(banner.line, line[1] or "", Extras.FIT_LINE) then Look.FitText(banner.line, line[2] or "", Extras.FIT_LINE) end
  else
    Look.FitText(banner.line, line or "", Extras.FIT_LINE)
  end
  Extras.PlaceBanner()
  banner:Show()
  banner.inAnim:Play()
  banner.nameAnim:Stop(); banner.nameAnim:Play()
  banner.stampTextAnim:Stop()
  if stampTex then
    Look.StampSkin(banner.stamp, stampTex, "stampNotice")
    banner.stamp:Show()
    banner.stampAnim:Play()
  else
    banner.stamp:Hide()
  end
  if stampText then
    local fs = banner.stampText
    Extras.FitStamp(fs, stampText)
    fs:SetTextColor(st.rgb[1], st.rgb[2], st.rgb[3], 0.95)
    if fs.SetRotation then pcall(fs.SetRotation, fs, math.rad(-st.ang)) end
    fs:Show()
    banner.stampTextAnim:Play()
  else
    banner.stampText:Hide()
  end
  -- one event, one window: no alarm popup for the same player next to it
  if key then Silence(key) end
  if ns.Humor then pcall(ns.Humor.OnBanner, banner, stamp, key, guild) end -- Humor: remark and stamp for the notice
end

------------------------------------------------------------------------
-- 1.9.0 bounty (K5): the notice "Bounty cashed": the slip of the other notices, taller. Kicker: the target; large in
-- red ink: the sum; then poster and helpers, the points of the kill (rap sheet on); the stamp BOUNTY CASHED; the button
-- "Announce in guild chat" while nothing went out for this kill; the coins (Look.Alarm "payday"); a dry remark (German
-- and English). It waits like every guild notice (queue), stands in the placing mode's place, a click opens
-- Bounties > Claims, a right click closes it. In combat it shows as every slip does; the button only asks Share.Send,
-- which refuses in combat and says so.
------------------------------------------------------------------------
Extras.PAY_H = PAY_H
Extras.FIT_SUM = { sizes = { 26, 22, 19 }, kind = "type" }   -- the type font: "100 249з" reads right in every script
Extras.FIT_PAY_LINE = { sizes = { 10, 9 } }
Extras.SAY_W, Extras.SAY_H = 150, 18
function Extras.PlainMode()
  if not banner or not banner.payday then return end
  banner.payday = nil
  curH = BANNER_H
  banner:SetHeight(BANNER_H)
  banner.line:ClearAllPoints()
  banner.line:SetPoint("BOTTOM", 0, 7)
  banner.line:SetWidth(LINE_W)
  banner.name:ClearAllPoints()
  banner.name:SetPoint("TOP", 0, NAME_Y)
  if banner.dnPay then banner.dnPay:Hide() end
  if banner.dnSay then banner.dnSay:Hide() end
end
function Extras.PaydayShown() return banner ~= nil and banner:IsShown() and banner.payday == true end
local function ShowPayday(spec)
  if type(spec) ~= "table" then return end
  -- like a slip (Extras.SlipNow): pushed away within SLIP_KEEP seconds, it comes back after the notice that pushed it
  slipArgs = { payday = spec }
  Banner(L.BANNER_PAYDAY_KICKER, spec.sum or "?", nil, spec.line or "", "payday", true, spec.key, spec.open)
  banner.payday = true
  curH = PAY_H
  banner:SetHeight(PAY_H)
  -- the kicker (PAYDAY), the sum large below it, then target and poster, helpers and points, and the button
  banner.name:ClearAllPoints()
  banner.name:SetPoint("TOP", NAME_X_STAMP, NAME_Y)
  Look.FitText(banner.name, spec.sum or "", Extras.FIT_SUM)
  local r = Look.RED_INK
  banner.name:SetTextColor(r[1], r[2], r[3], 1)
  if not banner.dnPay then
    banner.dnPay = Look.Text(banner, "body", 10, Look.INK)
    banner.dnPay:SetWordWrap(false)
  end
  local p = banner.dnPay
  banner.line:ClearAllPoints()
  banner.line:SetPoint("TOP", 0, -52)
  banner.line:SetWidth(LINE_W)
  Look.FitText(banner.line, spec.line or "", Extras.FIT_PAY_LINE)
  p:ClearAllPoints()
  p:SetPoint("TOP", banner.line, "BOTTOM", 0, -3)
  p:SetWidth(LINE_W)
  Look.FitText(p, spec.points or "", Extras.FIT_PAY_LINE)
  p:SetShown(spec.points ~= nil and spec.points ~= "")
  local b = banner.dnSay
  -- fix jk46: asked again when it shows (the line may have gone out while the notice waited in the queue)
  local done = false
  if spec.said then local ok, r = pcall(spec.said); done = ok and r == true end
  if spec.say and not done and ns.UI and ns.UI.Kit and ns.UI.Kit.InkButton then
    if not b then
      b = ns.UI.Kit.InkButton(banner, "", Extras.SAY_W, Extras.SAY_H)
      b:SetPoint("BOTTOM", 0, 6)
      -- while the mouse is on it, the notice stays
      b:HookScript("OnEnter", function()
        if banner.anim and banner.anim:IsPlaying() then banner.anim:Stop(); banner:SetAlpha(1); b.paused = true end
      end)
      b:HookScript("OnLeave", function()
        if b.paused then b.paused = nil; if banner.anim then banner.anim:Play() end end
      end)
      banner.dnSay = b
    end
    b:SetLabel(L.ACT_PAYDAY_SAY)
    b.fn = function()
      local ok, done = pcall(spec.say)
      if ok and done then b:Hide() end
    end
    b:Show()
  elseif b then
    b:Hide()
  end
  Extras.PlaceBanner()
  Look.Alarm("payday")
  if ns.Humor and ns.Humor.Payday then pcall(ns.Humor.Payday, banner) end
end
Extras.ShowPayday = ShowPayday
-- the button of the notice on the screen goes when its kill was announced (the other way, or after a reload)
function Extras.PaydaySaid(key)
  if banner and banner.payday and banner.key == key and banner.dnSay then banner.dnSay:Hide() end
end

local function OnDeath(death, key)
  if not ready or type(death) ~= "table" then return end
  if not Look.Setting("deathMessage", true) then return end
  if death.kind ~= "pvp" then return end
  local S = ns.Store
  if key then
    local e = S.Get(key)
    if not e then return end
    local name = Look.Name(e)
    local r, g, b = Look.ClassRGB(e.class)
    local rgb = { r, g, b }
    local function open() if ns.UI and ns.UI.ShowEnemy then ns.UI.ShowEnemy(key) end end
    if death.sure == false or e.status == "suspect" then
      Banner(L.BANNER_SUSPECT, name, rgb, L.BANNER_SUSPECT_LINE, nil, false, key, open)
    elseif (e.kills or 0) <= 1 then
      Banner(L.BANNER_NEW, name, rgb, L.BANNER_NEW_LINE, nil, false, key, open)
    else
      local rank = S.Rank(key)
      Banner(L.BANNER_AGAIN, name, rgb, Fmt(L.BANNER_AGAIN_LINE, { count = e.kills }),
             rank == 1 and "nr1" or nil, false, key, open)
    end
    -- accomplices are in the book now too and mostly still in sight: no popup for them either
    local others = death.others
    if type(others) ~= "table" and type(e.deaths) == "table" and e.deaths[1] and e.deaths[1].t == death.t then
      others = e.deaths[1].others
    end
    if type(others) == "table" then
      for i = 1, #others do Silence(others[i]) end
    end
  else
    local n = type(death.candidates) == "table" and #death.candidates or 0
    if n > 0 then
      Banner(L.BANNER_UNCLEAR, Fmt(L.BANNER_CANDIDATES, { count = n }), nil, L.BANNER_UNCLEAR_LINE, nil,
             false, nil, function() if ns.UI and ns.UI.ShowCase then ns.UI.ShowCase(death) end end)
    end
  end
end

local function OnRevenge(key)
  if not ready then return end
  local e = key and ns.Store.Get(key)
  if not e then return end
  local r, g, b = Look.ClassRGB(e.class)
  -- 1.3.0: the second line is the standing ("Score 1 : 1 · even") while the rap sheet is on
  local stand = Look.StandLine and Look.StandLine(e)
  local line = stand and Fmt(L.STAND_LINE, { score = stand }) or Fmt(L.BANNER_REVENGE_LINE, { count = e.revenge or 1 })
  Banner(L.BANNER_REVENGE, Look.Name(e), { r, g, b }, line, "rache", false, key)
  -- 1.5.0 share: the button "Show" (switch share.revengeButton, off by default)
  if ns.ShareUI and ns.ShareUI.OnRevenge then pcall(ns.ShareUI.OnRevenge, banner, key, line, Extras.FIT_LINE) end
  Look.Alarm("revenge")
end

-- 1.2.1: a revenge noted by hand was taken back: if its notice is still up, it goes away
local function OnRevengeUndone(key)
  if not (banner and banner:IsShown() and banner.key == key and banner.kind == "rache") then return end
  banner.inAnim:Stop(); banner.anim:Stop(); banner:Hide(); banner:SetAlpha(0)
  banner.open, banner.key, banner.kind, banner.guild = nil, nil, nil, false
  banner:EnableMouse(false)
  if Waiting() then C_Timer.After(0.4, NextGuild) end
end

-- 1.2.1: a guildmate or friend took down a killer who is in the own book: a chat line and the short
-- sound of the revenge notice, no window (if he is also a hit list target, only the taken-down notice comes)
local function OnAvenged(key, char, t)
  if not ready or type(key) ~= "string" or Look.Secret(key) or type(char) ~= "string" or Look.Secret(char) then return end
  local e = ns.Store.Get(key)
  local name = e and Look.Name(e) or (key:match("^([^%-]+)") or key)
  if ns.Util and ns.Util.Print then ns.Util.Print(Fmt(L.CHAT_AVENGED, { name = Look.First(char), killer = name })) end
  Look.Alarm("revenge")
end

-- A guildmate (1.2.0: or friend) was just killed: "first name" large, below it
-- "killed by <name> · <zone>"
local function ShowGuild(tat, key, src)
  local g = Look.GCall("Get", key, "all")
  local killer = g and Look.Name(g) or (type(key) == "string" and (key:match("^([^%-]+)") or key)) or "?"
  local by = Fmt(L.BANNER_KILLED_BY, { name = killer })
  local line = { Look.Join(by, type(tat.zone) == "string" and tat.zone or nil), by }
  -- 1.5.0 scene: a click shows the spot on the map once it came (message L, right after the kill), else the killer
  -- in Guild & Friends; the tooltip says which
  local open
  if ns.SceneMap and ns.Scene then
    open = function()
      if ns.Scene.ValidSpot(tat.mapID, tat.x, tat.y) then ns.SceneMap.Show(tat, tat)
      elseif ns.UI and ns.UI.ShowGuildEnemy then ns.UI.ShowGuildEnemy(key, src) end
    end
  end
  Banner(src == "friends" and L.BANNER_FRIENDS or L.BANNER_GUILD, Look.First(tat.victim), Look.BONE, line, nil, true,
         type(key) == "string" and key or nil, open)
  if banner and open then
    banner.tip = function() return ns.Scene.ValidSpot(tat.mapID, tat.x, tat.y) and L.SCENE_SHOW or L.BANNER_TIP end
  end
end

-- A hit list target was taken down (1.2.0): name large, below it who and when, stamp
local function ShowBagged(key, char, t)
  local h = Look.GCall("Hunt", key, "all")
  local name = h and Look.Name(h) or (key:match("^([^%-]+)") or key)
  local rgb
  if h then local r, g, b = Look.ClassRGB(h.class); rgb = { r, g, b } end
  local line = Fmt(L.BANNER_BAGGED, { name = Look.First(char), time = Look.Ago(t) })
  Banner(L.BANNER_HUNT, name, rgb, line, "hunt", true, key)
end

-- rap sheet notices wait in combat and while the first-start dialog of a new installation is unanswered
local function Holding() return ns.Start and ns.Start.Holding and ns.Start.Holding() end
local function SheetHeld() return (InCombatLockdown and InCombatLockdown()) or Holding() end
-- 1.6.4 move: the sample of the placing mode is no notice: a real one does not wait for it (it ends the mode)
local function Busy() return banner ~= nil and banner:IsShown() and not banner.sample end
local function NextSheet()
  if #sheetQueue == 0 or Busy() or SheetHeld() then return end
  local n = table.remove(sheetQueue, 1)
  -- 1.9.0 overview: a rank or notch notice carries its stamp, a click (open) and a sound of the stock
  Banner(n[1], n[2], nil, n[3] or "", n[4], false, nil, n[5])
  if n[6] then Look.Alarm(n[6]) end
  if n[7] then local ok, err = pcall(n[7], banner); if not ok and ns.ReportError then ns.ReportError(err) end end
end

-- waiting notices: { function, arguments ... }; guild notices first, then the rap sheet's
NextGuild = function()
  if Busy() then return end
  if pendingSlip then
    local a = pendingSlip
    pendingSlip = nil
    -- 1.9.0 bounty: the notice "Bounty cashed" comes back the same way as a slip
    if a.payday then Extras.ShowPayday(a.payday) else Extras.SlipNow(a[1], a[2], a[3], a[4], a[5], a[6]) end
    return
  end
  local q = table.remove(guildQueue, 1)
  if q then q[1](q[2], q[3], q[4], q[5], q[6]); return end
  NextSheet()
end

local function Later(fn, a, b, c, d, e)
  if Busy() then
    if #guildQueue < GUILD_QUEUE_MAX then guildQueue[#guildQueue + 1] = { fn, a, b, c, d, e } end
    return
  end
  fn(a, b, c, d, e)
end

-- 1.6.0 feud: a notice on the slip for another file (FeudUI.lua: a claim on an own bounty); waits like a guild notice.
-- open: function for a click on it, or nil
Extras.SLIP_KEEP = 2
function Extras.SlipNow(k, n, c, l, ky, open)
  slipArgs = { k, n, c, l, ky, open }
  Banner(k, n, c, l, nil, true, ky, open)
end
function Extras.Slip(kicker, name, rgb, line, key, open)
  if not ready then return end
  Later(function(k, n, c, l, ky) Extras.SlipNow(k, n, c, l, ky, open) end, kicker, name, rgb, line, key)
end

-- 1.9.0 bounty: the notice of a cashed bounty, queued behind a notice on the screen
function Extras.Payday(spec)
  if not ready then return false end
  Later(ShowPayday, spec)
  return true
end

local function OnGuildKill(tat, key, src)
  if not ready or type(tat) ~= "table" or not Look.HasGuild() then return end
  if Look.GuildSetting("announce") ~= true then return end
  if type(tat.victim) ~= "string" or Look.Secret(tat.victim) or tat.victim == "" then return end
  if tat.victim == Look.Me() then return end      -- the own death has its own notice
  Later(ShowGuild, tat, key, src)
end

-- One event, one window: the own killing blow on a killer from the own book already has the
-- revenge notice; then no second one. If the revenge notice does not show him (e.g. pardoned, 1.2.0 fix),
-- the taken-down notice comes. Own switch guild.announceHunt (1.2.0 fix: none before).
local function OnBagged(key, char, t, src)
  if not ready or type(key) ~= "string" or Look.Secret(key) or type(char) ~= "string" or type(t) ~= "number" then return end
  if Look.GuildSetting("announceHunt") == false then return end
  if src == "self" and Extras.BannerShows(key) then return end
  Later(ShowBagged, key, char, t)
end

-- New targets of others on the hit list (1.2.0): one line for several ("3 new targets").
-- 1.2.0: releases from the friends' book name the releaser with his full name (a friend listed
-- without surname is bound provisionally: the player sees who it really is)
-- 1.2.0: new releases from guild and friends come as one chat line, not as a window (the list shows
-- them, the alarm reports the target when it shows up). If the one target is in sight right now: the normal alarm.
local function ChatNew(count, key, by, src, one)
  local h = Look.GCall("Hunt", key, "all")
  local who = src == "friends" and by or Look.First(by)
  local text
  if count <= 1 and h then
    text = Look.Join(Look.Name(h), Fmt(L.HUNT_LINE_BY, { names = who }), type(h.why) == "string" and h.why ~= "" and h.why or nil)
  else
    text = Look.Join(Fmt(L.BANNER_NEW_HUNTS, { count = count }), L.BANNER_NEW_HUNTS_LINE,
                     one and Fmt(L.HUNT_LINE_BY, { names = who }) or nil)
  end
  if ns.Util and ns.Util.Print then ns.Util.Print(text) end
end

local function OnNewHunt(count, key, by, src, one, list)
  if not ready or type(count) ~= "number" or count < 1 or type(key) ~= "string" or type(by) ~= "string" then return end
  if type(list) ~= "table" or #list == 0 then list = { { key = key, by = by, src = src } } end
  -- every new target in sight gets the normal alarm (its own switch "warn"), whatever "announce" says;
  -- the rest goes into the one chat line
  local rest = {}
  local T, A = ns.Tracker, ns.Alert
  for i = 1, #list do
    local x = list[i]
    local shown = false
    if type(x) == "table" and type(x.key) == "string" and T and T.UnitFor and A and A.GuildSpotted then
      local ok, unit = pcall(T.UnitFor, x.key)
      if ok and type(unit) == "string" and not Look.Secret(unit) then
        A.GuildSpotted(x.key, unit, "other", "hunt")
        shown = A.Shows and A.Shows(x.key) or false
      end
    end
    if not shown and type(x) == "table" and type(x.key) == "string" and type(x.by) == "string" then rest[#rest + 1] = x end
  end
  if #rest == 0 or Look.GuildSetting("announceHunt") == false then return end
  local same = true
  for i = 2, #rest do if rest[i].by ~= rest[1].by then same = false; break end end
  if #rest == #list then same = one == true end
  ChatNew(#rest, rest[1].key, rest[1].by, rest[1].src, same)
end

------------------------------------------------------------------------
-- 1.3.0 rap sheet: a chat line after an own kill (switch ledger.chat), notices for a new rank and for awards. The
-- notices are data for the notice above (kicker, name, line); its look stays its own. They never come in combat (they
-- wait for its end, like the greeting) nor before the first-start dialog of a new installation is answered, and they
-- queue behind a notice on screen, in a queue of their own without a cap (nothing gets lost).
-- One kill gives at most two notices: the new rank, and the awards (one award: its name and condition; several: one
-- notice "n awards" naming them in its line, and a chat line naming them all).
------------------------------------------------------------------------
-- 1.9.0 overview: stamp (a kind of STAMPS), open (function for the click) and sound (a kind for Look.Alarm) are optional
-- 2.0.0 reach: dress(banner) puts something of its own on the notice once it is up (RealmHonorUI.lua: a photo)
function Extras.Notice(kicker, name, line, stamp, open, sound, dress)
  if type(name) ~= "string" or name == "" then return end
  sheetQueue[#sheetQueue + 1] = { kicker, name, line, stamp, open, sound, dress }
  NextSheet()
end
local function FlushNotices()
  if #sheetQueue == 0 or SheetHeld() then return end
  NextGuild()
end
ns:RegisterEvent("PLAYER_REGEN_ENABLED", FlushNotices)
-- the first-start dialog has asked: Start.lua builds the notice then (Extras.BuildBanner); waiting notices follow
do
  local build = Extras.BuildBanner
  if build then Extras.BuildBanner = function(...) local b = build(...); FlushNotices(); return b end end
end

-- The events of one kill fire one after the other in the same frame (Ledger.lua: AWARD for each award, then
-- OWN_KILL, then REPUTE_RANK): collected here and handed over one frame later as at most two notices
local batch
local function SendBatch()
  local b = batch
  batch = nil
  if not b then return end
  if b.rank then Extras.Notice(b.rank[1], b.rank[2], b.rank[3], b.rank[4], b.rank[5], b.rank[6]) end
  local n = #b.awards
  if n == 1 then
    Extras.Notice(L.BANNER_AWARD, b.awards[1][1], b.awards[1][2])
  elseif n > 1 then
    local names = {}
    for i = 1, n do names[i] = b.awards[i][1] end
    local head, title, line, chat
    if ns.Humor and ns.Humor.Awards then head, title, line, chat = ns.Humor.Awards(n, names) end
    if chat and ns.Util and ns.Util.Print then ns.Util.Print(chat) end
    Extras.Notice(head or L.BANNER_AWARD, title or names[1], line)
  end
end
local function Batch()
  if not batch then
    batch = { awards = {} }
    if C_Timer and C_Timer.After then C_Timer.After(0, SendBatch) end
  end
  return batch
end

-- "Rap sheet: Grimm Bart, Level 34 (yellow). +3 Honour." (a group kill: "... With your group.")
local function OnOwnKill(key, row)
  if not ready or type(row) ~= "table" or Look.Setting("ledger.chat", true) == false then return end
  if not (Look.KillPoints and Look.BandWord and ns.Util and ns.Util.Print) then return end
  local level = type(row.vl) == "number" and Fmt(L.POSTER_LEVEL, { level = row.vl }) or L.ALERT_LEVEL_UNKNOWN
  local line = Fmt(L.CHAT_OWN_KILL, { name = tostring(row.name or "?"), level = level, band = Look.BandWord(row.band),
    points = Look.KillPoints(row) })
  -- 1.3.1: a group member's killing blow, you took part (flag o)
  -- the gap between the two sentences comes from the language file (none after a full-width full stop)
  if type(row.f) == "string" and row.f:find("o", 1, true) then
    line = Fmt(L.CHAT_KILL_WITH_GROUP, { line = line, group = L.KILL_WITH_GROUP })
  end
  -- 1.9.0 overview: the way to the next rank (or notch) at the end of the line
  local okNext, nxt = pcall(Extras.NextChat, line)
  if okNext and type(nxt) == "string" then line = nxt end
  ns.Util.Print(line)
end

------------------------------------------------------------------------
-- 1.9.0 overview: the rank as an event (stamp PROMOTED, the gong of the stock, a click opens the Rap Sheet, a chat
-- line), the notches above the top tier, and the way to the next step in the kill's chat line and the minimap tooltip
------------------------------------------------------------------------
Extras.RANK_SOUND = "rank"      -- Look.Alarm kind: the stock's gong, else silent
-- "noch 125 Punkte bis Streiter" / "noch 101 Punkte bis zur nächsten Kerbe" for the repute now; nil without the rap sheet
function Extras.NextLine(r)
  local Lg, Rk = ns.Ledger, ns.Ranks
  if not (Lg and Rk) then return nil end
  r = r or Lg.Repute()
  if type(r) ~= "table" then return nil end
  if r.next and r.nextTier then
    local name = Lg.NextRankName() or Fmt(L.RECORD_RANK_N, { tier = r.nextTier })
    return Fmt(L.RECORD_NEXT, { points = math.floor(r.next), rank = name })
  end
  if r.notchNext then return Fmt(L.RECORD_NEXT_NOTCH, { points = math.floor(r.notchNext) }) end
  return nil
end
-- the kill's chat line with "Noch 103 bis Streiter." at its end (the gap comes from the language file)
function Extras.NextChat(line)
  local Lg, Rk = ns.Ledger, ns.Ranks
  if not (Lg and Rk and Lg.Enabled and Lg.Enabled()) then return line end
  local r = Lg.Repute()
  if r.next and r.nextTier then
    -- a language without rank names says "Rank 2" (the line "Rank 2 · Path: none" would stand in the sentence)
    local name = Lg.NextRankName() or Fmt(L.RECORD_RANK_N, { tier = r.nextTier })
    return Fmt(L.CHAT_KILL_NEXT, { line = line, points = math.floor(r.next), rank = name })
  elseif r.notchNext then
    return Fmt(L.CHAT_KILL_NEXT_NOTCH, { line = line, points = math.floor(r.notchNext) })
  end
  return line
end
-- "Rang 10 · Weg: Jagd · 3 Kerben" (the notches only above the top tier, from the first on)
function Extras.RankLine(tier, path, notch)
  local Rk = ns.Ranks
  local line = Fmt(L.REPUTE_LINE, { tier = tier, path = Rk.PathWord(path) })
  if type(notch) == "number" and notch > 0 then line = Look.Join(line, Fmt(L.REPUTE_NOTCHES, { count = notch })) end
  return line
end
local function OpenRecord()
  if ns.UI and ns.UI.ShowRecord then ns.UI.ShowRecord() end
end
-- "Neuer Rang: Duellant (Rang 6 · Weg: Ehre)."; a language without rank names: "Neuer Rang: Rang 6 · Weg: Ehre."
local function RankChat(key, keyPlain, named, title, line)
  if Look.Setting("ledger.chat", true) == false or not (ns.Util and ns.Util.Print) then return end
  if named then ns.Util.Print(Fmt(L[key], { rank = title, line = line }))
  else ns.Util.Print(Fmt(L[keyPlain], { line = line })) end
end

local rankAt
local function OnRank(tier, path)
  if not ready or not ns.Ranks then return end
  rankAt = GetTime()
  local Rk = ns.Ranks
  local title = Rk.Title(tier, path)
  local line = Extras.RankLine(tier, path)
  local nxt = Extras.NextLine()
  local named = Rk.Name(tier, path) ~= nil
  -- the third line says the way on; the rank line before it where there is room (a name stands above it)
  local third = nxt and (named and { Look.Join(line, nxt), nxt } or nxt) or (named and line or nil)
  Batch().rank = { L.BANNER_RANK, title, third, "promoted", OpenRecord, Extras.RANK_SOUND }
  RankChat("CHAT_RANK", "CHAT_RANK_PLAIN", named, title, line)
end

-- a new notch above the top tier: the same look as a new rank, its own stamp
local function OnNotch(notch, oldNotch, path)
  if not ready or not ns.Ranks or type(notch) ~= "number" then return end
  local Rk = ns.Ranks
  local r = ns.Ledger and ns.Ledger.Repute() or {}
  local tier = tonumber(r.tier) or Rk.MAX_TIER
  path = r.path or path
  local title = Rk.Title(tier, path)
  local line = Extras.RankLine(tier, path, notch)
  local nxt = Extras.NextLine(r)
  local named = Rk.Name(tier, path) ~= nil
  local third = named and { Look.Join(line, nxt), line } or { Look.Join(Fmt(L.REPUTE_NOTCHES, { count = notch }), nxt), Fmt(L.REPUTE_NOTCHES, { count = notch }) }
  Batch().rank = { L.BANNER_NOTCH, title, third, "notch", OpenRecord, Extras.RANK_SOUND }
  RankChat("CHAT_NOTCH", "CHAT_NOTCH_PLAIN", named, title, line)
end

-- a new path without a new rank: a chat line (the rank's name changes with it from rank 3 on)
local function OnPath(path, oldPath, tier)
  if not ready or not ns.Ranks or type(path) ~= "string" or Look.Setting("ledger.chat", true) == false then return end
  if rankAt and GetTime() == rankAt then return end      -- came with a new rank: the notice says it
  if ns.Util and ns.Util.Print then
    ns.Util.Print(Fmt(L.CHAT_PATH, { path = ns.Ranks.PathWord(path), rank = ns.Ranks.Title(tier, path) }))
  end
end

-- the award's name and condition live in Humor.lua (German and English); other languages have no awards to show
local function OnAward(id)
  if not ready or not (ns.Humor and ns.Humor.Award) then return end
  local name, cond = ns.Humor.Award(id)
  -- 1.6.0 deaths: the awards for dying have their words in every language (Fates.lua)
  if not name and ns.Fates and ns.Fates.AwardText then name, cond = ns.Fates.AwardText(id) end
  if name then local a = Batch().awards; a[#a + 1] = { name, cond } end
end

ns:On("OWN_KILL", OnOwnKill)
ns:On("REPUTE_RANK", OnRank)
ns:On("REPUTE_PATH", OnPath)
ns:On("REPUTE_NOTCH", OnNotch)
ns:On("AWARD", OnAward)

ns:On("READY", function()
  ready = true
  HookTooltip()
  -- 1.3.0: build the notice now, hidden, so its first appearance equals every later one. On a new installation
  -- the first-start dialog may still switch language and cover: then Start.lua builds it once it has asked
  -- (a notice before that builds it on its own, Banner)
  local Start = ns.Start
  if Start and Start.Holding and Start.Holding() then return end
  if not banner then BuildBanner() end
end)
ns:On("DEATH_RECORDED", OnDeath)
ns:On("REVENGE", OnRevenge)
ns:On("REVENGE_UNDONE", OnRevengeUndone)
ns:On("AVENGED", OnAvenged)
ns:On("GUILD_KILL", OnGuildKill)
ns:On("HUNT_BAGGED", OnBagged)
ns:On("HUNT_NEW", OnNewHunt)

------------------------------------------------------------------------
-- 1.10.0 debts: the notices "Bounty due" (the poster: you owe Anna 50g) and "Paid out" (the shooter: Bert paid you).
-- The frame of "Bounty cashed" (the sum large in red ink, the line, a small line, one button), their own stamps and
-- kicker, a sound of the stock (DebtUI.lua chooses it: the gong for "due", the coins for "paid out"). Never in combat,
-- never in an instance or battleground and not before the first-start dialog is answered: such a notice waits (one place
-- per kind, the newer one takes it) and comes after the fight or in the open world. On the screen it waits in the queue
-- like every guild notice, stands in the placing mode's place, a click opens what spec.open says, a right click closes
-- it. Pushed away within SLIP_KEEP seconds it comes back as a plain slip (kicker, sum, line).
------------------------------------------------------------------------
STAMPS.due = { img = "nr1", key = "STAMP_DUE", ang = -8, rgb = Look.STAMP_INK[1], text = true }
STAMPS.paidout = { img = "hunt", key = "STAMP_PAIDOUT", ang = 7, rgb = Look.STAMP_INK[1], text = true }
Extras.DEBT_KINDS = { "due", "paidout" }
Extras.FIT_DEBT_LAST = { sizes = { 8 } }                                  -- fix O4: the last form in smaller type
Extras.FIT_DEBT_TWO = { sizes = { 9, 8 }, lines = 2, wrapFirst = true }   -- and then on two lines
local debtHeld = {}
function Extras.DebtHeld()
  if InCombatLockdown and InCombatLockdown() then return true end
  if Holding() then return true end
  local U = ns.Util
  return U and U.IsOpenWorld and not U.IsOpenWorld() or false
end
local function ShowDebt(spec)
  if type(spec) ~= "table" then return end
  slipArgs = { spec.kicker, spec.sum or "?", nil, spec.line or "", spec.key, spec.open }
  Banner(spec.kicker, spec.sum or "?", nil, type(spec.line) == "table" and (spec.line[2] or "") or (spec.line or ""),
    spec.kind, true, spec.key, spec.open)
  banner.payday = true
  banner.debt = spec.kind
  curH = PAY_H
  banner:SetHeight(PAY_H)
  banner.name:ClearAllPoints()
  banner.name:SetPoint("TOP", NAME_X_STAMP, NAME_Y)
  Look.FitText(banner.name, spec.sum or "", Extras.FIT_SUM)
  local r = Look.RED_INK
  banner.name:SetTextColor(r[1], r[2], r[3], 1)
  if not banner.dnPay then
    banner.dnPay = Look.Text(banner, "body", 10, Look.INK)
    banner.dnPay:SetWordWrap(false)
  end
  local p = banner.dnPay
  banner.line:ClearAllPoints()
  banner.line:SetPoint("TOP", 0, -52)
  banner.line:SetWidth(LINE_W)
  -- a line given as { full, short, ... } falls back form by form before it would be cut (a long target name); fix O4:
  -- the last form may go down to Extras.FIT_DEBT_LAST (smaller type) and then onto a second line (the small line
  -- below gives way): the core sentence is never cut
  local forms = type(spec.line) == "table" and spec.line or { spec.line or "" }
  local done = false
  for _, s in ipairs(forms) do
    if Look.FitText(banner.line, s or "", Extras.FIT_PAY_LINE) then done = true; break end
  end
  local twoLines = false
  if not done then
    local last = forms[#forms] or ""
    done = Look.FitText(banner.line, last, Extras.FIT_DEBT_LAST)
    if not done then Look.FitText(banner.line, last, Extras.FIT_DEBT_TWO); twoLines = true end
  end
  p:ClearAllPoints()
  p:SetPoint("TOP", banner.line, "BOTTOM", 0, -3)
  p:SetWidth(LINE_W)
  Look.FitText(p, spec.small or "", Extras.FIT_PAY_LINE)
  p:SetShown(spec.small ~= nil and spec.small ~= "" and not twoLines)
  local b = banner.dnSay
  if spec.button and ns.UI and ns.UI.Kit and ns.UI.Kit.InkButton then
    if not b then
      b = ns.UI.Kit.InkButton(banner, "", Extras.SAY_W, Extras.SAY_H)
      b:SetPoint("BOTTOM", 0, 6)
      b:HookScript("OnEnter", function()
        if banner.anim and banner.anim:IsPlaying() then banner.anim:Stop(); banner:SetAlpha(1); b.paused = true end
      end)
      b:HookScript("OnLeave", function()
        if b.paused then b.paused = nil; if banner.anim then banner.anim:Play() end end
      end)
      banner.dnSay = b
    end
    b:SetLabel(spec.button[1])
    local fn = spec.button[2]
    b.fn = function() pcall(fn) end
    b:Show()
  elseif b then
    b:Hide()
  end
  Extras.PlaceBanner()
  if spec.sound then Look.Alarm(spec.sound) end
  if spec.quip and banner.dnQuip and banner.dnQuip.text then
    Look.FitText(banner.dnQuip.text, spec.quip, { sizes = { 11, 10 } })
    banner.dnQuip:Show()
  end
end
Extras.ShowDebt = ShowDebt
-- spec = { kind = "due" | "paidout", kicker, sum, line, small, key, open, button = { text, fn }, sound, quip }
function Extras.Debt(spec)
  if not ready or type(spec) ~= "table" then return false end
  if Extras.DebtHeld() then
    -- fix L5: a waiting notice of the same kind takes the new one in (spec.merge), else the newer one takes the place
    local k = spec.kind or "due"
    local old = debtHeld[k]
    local merged = old and type(spec.merge) == "function" and spec.merge(old) or nil
    debtHeld[k] = type(merged) == "table" and merged or spec
    return true
  end
  Later(ShowDebt, spec)
  return true
end
function Extras.DebtWaiting(kind) return debtHeld[kind] end
function Extras.DebtRelease()
  if not ready or Extras.DebtHeld() then return false end
  local any = false
  for _, k in ipairs(Extras.DEBT_KINDS) do
    local s = debtHeld[k]
    if s then debtHeld[k] = nil; any = true; Later(ShowDebt, s) end
  end
  return any
end
local function DebtSoon()
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(1, function() pcall(Extras.DebtRelease) end) else pcall(Extras.DebtRelease) end
end
ns:RegisterEvent("PLAYER_REGEN_ENABLED", DebtSoon)
ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", DebtSoon)
ns:RegisterEvent("PLAYER_ENTERING_WORLD", DebtSoon)
-- every other notice clears the mark of a debt notice (the stock's notices call Extras.PlainMode first)
do
  local plain = Extras.PlainMode
  function Extras.PlainMode()
    if banner then banner.debt = nil end
    return plain()
  end
end

------------------------------------------------------------------------
-- 1.10.0 announce: the notice board's notice (Notice.lua builds what it says, here it is shown). The slip of the other
-- notices, as tall as "Bounty cashed": the kicker (BOUNTY or the hit list's word), the gold large in red ink (a call:
-- the target's name in the name's font), the sentence ("Anna puts 50g on Grimm Bart", { full, short }), a second line
-- (in your book / level and last seen / the biggest one), and two small buttons: "Into my book" (not when he is in it)
-- and "Bid too" (BountyUI.OpenPost). It waits like every guild notice (queue), stands where /dn move put the notices,
-- comes back when a notice without a queue pushes it away within two seconds, a click opens Bounties > Posted (a call:
-- the hit list), a right click closes it. The quiet sound of the stock (the quill), no new file.
------------------------------------------------------------------------
Extras.FIT_BOARD_BIG = { sizes = { 26, 22, 19 }, kind = "type" }
Extras.FIT_BOARD_NAME = { sizes = { 19, 16, 13 }, kind = "head" }
Extras.FIT_BOARD_LINE = { sizes = { 10, 9 } }
Extras.FIT_BOARD_LINE2 = { sizes = { 10, 9 }, lines = 2, wrapFirst = true, must = true }
Extras.BOARD_BTN_W, Extras.BOARD_BTN_H = 110, 18
local function BoardHide()
  if not banner then return end
  if banner.dnBoardInfo then banner.dnBoardInfo:Hide() end
  if banner.dnBoardAdopt then banner.dnBoardAdopt:Hide() end
  if banner.dnBoardBid then banner.dnBoardBid:Hide() end
end
do
  -- every other notice takes the slip back to its plain form (Banner calls Extras.PlainMode first)
  local plain = Extras.PlainMode
  Extras.PlainMode = function(...)
    if banner and banner.board then
      banner.board = nil
      BoardHide()
      curH = BANNER_H
      banner:SetHeight(BANNER_H)
      banner.line:ClearAllPoints()
      banner.line:SetPoint("BOTTOM", 0, 7)
      banner.line:SetWidth(LINE_W)
      banner.name:ClearAllPoints()
      banner.name:SetPoint("TOP", 0, NAME_Y)
    end
    return plain(...)
  end
end
local function BoardButton(field, label, fn, x)
  local b = banner[field]
  if not (ns.UI and ns.UI.Kit and ns.UI.Kit.InkButton) then return nil end
  if not b then
    b = ns.UI.Kit.InkButton(banner, "", Extras.BOARD_BTN_W, Extras.BOARD_BTN_H)
    -- while the mouse is on it, the notice stays
    b:HookScript("OnEnter", function()
      if banner.anim and banner.anim:IsPlaying() then banner.anim:Stop(); banner:SetAlpha(1); b.paused = true end
    end)
    b:HookScript("OnLeave", function()
      if b.paused then b.paused = nil; if banner.anim then banner.anim:Play() end end
    end)
    banner[field] = b
  end
  b:ClearAllPoints()
  b:SetPoint("BOTTOM", x, 6)
  b:SetLabel(label)
  b.fn = function()
    local ok, err = pcall(fn)
    if not ok and ns.ReportError then ns.ReportError(err) end
    b:Hide()
  end
  b:Show()
  return b
end
local function ShowBoard(spec)
  if type(spec) ~= "table" then return end
  -- like a slip: pushed away within SLIP_KEEP seconds, it comes back after the notice that pushed it (Extras.ShowPayday)
  slipArgs = { payday = spec }
  -- no key: the alarm for the same player stays possible (he in sight weighs more than the notice about him)
  Banner(spec.kicker or "", "", nil, "", nil, true, nil, spec.open)
  banner.board = true
  curH = PAY_H
  banner:SetHeight(PAY_H)
  banner.name:ClearAllPoints()
  banner.name:SetPoint("TOP", 0, NAME_Y)
  banner.name:SetWidth(NAME_W)
  if spec.gold then
    Look.FitText(banner.name, spec.big or "", Extras.FIT_BOARD_BIG)
    local r = Look.RED_INK
    banner.name:SetTextColor(r[1], r[2], r[3], 1)
  else
    Look.FitText(banner.name, spec.big or "", Extras.FIT_BOARD_NAME)
    local c = Look.INK
    banner.name:SetTextColor(c[1], c[2], c[3], 1)
  end
  banner.line:ClearAllPoints()
  banner.line:SetPoint("TOP", 0, -50)
  banner.line:SetWidth(LINE_W)
  local line = spec.line or ""
  local full, short = line, line
  if type(line) == "table" then full, short = line[1] or "", line[2] or line[1] or "" end
  -- the sentence is never cut (fix after the pictures: a long name and a call with gold): the whole one, the short one,
  -- last the short one on two lines; then the second line gives way (its room is taken)
  local two = false
  if not Look.FitText(banner.line, full, Extras.FIT_BOARD_LINE) and not Look.FitText(banner.line, short, Extras.FIT_BOARD_LINE) then
    Look.FitText(banner.line, short, Extras.FIT_BOARD_LINE2)
    two = true
  end
  if not banner.dnBoardInfo then
    banner.dnBoardInfo = Look.Text(banner, "body", 10, Look.INK)
    banner.dnBoardInfo:SetWordWrap(false)
  end
  local p = banner.dnBoardInfo
  p:ClearAllPoints()
  p:SetPoint("TOP", banner.line, "BOTTOM", 0, -3)
  p:SetWidth(LINE_W)
  -- fix O4 (hunt 1.10.0): the second line is never cut either: { full, short } (level and last seen, then the level), and
  -- without buttons below it (the notice for several) it may take two lines
  local info, infoShort = spec.info, spec.info
  if type(info) == "table" then info, infoShort = info[1], info[2] or info[1] end
  info, infoShort = type(info) == "string" and info or "", type(infoShort) == "string" and infoShort or ""
  if not Look.FitText(p, info, Extras.FIT_BOARD_LINE) and not Look.FitText(p, infoShort, Extras.FIT_BOARD_LINE)
    and not (spec.adopt or spec.bid) and not two then
    Look.FitText(p, infoShort, Extras.FIT_BOARD_LINE2)
  end
  p:SetShown(not two and info ~= "")
  -- the two small buttons (only out of combat matters not: they are no secure buttons; the notice never comes in combat)
  local both = spec.adopt and spec.bid
  if spec.adopt then BoardButton("dnBoardAdopt", L.ACT_TO_OWN_BOOK, spec.adopt, both and -60 or 0)
  elseif banner.dnBoardAdopt then banner.dnBoardAdopt:Hide() end
  if spec.bid then BoardButton("dnBoardBid", L.AN_ACT_BID, spec.bid, both and 60 or 0)
  elseif banner.dnBoardBid then banner.dnBoardBid:Hide() end
  Extras.PlaceBanner()
  Look.Alarm("quiet")
end
Extras.ShowBoard = ShowBoard
do
  -- a board notice pushed away comes back through the same door as "Bounty cashed" (NextGuild asks Extras.ShowPayday)
  local pay = Extras.ShowPayday
  Extras.ShowPayday = function(spec, ...)
    if type(spec) == "table" and spec.board then return ShowBoard(spec) end
    return pay(spec, ...)
  end
end
-- is a notice on the screen (or are notices waiting)? Notice.lua then tries again a moment later
function Extras.BoardBusy()
  if not ready then return true end
  if Holding() then return true end
  return Busy() or Waiting()
end
function Extras.Board(spec)
  if not ready or type(spec) ~= "table" then return false end
  Later(ShowBoard, spec)
  return true
end
function Extras.BoardShown() return banner ~= nil and banner:IsShown() and banner.board == true end
do
  -- the hit list's chat line of 1.2.0 ("3 new targets ...") stays only while the notice board is off or missing
  local chatNew = ChatNew
  ChatNew = function(...)
    local N = ns.Notice
    if N and N.TakesHunts then
      local ok, takes = pcall(N.TakesHunts)
      if ok and takes then return end
    end
    return chatNew(...)
  end
end
