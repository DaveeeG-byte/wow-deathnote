-- 1.3.0 rap sheet switched off: the book looks as before the rap sheet's pages. The same scene (killers, own kills,
-- revenge by hand, a pardoned one) is built twice in the UI mock: once with the addon folder of BASE (the book of 1.2.2
-- with the theme core and the data of the rap sheet, read with git archive), once with these files and the switch
-- ledger.enabled off. Every visible text, texture and their places in the list, on every poster, in the game tooltip
-- and in the alarm popup must be the same. Only difference allowed: "Last seen" may name the zone (item 4 of the
-- package, independent of the switch). Needs the repository. All names are invented.
-- Call from the project root: luajit tests/ui/rapsheet_off.lua .
local DIR = (arg[1] or "."):gsub("/+$", "")
local BASE = "135c24b"
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
arg[0] = DIR .. "/tests/ui/rapsheet_off.lua"

-- without the repository: skipped (tests/git_base.lua)
local GitBase = dofile(DIR .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(DIR, BASE, "UI.lua")
if not OLD then GitBase.Clean(); GitBase.Skip("rapsheet_off", why); os.exit(0) end

local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1 else bad = bad + 1; io.write("RED   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local ME = "Player-93-0000AAAA"
local function run(addon, code)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = DIR .. "/DeathNote/Media"
  BM.measure = true
  local G = BM.G
  AM.locale = code
  local files = {}
  for _, f in ipairs(AM.Files()) do if io.open(addon .. f) then files[#files + 1] = f end end
  local ns = AM.Load({ noLogin = true, dir = addon, files = files, db = { settings = { ledger = { enabled = false } } } })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "Humor.lua" }) do BM.Load(addon .. f, ns) end
  AM.FireEvent("PLAYER_LOGIN"); AM.FireEvent("PLAYER_ENTERING_WORLD")
  local GT = G.GameTooltip
  GT.SetOwner = function(self) self._lines = {} end
  GT.SetText = function(self, t) self._lines = { t } end
  GT.AddLine = function(self, t) self._lines = self._lines or {}; self._lines[#self._lines + 1] = t end
  AM.units.player.level = 40
  local function tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  local function settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  tick(30); settle()
  local t0 = _G.time()
  local function killsMe(name, surname, n)
    for i = 1, n do
      ns.Store.ApplyKill({ name = name, surname = surname, class = "ROGUE", level = 40, guid = "Player-93-" .. name .. surname },
        { t = t0 - 3000 * i, zone = "Schlingendorntal" }, true)
    end
    return ns.Util.KeyFor(name, surname)
  end
  local keys = { killsMe("Olaf", "Offen", 3), killsMe("Erna", "Eben", 2), killsMe("Udo", "Ueber", 1), killsMe("Paul", "Pur", 2) }
  ns.Store.AddRevenge(keys[1], true)
  ns.Store.AddRevenge(keys[2], true); ns.Store.AddRevenge(keys[2], true)
  ns.Store.AddRevenge(keys[3], true); ns.Store.AddRevenge(keys[3], true)
  ns.Store.SetStatus(keys[4], "pardoned")
  -- own killing blows (booked by the rap sheet's data even while... no: the switch is off, nothing is booked)
  local plate = 0
  for _, x in ipairs({ { "Olaf", "Offen" }, { "Viktor", "Vogt" } }) do
    plate = plate + 1
    local guid = "Player-93-" .. x[1] .. x[2]
    AM.AddEnemy("nameplate" .. plate, { name = x[1], surname = x[2], level = 40, guid = guid, class = "MAGE" })
    AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate)
    AM.FireEvent("PARTY_KILL", ME, guid); tick(61)
  end
  settle()
  local L = ns.L
  local seenPrefix = (L.POSTER_LAST_SEEN:match("^(.-){") or L.POSTER_LAST_SEEN)
  local seenPrefix2 = L.POSTER_LAST_SEEN_IN and (L.POSTER_LAST_SEEN_IN:match("^(.-){") or L.POSTER_LAST_SEEN_IN)
  -- 1.7.0 claim: the word over the book's own value is BOOK VALUE now (BOUNTY only over a posted one): both words are
  -- the same label of the poster here (wording, not the rap sheet), compared without text and place
  local function spaced(s)
    local o = {}
    for ch in tostring(s):gmatch("[%z\1-\127\194-\244][\128-\191]*") do o[#o + 1] = ch == " " and "  " or ch end
    return table.concat(o, " ")
  end
  local valueWord = { [spaced(L.POSTER_BOUNTY)] = true }
  if L.POSTER_BOOK_VALUE then valueWord[spaced(L.POSTER_BOOK_VALUE)] = true end
  local out = {}
  local function under(f, anc) local o = f; while o do if o == anc then return true end o = o._parent end return false end
  -- 1.4.0 overview: the head of the list (search, filter, sorting) and the foot hint are laid out anew, and the
  -- section heads of Wanted are left out (UI.OV.flat): this test compares the rap sheet's part only
  local function newPart(f)
    local o = f
    while o do
      -- 1.5.0 scene: the word "Chronicle" and the small map pins of places are new parts too (scenePart)
      if o.ovPart or o.scenePart or (o.arrow and o.ul) or o == rawget(G, "DeathNoteSearch") then return true end
      -- 1.10.0 input: the button "Post a bounty" in the column of the details is new on purpose (in1100_ausloben)
      if o.inPart then return true end
      -- 2.0.0 face: the class bar at the edge of a row, the photo of the empty page (gesicht200_*)
      if o.facePart then return true end
      -- 1.9.0 package 3: the band changed on purpose (Unsolved is a view of the Death Log, five tabs in the row of
      -- 1.8.0); the tabs are measured by tabs_five, band180_reiter, kg190_band and zk190_ansicht: left out here
      if o.base and o.id and o.mark and o.label then return true end
      o = o._parent
    end
    return false
  end
  if ns.UI and ns.UI.OV then ns.UI.OV.flat = true end
  local function snap(view, root)
    local list = {}
    for _, f in ipairs(BM.frames) do
      if (f._kind == "FontString" or f._kind == "Texture") and under(f, root) and f:IsVisible() and (f._alpha or 1) > 0.05
         and not newPart(f) then
        local l, b, r, t = BM.RectUI(f)
        local rect = l and ("%d,%d,%d,%d"):format(math.floor(l + 0.5), math.floor(b + 0.5), math.floor(r + 0.5), math.floor(t + 0.5)) or "-"
        -- 1.9.0 fixer (D1): a list row's sub line, mark and row word stand higher on purpose (fix190_unterzeile
        -- measures them): only their horizontal place is compared
        local pa = f._parent
        if l and pa and (pa.sub == f or pa.mark == f or (pa._parent and pa._parent.take == pa and pa.text == f)) then
          rect = ("%d,-,%d,-"):format(math.floor(l + 0.5), math.floor(r + 0.5))
        end
        -- 1.5.0 name: the book title is the new name now (Revenge Book), not a part of the rap sheet: left out
        if f._kind == "FontString" and (f._text == "DeathNote" or f._text == "Revenge Book") then
        elseif f._kind == "FontString" and type(f._text) == "string" and f._text ~= "" then
          local txt = f._text
          if txt:find(seenPrefix, 1, true) == 1 or (seenPrefix2 and txt:find(seenPrefix2, 1, true) == 1) then txt = "(last seen)"; rect = "-" end
          if valueWord[txt] then txt = "(value label)"; rect = "-" end
          list[#list + 1] = ("T %s|%s|%s"):format(txt, rect, tostring(f._fontSize))
        -- 1.9.0 overview (U14): the underline that marks the release word under the photo as a link is new on purpose
        elseif f._kind == "Texture" and rawget(f, "dnLinkLine") then
        elseif f._kind == "Texture" and (f._tex or f._color) then
          list[#list + 1] = ("X %s|%s"):format(tostring(f._tex), rect)
        end
      end
    end
    table.sort(list)
    out[view] = list
  end
  ns:Fire("TOGGLE_UI"); tick(); settle()
  local F = rawget(G, "DeathNoteFrame")
  snap("list", F)
  for i, k in ipairs(keys) do ns.UI.ShowEnemy(k); tick(); settle(); snap("poster " .. i, F) end
  for _, x in ipairs({ { "Olaf", "Offen" }, { "Erna", "Eben" }, { "Viktor", "Vogt" } }) do
    GT._unitName, GT._unit, GT._lines = x[1], "mouseover", {}
    AM.AddEnemy("mouseover", { name = x[1], surname = x[2], guid = "Player-93-" .. x[1] .. x[2], level = 40, class = "ROGUE" })
    if BM.tooltipHook then BM.tooltipHook(GT, {}) end
    out["tooltip " .. x[1]] = { table.concat(GT._lines or {}, "\n") }
  end
  ns:Fire("TOGGLE_UI"); tick()
  AM.AddEnemy("target", { name = "Erna", surname = "Eben", guid = "Player-93-ErnaEben", level = 40, class = "ROGUE" })
  AM.FireEvent("PLAYER_TARGET_CHANGED"); tick()
  local popup = rawget(G, "DeathNoteAlert")
  out.alarm = { popup and popup.title._text or "-", popup and popup.line._text or "-" }
  local errs = #AM.errors + #BM.violations
  return out, errs, AM.errors[1] or BM.violations[1]
end

for _, code in ipairs({ "deDE", "enUS", "ruRU" }) do
  local A, ea, wa = run(OLD, code)
  local B, eb, wb = run(DIR .. "/DeathNote/", code)
  check(code .. ": no errors", ea == 0 and eb == 0, tostring(wa or wb))
  local views = {}
  for v in pairs(A) do views[#views + 1] = v end
  table.sort(views)
  for _, v in ipairs(views) do
    local a, b = A[v] or {}, B[v] or {}
    local diff
    for i = 1, math.max(#a, #b) do
      if a[i] ~= b[i] then diff = ("%s\n        before: %s\n        now:    %s"):format(i, tostring(a[i]), tostring(b[i])); break end
    end
    check(("%s: %s as before (%d elements)"):format(code, v, #a), diff == nil, diff)
  end
end
GitBase.Clean()
io.write(("rap sheet off = book as before: %d green, %d red\n"):format(ok, bad))
os.exit(bad == 0 and 0 or 1)
