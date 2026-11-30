-- 1.8.0 band: the band of each cover in the built book.
--   B1  The black book: its band as before (no pictures of its own, the red line under the open tab, the title in the
--       client's title font, the tabs in the client's body font, the open tab's colours those of the cover).
--   B3  The own fonts stand only on the fixed words of the band (book title, tab words with their number), never on a
--       name or running text: every FontString of the book with an own font shows one of those words.
--   B5  A client that cannot load an own font (an update while it runs: new files only after a restart) writes the
--       band in the client's fonts, with its text, without an error (Look.Font tries the next font of the list).
--   B6  The band of a theme: three slices per tab, the open tab's picture shown only on the open tab, the rail there.
--   B8  The first-start tiles write each cover's title in that cover's font where it covers the language.
-- Call from the project root: luajit tests/ui/band180_band.lua .   Exit 1 on any finding.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "band180_band")
local OWN = "Interface\\AddOns\\DeathNote\\Media\\Fonts\\"
local FACE = {
  harbor = { band = OWN .. "PirataOne\\PirataOne-Regular.ttf", tab = OWN .. "MateSC\\MateSC-Regular.ttf" },
  trade = { band = OWN .. "SpecialElite\\SpecialElite-Regular.ttf", tab = OWN .. "SpecialElite\\SpecialElite-Regular.ttf" },
  parchment = { band = OWN .. "Metamorphous\\Metamorphous-Regular.ttf", tab = OWN .. "Amarante\\Amarante-Regular.ttf" },
}
local function own(path) return type(path) == "string" and path:find(OWN, 1, true) == 1 end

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
local function shownTabs(F)
  local out = {}
  for _, t in ipairs(F.tabs) do if t:IsShown() then out[#out + 1] = t end end
  return out
end

-- B1: the black book
for _, code in ipairs({ "deDE", "enUS", "ruRU", "koKR" }) do
  local ns, F = book(code, "notebook")
  local Look = ns.Look
  local id = "notebook " .. code
  K.check(id .. ": book open", F and F:IsShown())
  local function same(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do if a[i] ~= b[i] then return false end end
    return true
  end
  K.check(id .. ": band font list = the title font list", same(Look.FONT.band, Look.FONT.title))
  K.check(id .. ": tab font list = the body font list", same(Look.FONT.tab, Look.FONT.body))
  K.check(id .. ": no band pictures, no rail", not Look.BAND.tab and not Look.BAND.tabOn and not Look.BAND.rail and not F.rail)
  local pics = 0
  for _, f in ipairs(K.BM.frames) do if rawget(f, "dnBand") then pics = pics + 1 end end
  K.check(id .. ": no band picture built", pics == 0, pics)
  K.check(id .. ": title in the client's title font", F.bookTitle._font == Look.FONT.title[1], F.bookTitle._font)
  for _, t in ipairs(shownTabs(F)) do
    K.check(id .. ": tab " .. t.id .. " in the client's body font", t.text._font == Look.FONT.body[1], t.text._font)
    K.check(id .. ": tab " .. t.id .. " glaze shown, no slices", t.glaze:IsShown() and not t.skinOff)
    local on = t.mark:IsShown()
    K.check(id .. ": red line only under the open tab", on == (t.id == "wanted"), t.id)
  end
  local T = ns.Theme
  K.check(id .. ": open tab's text = onCover", T.Hex(T.Color("tabOn", "notebook")) == T.Hex(T.Color("onCover", "notebook")))
  K.check(id .. ": open tab's red = accentOnCover", T.Hex(T.Color("tabOnAccent", "notebook")) == T.Hex(T.Color("accentOnCover", "notebook")))
  local any = false
  for _, f in ipairs(K.BM.frames) do if own(f._font) then any = true end end
  K.check(id .. ": no own font anywhere", not any)
end

-- B3, B6 and the use of the own fonts per theme and language
local COVER = { deDE = true, enUS = true, frFR = true, plPL = true, trTR = true }
for theme, faces in pairs(FACE) do
  for _, code in ipairs({ "deDE", "enUS", "frFR", "plPL", "trTR", "ruRU", "koKR", "zhCN" }) do
    local ns, F = book(code, theme)
    local id = theme .. " " .. code
    local Look, L = ns.Look, ns.L
    K.check(id .. ": book open", F and F:IsShown())
    -- the title: own font where the theme covers the language (parchment: "Revenge Book" in every language)
    local titleOwn = COVER[code] or (theme == "parchment")
    K.check(id .. ": title font", (F.bookTitle._font == faces.band) == titleOwn, F.bookTitle._font)
    K.check(id .. ": title has its text", (F.bookTitle._text or "") ~= "")
    for _, t in ipairs(shownTabs(F)) do
      K.check(id .. ": tab " .. t.id .. " font", (t.text._font == faces.tab) == (COVER[code] == true), t.text._font)
      K.check(id .. ": tab " .. t.id .. " three slices each way", t.skinOff and #t.skinOff == 3 and #t.skinOn == 3)
      local on = t.id == "wanted"
      local offShown, onShown = t.skinOff[2]:IsShown(), t.skinOn[2]:IsShown()
      K.check(id .. ": tab " .. t.id .. " picture of its state", offShown == not on and onShown == on)
      K.check(id .. ": tab " .. t.id .. " no red line", not t.mark:IsShown())
      K.check(id .. ": tab " .. t.id .. " glaze hidden", not t.glaze:IsShown())
    end
    K.check(id .. ": rail there", F.rail and F.rail:IsShown() and F.rail._tex == Look.BAND.rail)
    -- fixer B-4: a text in an own font stands in a field GF.BAND_LINE times its size high
    local GF = ns.UI.JK.GF
    if titleOwn then
      K.check(id .. ": title field tall enough", F.bookTitle._hset and F.bookTitle._h == math.ceil(GF.BAND_LINE * F.bookTitle._fontSize),
        tostring(F.bookTitle._h) .. " for " .. tostring(F.bookTitle._fontSize))
    end
    if COVER[code] then
      for _, t in ipairs(shownTabs(F)) do
        K.check(id .. ": tab " .. t.id .. " field tall enough", t.text._hset and t.text._h == math.ceil(GF.BAND_LINE * t.text._fontSize)
          and t.text._h <= t._h, tostring(t.text._h))
      end
    end
    -- one size for every tab
    local sizes = {}
    for _, t in ipairs(shownTabs(F)) do sizes[t.text._fontSize or 0] = true end
    local n = 0
    for _ in pairs(sizes) do n = n + 1 end
    K.check(id .. ": one size for every tab", n == 1, n)
    -- B3: an own font only on the band's fixed words
    local words = { [K.plain(F.bookTitle._text or "")] = true }
    for _, t in ipairs(F.tabs) do words[t.label] = true end
    for _, f in ipairs(K.BM.frames) do
      if f._kind == "FontString" and own(f._font) and f._text then
        local txt = K.plain(f._text):gsub("%s+%d+$", "")
        K.check(id .. ": own font only on a band word", words[txt] == true, txt)
      end
    end
    K.check(id .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
  end
end

-- B5: the client does not know the own fonts yet (an update while it runs): the band in the client's fonts, text there
for theme in pairs(FACE) do
  for _, code in ipairs({ "deDE", "enUS" }) do
    local ns, F = book(code, theme, function(_, BM) BM.ownFontFails = true end)
    local id = theme .. " " .. code .. " without the own fonts"
    local Look = ns.Look
    K.check(id .. ": the lists still start with the own font", own(Look.FONT.band[1]) and own(Look.FONT.tab[1]))
    K.check(id .. ": title in a client font", Look.FONT.band[2] ~= nil and F.bookTitle._font == Look.FONT.band[2], F.bookTitle._font)
    K.check(id .. ": title has its text", (F.bookTitle._text or "") ~= "")
    for _, t in ipairs(shownTabs(F)) do
      K.check(id .. ": tab " .. t.id .. " in a client font", Look.FONT.tab[2] ~= nil and t.text._font == Look.FONT.tab[2], t.text._font)
      K.check(id .. ": tab " .. t.id .. " has its text", (t.text._text or "") ~= "")
    end
    K.check(id .. ": the own fonts were tried", next(K.BM.ownFonts) ~= nil)
    K.check(id .. ": no errors", #K.AM.errors + #K.BM.violations == 0, tostring(K.AM.errors[1] or K.BM.violations[1]))
    K.BM.ownFontFails = false
  end
end

-- B8: the first-start tiles write each title in the font of its cover (where it covers the language)
for _, code in ipairs({ "enUS", "ruRU" }) do
  local ns = K.world(code, { before = function()
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code }, enemies = {}, deaths = {} }
  end })
  K.BM.Load(K.ADDON .. "/Start.lua", ns)
  K.tick(1)
  ns.Start.Show("slash"); K.tick(1)
  local seen = 0
  for _, f in ipairs(K.BM.frames) do
    if rawget(f, "otherTheme") and f.id and f.title and f:IsVisible() then
      seen = seen + 1
      local want = FACE[f.id] and FACE[f.id].band
      if want and (code == "enUS" or f.id == "parchment") then
        K.check(code .. " tile " .. f.id .. ": title in the cover's font", f.title._font == want, f.title._font)
      else
        K.check(code .. " tile " .. f.id .. ": title in a client font", not own(f.title._font), f.title._font)
      end
    end
  end
  K.check(code .. ": four tiles seen", seen == 4, seen)
end

K.done("band180 band")
