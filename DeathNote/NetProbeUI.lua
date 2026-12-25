-- DeathNote - NetProbeUI.lua (1.11.0 net)
-- The window of /dn probe net for testers: one button per step, the result of today and of the last earlier day beside
-- it, below it what to do next; the button "Result" shows one line per step and the suggestion. The test itself is
-- NetProbe.lua. Built on first use; no OnUpdate. Closing it (button, Esc) leaves the channel.

local ADDON, ns = ...
local Look, Net = ns.Look, ns.NetProbe
local L, Fmt = ns.L, ns.F
if type(Net) ~= "table" or type(Look) ~= "table" then return end

local NU = {}
ns.NetProbeUI = NU

NU.W, NU.H = 440, 482
NU.ROW_H, NU.BTN_W, NU.COL_W = 25, 226, 80
NU.FIT_HEAD = { sizes = { 22, 19, 16 } }
NU.FIT_ONE = { sizes = { 11, 10, 9 } }
NU.FIT_LINE = { sizes = { 10, 9 } }
NU.FIT_NOTE = { sizes = { 11, 10, 9 }, lines = 4, wrapFirst = true }
NU.FIT_TWO = { sizes = { 11, 10, 9 }, lines = 2, wrapFirst = true }

local RES_KEY = { go = "NP_GO", no = "NP_NO", unclear = "NP_UNCLEAR" }
local WHY_KEY = { noack = "NP_WHY_NOACK", oneway = "NP_WHY_ONEWAY", firstday = "NP_WHY_FIRST", target = "NP_WHY_TARGET" }
local CODE_WHY = { code = true, refused = true, join = true }
local STATE_KEY = { combat = "NP_ST_COMBAT", instance = "NP_ST_INSTANCE", reload = "NP_ST_RELOAD", zone = "NP_ST_ZONE" }
local SWITCH_KEY = { green = "NP_GREEN", yellow = "NP_YELLOW", red = "NP_RED", open = "NP_OPEN" }
local HINTS = { [3] = true, [5] = true, [7] = true, [9] = true, [10] = true, [11] = true }

local W
local lastStep          -- the step pressed last: its result stands in the note

local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end
function NU.StepName(i) return i .. "  " .. L["NP_S" .. i] end
function NU.Hint(i) return Fmt(L["NP_H" .. i], { button = L.NP_PASS }) end

-- why a step is not "works", in words, or nil; the technical rest (Raw) stands in the tooltip and the report
function NU.Why(step, r)
  if not r or not r.why then return nil end
  if r.why == "states" then
    local list = {}
    for _, s in ipairs(Net.StatesLeft()) do list[#list + 1] = L[STATE_KEY[s]] end
    return #list > 0 and Fmt(L.NP_WHY_STATES, { list = table.concat(list, ", ") }) or nil
  end
  if WHY_KEY[r.why] then return L[WHY_KEY[r.why]] end
  if CODE_WHY[r.why] then return Fmt(L.NP_WHY_CODE, { code = r.info or r.why }) end
end
local function Raw(r)
  if not r or CODE_WHY[r.why] then return nil end
  local why = r.why and not WHY_KEY[r.why] and r.why ~= "states" and r.why or nil
  return why and r.info and (why .. ": " .. r.info) or why or r.info
end

local function Cell(fs, r)
  Look.FitText(fs, r and L[RES_KEY[r.res]] or "\226\128\147", NU.FIT_ONE)
  if r and r.res == "no" then fs:SetTextColor(C(Look.RED_INK))
  else fs:SetTextColor(C(Look.INK, r and r.res == "go" and 1 or 0.75)) end
end

-- the first step without a measured result (12 is only a measurement on the side)
local function NextStep()
  for i = 1, 11 do
    if (Net.Best(i)) == "unclear" then return i end
  end
end

function NU.Note()
  local busy = Net.Busy()
  if busy then return Fmt(L.NP_BUSY, { step = NU.StepName(busy) }) end
  local parts = {}
  local r = lastStep and Net.Result(lastStep)
  if r then
    parts[1] = NU.StepName(lastStep) .. ": " .. L[RES_KEY[r.res]] .. "."
    local why = NU.Why(lastStep, r)
    if why then parts[2] = why end
  else
    parts[1] = L.NP_INTRO
  end
  -- an open step keeps its own hint, else on to the next one
  local n = r and r.res == "unclear" and lastStep or NextStep()
  if n and n ~= lastStep then parts[#parts + 1] = Fmt(L.NP_NEXT, { step = NU.StepName(n) }) end
  if n and HINTS[n] then parts[#parts + 1] = NU.Hint(n) end
  return table.concat(parts, " ")
end

local function StepTip(self)
  local lines = {}
  if HINTS[self.step] then lines[1] = NU.Hint(self.step) end
  local r = Net.Result(self.step)
  local why = NU.Why(self.step, r)
  if why then lines[#lines + 1] = why end
  lines[#lines + 1] = Raw(r)
  if #lines == 0 then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(NU.StepName(self.step), Look.BONE[1], Look.BONE[2], Look.BONE[3], 1, true)
  for _, s in ipairs(lines) do GameTooltip:AddLine(s, Look.BONE[1], Look.BONE[2], Look.BONE[3], true) end
  GameTooltip:Show()
end
local function TipOff() GameTooltip:Hide() end

local function Line(parent, y, size, h)
  local fs = Look.Text(parent, "body", size, Look.INK)
  fs:SetPoint("TOPLEFT", 20, y)
  fs:SetWidth(NU.W - 40)
  fs:SetJustifyH("LEFT")
  local hit = CreateFrame("Frame", nil, parent)
  hit:SetPoint("TOPLEFT", 20, y)
  hit:SetSize(NU.W - 40, h)
  Look.TipIfCut(hit, fs)
  return fs
end

local function Build()
  local Kit = ns.UI.Kit
  W = CreateFrame("Frame", "DeathNoteNetProbe", UIParent)
  W:SetSize(NU.W, NU.H)
  W:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  W:SetFrameStrata("DIALOG")
  W:SetClampedToScreen(true)
  W:EnableMouse(true)
  W:SetMovable(true)
  W:RegisterForDrag("LeftButton")
  W:SetScript("OnDragStart", function(self) self:StartMoving() end)
  W:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.SetUserPlaced then pcall(self.SetUserPlaced, self, false) end
  end)
  W:Hide()
  local bg = W:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  Look.Skin(bg, "paper")
  Kit.Shadow(W, 4, 5, 0.5)
  W.head = Look.Text(W, "head", 22, Look.INK)
  W.head:SetPoint("TOP", 0, -10)
  W.head:SetWidth(NU.W - 40)
  Kit.Rule(W, -40, 20, 20, 0.7)

  -- page 1: the steps
  local S = CreateFrame("Frame", nil, W)
  S:SetAllPoints()
  W.steps = S
  local x1 = 20 + NU.BTN_W + 10
  local x2 = x1 + NU.COL_W + 4
  local function col(x, y)
    local fs = Look.Text(S, "body", 11, Look.INK)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetWidth(NU.COL_W)
    fs:SetJustifyH("LEFT")
    return fs
  end
  local function hover(fs)
    local hit = CreateFrame("Frame", nil, S)
    hit:SetAllPoints(fs)
    Look.TipIfCut(hit, fs)
  end
  S.today, S.earlier = col(x1, -46), col(x2, -46)
  hover(S.today); hover(S.earlier)
  S.rows = {}
  for i = 1, Net.STEPS do
    local y = -64 - (i - 1) * NU.ROW_H
    local b = Kit.InkButton(S, "", NU.BTN_W, 22, function()
      if Net.Step(i) then lastStep = i end
      NU.Fill()
    end)
    b:SetPoint("TOPLEFT", 20, y)
    b.step = i
    b:HookScript("OnEnter", StepTip)
    b:HookScript("OnLeave", TipOff)
    local r = { button = b, today = col(x1, y - 4), earlier = col(x2, y - 4) }
    hover(r.today); hover(r.earlier)
    S.rows[i] = r
  end
  S.pass = Kit.InkButton(S, "", NU.BTN_W, 22, function()
    if Net.Password() then lastStep = 9 end
    NU.Fill()
  end)
  S.pass:SetPoint("TOPLEFT", 20, -368)
  S.channel = Look.Text(S, "body", 11, Look.INK)
  S.channel:SetPoint("TOPLEFT", x1, -372)
  S.channel:SetWidth(NU.COL_W * 2 + 4)
  S.channel:SetJustifyH("LEFT")
  hover(S.channel)
  S.note = Line(S, -396, 11, 52)

  -- page 2: the result
  local R = CreateFrame("Frame", nil, W)
  R:SetAllPoints()
  R:Hide()
  W.report = R
  R.lines = {}
  for i = 1, Net.STEPS do R.lines[i] = Line(R, -52 - (i - 1) * 24, 10, 14) end
  R.switch = Line(R, -350, 11, 28)
  R.suggest = Line(R, -386, 11, 28)

  W.flip = Kit.InkButton(W, "", 120, 22, function()
    W.showReport = not W.showReport
    NU.Fill()
  end)
  W.flip:SetPoint("BOTTOMLEFT", 20, 8)
  W.close = Kit.InkButton(W, "", 120, 22, function() W:Hide() end)
  W.close:SetPoint("BOTTOMRIGHT", -20, 8)
  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then special[#special + 1] = "DeathNoteNetProbe" end
  -- hiding the whole interface (Alt+Z) is no closing: the window itself stays shown then
  W:SetScript("OnHide", function(self) if not self:IsShown() then Net.Close() end end)
end

function NU.Fill()
  if not W then return end
  L, Fmt = ns.L, ns.F
  Look.FitText(W.head, L.NP_HEAD, NU.FIT_HEAD)
  W.close:SetLabel(L.SHARE_CLOSE)
  W.flip:SetLabel(W.showReport and L.NP_BACK or L.NP_RESULT)
  W.steps:SetShown(not W.showReport)
  W.report:SetShown(W.showReport and true or false)
  if W.showReport then
    for i, fs in ipairs(W.report.lines) do
      local res, _, day = Net.Best(i)
      local r = day and Net.Result(i, day) or Net.Result(i)
      local why = NU.Why(i, r)
      local s = NU.StepName(i) .. ": " .. L[RES_KEY[res]]
      if why then s = s .. ". " .. why end
      local raw = Raw(r)
      if raw then s = s .. " (" .. raw .. ")" end
      Look.FitText(fs, s, NU.FIT_LINE)
      fs:SetTextColor(C(res == "no" and Look.RED_INK or Look.INK, 1))
    end
    Look.FitText(W.report.switch, L[SWITCH_KEY[Net.Suggest()]], NU.FIT_TWO)
    Look.FitText(W.report.suggest, L.NP_SUGGEST, NU.FIT_TWO)
    return
  end
  local S = W.steps
  local early = Net.EarlierDay()
  Look.FitText(S.today, L.NP_TODAY, NU.FIT_ONE)
  Look.FitText(S.earlier, early or L.NP_EARLIER, NU.FIT_ONE)
  for i, r in ipairs(S.rows) do
    r.button:SetLabel(NU.StepName(i))
    r.button:SetAlpha(Net.Busy() and 0.5 or 1)
    Cell(r.today, Net.Result(i))
    Cell(r.earlier, early and Net.Result(i, early))
  end
  S.pass:SetLabel(L.NP_PASS)
  S.pass:SetAlpha(Net.Busy() and 0.5 or 1)
  local name, id = Net.Channel()
  Look.FitText(S.channel, name and Fmt(L.NP_CHANNEL, { name = name, id = id or "?" }) or L.NP_NOCHANNEL, NU.FIT_ONE)
  Look.FitText(S.note, NU.Note(), NU.FIT_NOTE)
end

function NU.Show()
  if not W then Build() end
  if not W:IsShown() then lastStep, W.showReport = nil, false end
  W:Show()
  W:Raise()
  NU.Fill()
end
function NU.Frame() return W end

ns:On("NETPROBE_UPDATED", function() if W and W:IsShown() then NU.Fill() end end)
