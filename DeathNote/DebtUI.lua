local ADDON, ns = ...

-- 1.10.0 debts: what the player sees of the debts (Debt.lua holds the data and the rules).
--   Bounty due    the poster's notice after a kill on his bounty (D1): the sum large, "Anna took down Grimm Bart. You owe
--                 Anna 50g.", who was there, the button "Show debts". Claims of one moment (a login) make one notice.
--   Paid out      the shooter's notice once the poster paid (D4.1): "Bert paid you 50g for Grimm Bart".
--   Settled       the payer's small slip after a payment (D4.2), and a chat line when the book booked it by itself.
--   Heard         guild and friends: one quiet chat line under the news switch (D4.3).
--   Reminder      once per session after the login, not in combat: "Open bounty debts: Anna 50g, Bert 80g" (D2.5).
--   Mailbox       a small bar of its own next to the mail window: "Pay bounty: Anna 50g" fills in the letter (D3).
-- Lines for the minimap tooltip, the own file and the sheets of the bounties. Switches: debt.notice (the notices and the
-- slip), debt.remind (the reminder), both on by default (House Rules, sheet Guild).

local Look = ns.Look
local L, Fmt = ns.L, ns.F

local DU = {}
ns.DebtUI = DU

DU.DUE_DELAY = 3          -- seconds the claims of one moment are collected for one notice (a login, a group kill)
DU.PAIDOUT_DELAY = 1.5    -- seconds "paid" waits for the receipt P that names the way
DU.REMIND_DELAY = 25      -- seconds after the login (the greeting of the book comes first)
DU.MAIL_SHOWN = 3         -- debts shown at the mailbox
DU.SETTLED_MARK = 30      -- seconds the row of a settled debt carries the stamp word

local NONE = {}
local function Str(v) return type(v) == "string" and not Look.Secret(v) and v ~= "" and v or nil end
local function Num(v)
  if Look.Secret(v) then return nil end
  v = tonumber(v)
  if not v or v ~= v or v == math.huge or v == -math.huge then return nil end
  return v
end
local function Gold(g)
  local k = ns.UI and ns.UI.Kit
  g = math.max(0, math.floor(Num(g) or 0))
  return (k and k.GF and k.GF.Gold) and k.GF.Gold(g) or Fmt(L.MONEY_GOLD, { count = g })
end
local function First(s) return Str(s) and Look.First(s) or "?" end
local function Print(s) if ns.Util and ns.Util.Print then ns.Util.Print(s) end end
local function Target(x)
  local n = Str(x.name)
  if n then return n end
  local k = Str(x.key)
  return k and (k:gsub("%-", " ")) or "?"
end
local function NoticeOn() return Look.Setting("debt.notice", true) ~= false end
local function RemindOn() return Look.Setting("debt.remind", true) ~= false end
local function After(s, fn)
  local A = _G.C_Timer and _G.C_Timer.After
  if A then A(s, fn) else fn() end
end
local function Safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
end
local function Refresh()
  local k = ns.UI and ns.UI.Kit
  if k and k.Refresh then pcall(k.Refresh) end
end
DU.Gold = Gold

-- a dry remark (German and English, Humor.lua's switch "Dry remarks"): nil without one
local function Quip(pool)
  local H = ns.Humor
  if not (H and H.On and H.Pick and H.On()) then return nil end
  local ok, q = pcall(H.Pick, pool)
  return ok and Str(q) or nil
end
DU.Quip = Quip

local function ShowClaims(x)
  local FD = ns.FeudUI
  if FD and FD.ShowClaims then FD.ShowClaims(x) end
end
DU.ShowClaims = ShowClaims

---------------------------------------------------------------------------
-- D1: Bounty due
---------------------------------------------------------------------------
-- does the notice take the place of the old slip "Bounty due"? (FeudUI.lua asks before its slip)
function DU.TakesClaim()
  local X = ns.Extras
  return NoticeOn() and X ~= nil and X.Debt ~= nil
end

-- the spec of the notice for the claims of one moment (still open ones only)
function DU.DueSpec(list)
  local open = {}
  for _, c in ipairs(type(list) == "table" and list or NONE) do
    if type(c) == "table" and c.state == "open" then open[#open + 1] = c end
  end
  if #open == 0 then return nil end
  local sum, people, seen = 0, 0, {}
  for _, c in ipairs(open) do
    sum = sum + math.max(0, math.floor(Num(c.g) or 0))
    local b = tostring(c.by)
    if not seen[b] then seen[b] = true; people = people + 1 end
  end
  local c = open[1]
  local line, small
  if #open == 1 then
    -- the long form, and the debt alone when a long target name would cut it
    line = { Fmt(L.DEBT_DUE_LINE, { name = First(c.by), target = Target(c), gold = Gold(c.g) }),
      Fmt(L.DEBT_CHAT_TRADE, { name = First(c.by), gold = Gold(c.g) }) }
    local FD = ns.FeudUI
    small = FD and FD.WithLine and FD.WithLine(Str(c.key), Str(c.by), Num(c.t)) or nil
  else
    line = Fmt(L.DEBT_DUE_MANY, { count = #open, people = people, gold = Gold(sum) })
    local names = {}
    for i = 1, math.min(#open, 4) do names[i] = First(open[i].by) .. " " .. Gold(open[i].g) end
    small = table.concat(names, "  \194\183  ")
    if #open > 4 then small = Fmt(L.NAMES_PLUS, { name = small, count = #open - 4 }) end
  end
  -- 2.0.0 reach bounty: only debts of bounties in reach: straight to the oldest one, where it is paid
  local reach = ns.RealmBountyUI ~= nil
  for _, x in ipairs(open) do if x.via ~= "realm" then reach = false end end
  local show = function() if reach then ns.RealmBountyUI.OpenClaim(c) else ShowClaims() end end
  -- fix L5: a notice that waits (combat, instance) takes the next one in: claims and sum of both, one notice
  local spec = { kind = "due", kicker = L.DEBT_DUE_KICKER, sum = Gold(sum), line = line, small = small, key = Str(c.key),
    open = show, button = { L.DEBT_SHOW, show }, sound = "rank",
    quip = Quip("debtDue"), count = #open, claims = open }
  spec.merge = function(old)
    local all = {}
    for _, x in ipairs(type(old) == "table" and type(old.claims) == "table" and old.claims or NONE) do all[#all + 1] = x end
    for _, x in ipairs(open) do
      local dup = false
      for _, y in ipairs(all) do if y == x then dup = true; break end end
      if not dup then all[#all + 1] = x end
    end
    table.sort(all, function(a, b) return (Num(a.t) or 0) < (Num(b.t) or 0) end)
    return DU.DueSpec(all)
  end
  return spec
end

local dueWait
function DU.OnClaimNew(c)
  if type(c) ~= "table" or not DU.TakesClaim() then return end
  if dueWait then dueWait[#dueWait + 1] = c; return end
  dueWait = { c }
  After(DU.DUE_DELAY, Safe(function()
    local list = dueWait
    dueWait = nil
    local spec = DU.DueSpec(list)
    if spec then ns.Extras.Debt(spec) end
  end))
end
ns:On("CLAIM_NEW", Safe(DU.OnClaimNew))

---------------------------------------------------------------------------
-- D4.1: Paid out (the shooter)
---------------------------------------------------------------------------
local shown = setmetatable({}, { __mode = "k" })
-- "Anna", "Anna +2": the first and how many more (distinct)
local function Several(list, fn)
  local out, seen = {}, {}
  for _, x in ipairs(list) do
    local v = fn(x)
    if v and not seen[v] then seen[v] = true; out[#out + 1] = v end
  end
  if #out == 0 then return "?" end
  if #out == 1 then return out[1] end
  return Fmt(L.NAMES_PLUS, { name = out[1], count = #out - 1 })
end
DU.Several = Several
-- fix L8: the records paid in one moment (the receipts of a login, one letter over several debts) make one notice
function DU.PaidOutSpec(x)
  local list = type(x) == "table" and x.state == nil and x or { x }
  local paid = {}
  for _, y in ipairs(list) do if type(y) == "table" and y.state == "paid" then paid[#paid + 1] = y end end
  if #paid == 0 then return nil end
  x = paid[1]
  local sum, mail = 0, false
  for _, y in ipairs(paid) do sum = sum + math.max(0, math.floor(Num(y.g) or 0)); if y.how == "mail" then mail = true end end
  local who = Several(paid, function(y) return First(y.owner) end)
  -- fix O4: the short form without the target before the core sentence would be cut
  local line = { Fmt(L.DEBT_PAIDOUT_LINE, { name = who, gold = Gold(sum), target = Several(paid, Target) }),
    Fmt(L.DEBT_PAIDOUT_SHORT, { name = who, gold = Gold(sum) }) }
  local small = mail and L.DEBT_PAIDOUT_MAIL or nil
  local open = function()
    if x.via == "realm" and ns.RealmBountyUI then ns.RealmBountyUI.OpenEarned(x); return end
    local BU = ns.BountyUI
    if BU and BU.ShowCashed then BU.ShowCashed({ key = x.key, by = x.char, t = x.t }) end
  end
  return { kind = "paidout", kicker = L.DEBT_PAIDOUT_KICKER, sum = Gold(sum), line = line, small = small, records = paid,
    merge = function(old) local all = {}; for _, y in ipairs(old.records or NONE) do all[#all + 1] = y end
      for _, y in ipairs(paid) do all[#all + 1] = y end; return DU.PaidOutSpec(all) end,
    key = Str(x.key), open = open, sound = "payday", quip = Quip("debtPaidOut") }
end
local paidWait
function DU.OnEarnedPaid(x)
  if type(x) ~= "table" or shown[x] or not NoticeOn() then return end
  shown[x] = true
  if paidWait then paidWait[#paidWait + 1] = x; return end
  paidWait = { x }
  After(DU.PAIDOUT_DELAY, Safe(function()
    local list = paidWait
    paidWait = nil
    local X = ns.Extras
    local spec = DU.PaidOutSpec(list)
    if spec and X and X.Debt then X.Debt(spec) end
  end))
end
ns:On("EARNED_CHANGED", Safe(function(x, old)
  if type(x) == "table" and x.state == "paid" and old ~= "paid" then DU.OnEarnedPaid(x) end
  if type(x) == "table" and x.state ~= "paid" then shown[x] = nil end
end))
ns:On("DEBT_RECEIVED", Safe(function(x)
  -- (2.0.0 reach bounty: "Received" clicked by the player himself: he knows, the sheet carries the stamp)
  if not (x.via == "realm" and x.how == "hand") then DU.OnEarnedPaid(x) end
  Refresh()
end))

---------------------------------------------------------------------------
-- D4.2: Settled (the payer)
---------------------------------------------------------------------------
local HOW_WORD = { mail = "DEBT_HOW_MAIL", trade = "DEBT_HOW_TRADE", hand = "DEBT_HOW_HAND" }
DU.HOW_WORD = HOW_WORD
-- fix JN6: what "paid" did to the own bounty (Claim.lua fires CLAIM_SETTLED before DEBT_PAID)
local settledInfo = setmetatable({}, { __mode = "k" })
ns:On("CLAIM_SETTLED", function(c, took, later)
  if type(c) == "table" then settledInfo[c] = { took = took == true, later = Str(later) } end
end)
-- fix L8: the payments of one moment (one letter over three debts) give one chat line and one slip with the sum
DU.SETTLED_DELAY = 0.2
function DU.Settled(list, how)
  if type(list) ~= "table" or #list == 0 then return end
  local sum = 0
  for _, c in ipairs(list) do sum = sum + math.max(0, math.floor(Num(c.g) or 0)) end
  local gold = Gold(sum)
  local name = Several(list, function(c) return First(c.by) end)
  local target = Several(list, Target)
  -- booked by the book itself: one chat line with the way and the way back; fix JN6: and what became of the own
  -- bounty (taken back; another own char's: guild and friends drop it at that char's next login), as the line of a
  -- payment by hand says it (FeudUI.OnSettled stays silent for mail and trade)
  if how == "mail" or how == "trade" then
    local text = Fmt(L.DEBT_CHAT_BOOKED, { way = L[HOW_WORD[how]], gold = gold, name = name, target = target,
      button = L.ACT_REOPEN })
    local took, later = {}, {}
    for _, c in ipairs(list) do
      local s = settledInfo[c]
      if s and s.took then
        took[#took + 1] = c
        if s.later then later[#later + 1] = s.later end
      end
    end
    if #took > 0 then text = text .. " " .. Fmt(L.CHAT_BOUNTY_OFF, { name = Several(took, Target) }) end
    if #later > 0 then text = text .. " " .. Fmt(L.DEBT_CHAT_LATER, { char = Several(later, First) }) end
    Print(text)
  end
  local X = ns.Extras
  if NoticeOn() and X and X.Slip then
    local line = Fmt(L.DEBT_SETTLED_LINE, { gold = gold, name = name })
    local q = Quip("debtSettled")
    X.Slip(L.DEBT_SETTLED_KICKER, target, nil, q and { line .. " " .. q, line } or line, Str(list[1].key), function() ShowClaims() end)
  end
  Refresh()
end
local settledWait
function DU.OnPaid(c, how)
  if type(c) ~= "table" then return end
  if settledWait and settledWait.how == how then settledWait.list[#settledWait.list + 1] = c; return end
  local w = { how = how, list = { c } }
  settledWait = w
  After(DU.SETTLED_DELAY, Safe(function()
    if settledWait == w then settledWait = nil end
    DU.Settled(w.list, w.how)
  end))
end
ns:On("DEBT_PAID", Safe(DU.OnPaid))
-- the row of a debt paid just now carries the stamp word (FeudUI.lua asks)
function DU.SettledMark(c)
  local pa = type(c) == "table" and c.state == "paid" and Num(c.pa)
  if pa and time() - pa >= 0 and time() - pa < DU.SETTLED_MARK then return L.DEBT_MARK_SETTLED end
  return nil
end

---------------------------------------------------------------------------
-- D4.3: Heard (guild and friends)
---------------------------------------------------------------------------
function DU.OnHeard(rec, e)
  Refresh()
  if type(rec) ~= "table" or Look.GuildSetting("announceHunt") == false then return end
  Print(Fmt(L.DEBT_CHAT_HEARD, { name = First(rec.by), shooter = First(rec.to), gold = Gold(rec.g),
    target = type(e) == "table" and Str(e.name) or Target(rec) }))
end
ns:On("DEBT_HEARD", Safe(DU.OnHeard))

---------------------------------------------------------------------------
-- Mail and trade (D3): what the book booked, what it did not
---------------------------------------------------------------------------
function DU.OnMail(booked, ask, why, p)
  if type(booked) == "table" and #booked > 0 then return end
  if type(ask) ~= "table" then return end
  local sent = type(p) == "table" and Num(p.g) or 0
  if why == "half" then
    Print(Fmt(L.DEBT_CHAT_HALF, { name = First(ask.by), button = L.ACT_PAID }))
  elseif why == "short" then
    Print(Fmt(L.DEBT_CHAT_SHORT, { gold = Gold(sent), name = First(ask.by), open = Gold(ask.g), button = L.ACT_PAID }))
  end
end
ns:On("DEBT_MAIL", Safe(DU.OnMail))
function DU.OnTrade(full, list)
  if type(list) ~= "table" or #list == 0 then return end
  local sum = 0
  for _, c in ipairs(list) do sum = sum + math.max(0, math.floor(Num(c.g) or 0)) end
  Print(Fmt(L.DEBT_CHAT_TRADE, { name = First(full), gold = Gold(sum) }))
end
ns:On("DEBT_TRADE", Safe(DU.OnTrade))

---------------------------------------------------------------------------
-- D2.5: the reminder after the login
---------------------------------------------------------------------------
DU.reminded = false
function DU.RemindLine(list)
  if type(list) ~= "table" or #list == 0 then return nil end
  local parts = {}
  for i = 1, math.min(#list, 5) do parts[i] = First(list[i].by) .. " " .. Gold(list[i].g) end
  local s = table.concat(parts, ", ")
  if #list > 5 then s = Fmt(L.NAMES_PLUS, { name = s, count = #list - 5 }) end
  return Fmt(L.DEBT_REMIND, { list = s })
end
function DU.Remind()
  if DU.reminded or not RemindOn() then return false end
  if InCombatLockdown and InCombatLockdown() then return false end
  local D = ns.Debt
  if not (D and D.Remind) then return false end
  DU.reminded = true
  local line = DU.RemindLine(D.Remind())
  if line then Print(line) end
  return line ~= nil
end
ns:On("READY", function()
  After(DU.REMIND_DELAY,Safe(function()
    if not DU.Remind() and not DU.reminded then
      -- in combat: after it
      ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() if not DU.reminded then pcall(DU.Remind) end end)
    end
  end))
end)

---------------------------------------------------------------------------
-- Lines for other pages
---------------------------------------------------------------------------
-- minimap tooltip: "You owe: 130g (2)" or nil
function DU.TipLine()
  local D = ns.Debt
  if not (D and D.Owed) then return nil end
  local list, sum = D.Owed()
  if #list == 0 then return nil end
  return Fmt(L.DEBT_TIP, { gold = Gold(sum), count = #list })
end
-- the own file: "Debts of honour: paid out 5 bounties, 310g · open: 0" (nil while nothing was owed)
function DU.RecordLine()
  local D = ns.Debt
  if not (D and D.OwnTally) then return nil end
  local o = D.OwnTally()
  if o.n == 0 and o.open == 0 then return nil end
  return Fmt(L.DEBT_RECORD, { count = o.n, gold = Gold(o.g), open = o.open })
end
-- the sheet of a target: "pays reliably: 4 paid out" / nil without payments (fix N2: never "open" about others)
function DU.MoraleShort(char)
  local D = ns.Debt
  if not (D and D.Morale) or not Str(char) then return nil end
  local ok, m = pcall(D.Morale, char)
  if not ok or type(m) ~= "table" then return nil end
  if m.n > 0 then return Fmt(L.DEBT_MORALE_PAID, { count = m.n }) end
  return nil
end
-- the own balance in Cashed: "2 paid out, 100g" or nil
function DU.BalancePart(bal)
  local n = type(bal) == "table" and Num(bal.out) or 0
  if not n or n <= 0 then return nil end
  return Fmt(L.DEBT_BALANCE_OUT, { count = n, gold = Gold(bal.outG or 0) })
end

---------------------------------------------------------------------------
-- D3: the bar at the mailbox (a frame of its own next to the mail window, never a child of it)
---------------------------------------------------------------------------
local bar
local function G(n) return rawget(_G, n) end
function DU.FillLetter(c)
  if type(c) ~= "table" then return false end
  if InCombatLockdown and InCombatLockdown() then return false end
  local D = ns.Debt
  local api = D and D.MailApi and D.MailApi() or NONE
  if not (api.name and api.gold) then return false end
  local tab = G("MailFrameTab2")
  if api.tab and tab.Click then pcall(tab.Click, tab) end
  pcall(G("SendMailNameEditBox").SetText, G("SendMailNameEditBox"), Str(c.by) or "")
  if api.subject then
    pcall(G("SendMailSubjectEditBox").SetText, G("SendMailSubjectEditBox"), Fmt(L.DEBT_MAIL_SUBJECT, { target = Target(c) }))
  end
  pcall(G("SendMailMoneyGold").SetText, G("SendMailMoneyGold"), tostring(math.max(0, math.floor(Num(c.g) or 0))))
  if D.Prepared then D.Prepared(c) end
  return true
end
local function BuildBar()
  local MF = G("MailFrame")
  local K = ns.UI and ns.UI.Kit
  if type(MF) ~= "table" or not (K and K.InkButton) then return nil end
  local f = CreateFrame("Frame", "DeathNoteDebtBar", UIParent)
  f:SetSize(170, 40)
  f:SetFrameStrata("HIGH")
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  Look.Skin(bg, "slip")
  Look.Tint(bg, Look.TINT.slip or Look.TINT.paper)
  f.head = Look.Text(f, "body", 10, Look.RED_INK)
  f.head:SetPoint("TOP", 0, -6)
  f.head:SetWidth(156)
  f.head:SetWordWrap(false)
  f.buttons = {}
  for i = 1, DU.MAIL_SHOWN do
    local b = K.InkButton(f, "", 156, 20)
    b:SetPoint("TOP", 0, -20 - (i - 1) * 24)
    f.buttons[i] = b
  end
  f:Hide()
  bar = f
  return f
end
function DU.ShowBar(on)
  local D = ns.Debt
  local list = on and D and D.Owed and (D.Owed()) or NONE
  local api = D and D.MailApi and D.MailApi() or NONE
  if not on or #list == 0 or not (api.name and api.gold) or (InCombatLockdown and InCombatLockdown()) then
    if bar then bar:Hide() end
    return false
  end
  local f = bar or BuildBar()
  if not f then return false end
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", G("MailFrame"), "TOPRIGHT", 6, -40)
  Look.FitText(f.head, L.DEBT_MAIL_HEAD, { sizes = { 10, 9 } })
  local n = 0
  for i, b in ipairs(f.buttons) do
    local c = list[i]
    if c then
      n = i
      b:SetLabel(Fmt(L.DEBT_MAIL_BUTTON, { name = First(c.by), gold = Gold(c.g) }))
      b.fn = function() Look.Sound("click"); DU.FillLetter(c) end
      b:Show()
    else
      b:Hide()
    end
  end
  f:SetHeight(24 + n * 24)
  f:Show()
  return true
end
ns:On("DEBT_MAILBOX", Safe(function(on) DU.ShowBar(on); Refresh() end))
ns:On("DEBT_PAID", Safe(function()
  local D = ns.Debt
  if bar and bar:IsShown() and D and D.mail and D.mail.open then DU.ShowBar(true) end
end))
