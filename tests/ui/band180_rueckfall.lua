-- 1.8.0 band fixer: the band while the client does not know the new files yet, and the second check of a font.
--   B-1a Every registered cover with band pictures sets its own fallback colours for them (tab, tabOn, rail; not the
--        black book's), and with none of the band's pictures and fonts loadable (an update without a restart: the
--        client loads new files only at its start) every text of the band keeps 4.5:1 on what stands under it.
--   B-1b An own font counts only when the string carries it afterwards (GetFont: the file, a size above 0): a client
--        that answers false, nothing, or true without setting it gets the client's font, with the text there.
--   B-2  An own font writes only a text whose every character it has (Theme.Face with the text), in the book (a tab
--        word with a Cyrillic letter) and in the first-start tiles (copy b2 of the hunt: tests/ui/band180_b2_kachel.lua).
-- Call from the project root: luajit tests/ui/band180_rueckfall.lua .   Exit 1 on any finding.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "band180_rueckfall")
local OWN = "Interface\\AddOns\\DeathNote\\Media\\Fonts\\"
local function own(p) return type(p) == "string" and p:find(OWN, 1, true) == 1 end
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function L(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
local function ratio(a, b) local x, y = L(a), L(b); return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) end
local function hexes(s)
  local out = {}
  for h in tostring(s or ""):gmatch("|c%x%x(%x%x%x%x%x%x)") do
    out[#out + 1] = { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
  end
  return out
end

local function book(code, theme, before)
  local ns = K.world(code, { before = function(AM, BM)
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = theme } }, enemies = {}, deaths = {} }
    if before then before(AM, BM) end
  end })
  for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  return ns, rawget(K.G, "DeathNoteFrame")
end

-- B-1a: own fallback colours, read from the data of every registered cover
local probe = K.world("enUS")
local Th = probe.Theme
local themes = Th.List()
local banded = {}
for _, id in ipairs(themes) do
  local d = Th.Get(id)
  local band, fb = type(d.band) == "table" and d.band or {}, type(d.fallback) == "table" and d.fallback or {}
  if band.tab then
    banded[#banded + 1] = id
    K.check(id .. ": own fallback colour tab", Th.ParseColor(fb.tab) ~= nil)
    if band.tabOn then K.check(id .. ": own fallback colour tabOn", Th.ParseColor(fb.tabOn) ~= nil) end
    if band.rail then K.check(id .. ": own fallback colour rail", Th.ParseColor(fb.rail) ~= nil) end
  end
end
K.check("covers with a band of their own found", #banded >= 3, #banded)

-- the files of the band: every band picture and every own font of every cover
local function bandFiles()
  local m = {}
  for _, id in ipairs(themes) do
    local d = Th.Get(id)
    for _, k in ipairs({ "tab", "tabOn", "rail" }) do
      local f = type(d.band) == "table" and d.band[k]
      if type(f) == "string" then m[f] = true end
    end
    for _, f in pairs(type(d.face) == "table" and d.face or {}) do
      if type(f) == "table" and type(f.file) == "string" then m[f.file] = true end
    end
  end
  return m
end
local MISSING = bandFiles()

for _, id in ipairs(banded) do
  for _, code in ipairs({ "deDE", "enUS", "ruRU" }) do
    local ns, F = book(code, id, function(_, BM) BM.missingMedia = MISSING end)
    local tag = id .. " " .. code .. " without the band's files"
    K.check(tag .. ": book open", F and F:IsShown())
    for _, tabId in ipairs({ "wanted", "open" }) do
      local t0
      for _, t in ipairs(F.tabs) do if t.id == tabId then t0 = t end end
      t0._scripts.OnClick(t0); K.tick(); K.settle()
      for _, t in ipairs(F.tabs) do
        if t:IsShown() and t.skinOff then
          local on = t.skinOn[2]:IsShown()
          local bg = (on and t.skinOn or t.skinOff)[2]._color
          K.check(tag .. ": tab " .. t.id .. " shows a fallback colour", bg ~= nil)
          if bg then
            local r = ratio(t.text._tc, bg)
            K.check(("%s: tab %s (%s) text %.2f:1 >= 4.5"):format(tag, t.id, on and "open" or "closed", r), r >= 4.5)
            for _, c in ipairs(hexes(t.text._text)) do
              local r2 = ratio(c, bg)
              K.check(("%s: tab %s (%s) number %.2f:1 >= 4.5"):format(tag, t.id, on and "open" or "closed", r2), r2 >= 4.5)
            end
          end
          K.check(tag .. ": tab " .. t.id .. " in a client font, with its text", not own(t.text._font) and t.text._font ~= nil
            and (t.text._text or "") ~= "", t.text._font)
        end
      end
    end
    K.check(tag .. ": rail shows a fallback colour", F.rail and F.rail._color ~= nil)
    K.check(tag .. ": title in a client font, with its text", not own(F.bookTitle._font) and F.bookTitle._font ~= nil
      and (F.bookTitle._text or "") ~= "")
    K.check(tag .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
    K.BM.missingMedia = {}
  end
end

-- B-1b: the three ways a client might answer for a font it cannot load
for _, mode in ipairs({ "false", "nothing", "true" }) do
  for _, id in ipairs(banded) do
    local ns, F = book("deDE", id, function(_, BM) BM.ownFontMode = mode end)
    local tag = id .. " deDE, SetFont answers " .. mode
    local Look = ns.Look
    K.check(tag .. ": own font first in the list", own(Look.FONT.band[1]) and own(Look.FONT.tab[1]))
    K.check(tag .. ": title in the client font", F.bookTitle._font == Look.FONT.band[2] and (F.bookTitle._fontSize or 0) > 0,
      F.bookTitle._font)
    K.check(tag .. ": title has its text", (F.bookTitle._text or "") ~= "")
    for _, t in ipairs(F.tabs) do
      if t:IsShown() then
        K.check(tag .. ": tab " .. t.id .. " in the client font", t.text._font == Look.FONT.tab[2], t.text._font)
        K.check(tag .. ": tab " .. t.id .. " has its text", (t.text._text or "") ~= "")
      end
    end
    K.check(tag .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
    K.BM.ownFontMode = nil
  end
end

-- B-2: a text the own font cannot write keeps the client's font; one it can write takes the own font again
do
  local ns, F = book("deDE", "harbor")
  local T = ns.Theme
  K.check("Face: harbor band deDE writes Kaperbuch", T.Face("harbor", "band", "deDE", "Kaperbuch") ~= nil)
  K.check("Face: harbor band deDE not Капер", T.Face("harbor", "band", "deDE", "Капер") == nil)
  K.check("Face: parchment band ruRU writes Revenge Book", T.Face("parchment", "band", "ruRU", "Revenge Book") ~= nil)
  K.check("Face: parchment band ruRU not 사략 일지", T.Face("parchment", "band", "ruRU", "사략 일지") == nil)
  K.check("Face: colour codes are not characters", T.Face("harbor", "tab", "deDE", "Zu klären  |cffff0000" .. "3|r") ~= nil)
  K.check("Face: harbor tab deDE not a Latin letter Mate SC lacks (U+01C5)", T.Face("harbor", "tab", "deDE", "Kopf\199\133elder") == nil)
  local t = F.tabs[1]
  t.text:SetText("Kopf\199\133elder  7")     -- U+01C5: Latin, so not caught by Locale.TextScript, and not in Mate SC
  K.check("a tab word with a letter the own font lacks: client font", not own(t.text._font), t.text._font)
  t.text:SetText("Капер  7")
  K.check("a tab word with a Cyrillic letter: client font", not own(t.text._font), t.text._font)
  t.text:SetText("Kopfgelder  7")
  K.check("the tab word again: own font", own(t.text._font), t.text._font)
end

-- second fix round (M-1): whatever the client answers for a band picture it does not know (false, nothing, true) and
-- draws nothing, under every picture lies an area in its fallback colour: every text of the band keeps 4.5:1 on it;
-- the area sits inside the tab (GF.UNDER_INSET), so no edge of it shows past the picture.
for _, mode in ipairs({ "false", "nothing", "true" }) do
  for _, id in ipairs(banded) do
    local ns, F = book("deDE", id, function(_, BM) BM.missingMedia = MISSING; BM.missingMode = mode end)
    local tag = id .. " deDE, SetTexture answers " .. mode .. " for the band's pictures"
    local GF = ns.UI.JK.GF
    for _, tabId in ipairs({ "wanted", "open" }) do
      local t0
      for _, t in ipairs(F.tabs) do if t.id == tabId then t0 = t end end
      t0._scripts.OnClick(t0); K.tick(); K.settle()
      for _, t in ipairs(F.tabs) do
        if t:IsShown() and t.skinOff then
          local on = t.skinOn[2]:IsShown()
          local skin = on and t.skinOn or t.skinOff
          local u = skin.under
          K.check(tag .. ": tab " .. t.id .. " area under the picture, shown with it", u and u:IsShown() and u._color ~= nil)
          K.check(tag .. ": tab " .. t.id .. " area inside the tab", u and u._points and #u._points == 2)
          if u and u._color then
            local r = ratio(t.text._tc, u._color)
            K.check(("%s: tab %s (%s) text %.2f:1 >= 4.5"):format(tag, t.id, on and "open" or "closed", r), r >= 4.5)
            for _, c in ipairs(hexes(t.text._text)) do
              local r2 = ratio(c, u._color)
              K.check(("%s: tab %s number %.2f:1 >= 4.5"):format(tag, t.id, r2), r2 >= 4.5)
            end
          end
        end
      end
    end
    K.check(tag .. ": rail area", F.railUnder and F.railUnder._color ~= nil)
    -- the title stands on the cover (an old file the client knows; its contrast: tests/ui/band180_kontrast.lua)
    K.check(tag .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
    K.BM.missingMedia, K.BM.missingMode = {}, nil
  end
end

-- second fix round (M-3): Look.FontSet with every way a client may give the path back
do
  local ns = K.world("deDE")
  local Look = ns.Look
  local path = Look.MEDIA .. "Fonts\\MateSC\\MateSC-Regular.ttf"
  local function fake(p, s) return { GetFont = function() return p, s, "" end } end
  local CASES = {
    { "as set", path, 13, true, true }, { "lower case", path:lower(), 13, true, true }, { "upper case", path:upper(), 13, true, true },
    { "with /", (path:gsub("\\", "/")), 13, true, true }, { "Interface\\Addons", (path:gsub("AddOns", "Addons")), 13, true, true },
    { "without Interface\\AddOns\\", (path:gsub("^Interface\\AddOns\\", "")), 13, true, true },
    { "file name only", "MateSC-Regular.ttf", 13, true, true }, { "a file id", 123456, 13, true, true },
    { "a file id after SetFont answered nothing", 123456, 13, nil, true },
    { "a file id after SetFont answered false", 123456, 13, false, false },
    { "another file", "Fonts\\FRIZQT__.TTF", 13, true, false }, { "nothing", nil, nil, true, false },
    { "size 0", path, 0, true, false }, { "empty path", "", 13, true, false },
    { "the right path after SetFont answered false", path, 13, false, false },
  }
  for _, c in ipairs(CASES) do
    K.check("FontSet: " .. c[1], Look.FontSet(fake(c[2], c[3]), path, c[4]) == c[5])
  end
end

K.done("band180 rueckfall")
