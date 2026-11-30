-- 1.8.0 band fixer (B-7): broken values in every new field of a cover (face, its file, langs, chars, size; band, its
-- pictures, cap, inset, railH, mark; the colours tabOn, tabOnAccent; the fallback colours of the band) break nothing:
-- the book opens without an error, title and tabs carry their text in a font, the band falls back to what it can draw.
-- Call from the project root: luajit tests/ui/band180_kaputt.lua .   Exit 1 on any finding.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "band180_kaputt")
local MATE = "Fonts\\MateSC\\MateSC-Regular.ttf"
local function good()
  return {
    order = 50, nameKey = "THEME_HARBOR",
    face = { tab = { file = MATE, langs = "deDE", chars = "0021-007E 00A0-017E", size = { [11] = 13 } } },
    band = { tab = "harbor_tab.tga", tabOn = "harbor_tab_on.tga", rail = "harbor_rail.tga", mark = false },
  }
end
local CASES = {
  { "face is a number", function(d) d.face = 5 end },
  { "face.tab is a string", function(d) d.face.tab = "x" end },
  { "face.band without a file", function(d) d.face.band = { langs = "deDE" } end },
  { "face file a number", function(d) d.face.tab.file = 7 end },
  { "face file empty", function(d) d.face.tab.file = "" end },
  { "face file missing on disk", function(d) d.face.tab.file = "Fonts\\None\\none.ttf" end },
  { "face langs a number", function(d) d.face.tab.langs = 5 end },
  { "face chars a number", function(d) d.face.tab.chars = 5 end },
  { "face chars not hex", function(d) d.face.tab.chars = "zz" end },
  { "face chars empty", function(d) d.face.tab.chars = "" end },
  { "face size a string", function(d) d.face.tab.size = "big" end },
  { "face size maps to a string", function(d) d.face.tab.size = { [11] = "x" } end },
  { "face size maps to a negative", function(d) d.face.tab.size = { [11] = -3, [10] = 0 } end },
  { "band a number", function(d) d.band = 5 end },
  { "band tab a number", function(d) d.band.tab = 7 end },
  { "band tabOn a boolean", function(d) d.band.tabOn = true end },
  { "band rail a table", function(d) d.band.rail = {} end },
  { "band picture the client does not know", function() end },
  { "band cap 0", function(d) d.band.cap = 0 end },
  { "band cap 500", function(d) d.band.cap = 500 end },
  { "band cap a string", function(d) d.band.cap = "x" end },
  { "band inset negative", function(d) d.band.inset = -5 end },
  { "band inset 1000", function(d) d.band.inset = 1000 end },
  { "band railH negative", function(d) d.band.railH = -1 end },
  { "band railH a string", function(d) d.band.railH = "x" end },
  { "band mark a string", function(d) d.band.mark = "no" end },
  { "colour tabOn broken", function(d) d.color = { tabOn = "zz", tabOnAccent = 5 } end },
  { "fallback of the band broken", function(d) d.fallback = { tab = "nope", tabOn = {}, rail = 3 } end },
}
for _, c in ipairs(CASES) do
  local d = good()
  c[2](d)
  _G.DN_KAPUTT = d
  local ns = K.world("deDE", { before = function(AM, BM)
    local files = {}
    for _, f in ipairs(AM.FILES) do
      files[#files + 1] = f
      if f == "Themes/parchment.lua" then files[#files + 1] = "../tests/ui/_band180_kaputt.lua" end
    end
    AM.FILES = files
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = "deDE", ui = { theme = "kaputt" } }, enemies = {}, deaths = {} }
    if c[1] == "band picture the client does not know" then BM.missingMedia = { ["harbor_tab_on.tga"] = true } end
  end })
  local ok, err = pcall(function()
    ns.Store.AddManual("Grimwald", "Beispiel")
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  end)
  local F = rawget(K.G, "DeathNoteFrame")
  local tag = "kaputt: " .. c[1]
  K.check(tag .. ": the cover is active", ns.Theme.id == "kaputt", ns.Theme.id)
  K.check(tag .. ": no error", ok and #K.AM.errors + #K.BM.violations == 0, tostring(err or K.AM.errors[1] or K.BM.violations[1]))
  K.check(tag .. ": book open", F and F:IsShown())
  if F then
    K.check(tag .. ": title with text and font", (F.bookTitle._text or "") ~= "" and F.bookTitle._font ~= nil)
    for _, t in ipairs(F.tabs) do
      if t:IsShown() then
        K.check(tag .. ": tab " .. t.id .. " with text and font", (t.text._text or "") ~= "" and t.text._font ~= nil
          and (t.text._fontSize or 0) > 0, tostring(t.text._fontSize))
        if t.skinOff then
          local cap = t.skinOff[1]._w or 0
          K.check(tag .. ": tab " .. t.id .. " ends of its picture fit the tab", cap > 0 and cap <= (t._w or 0) / 2,
            ("%s of %s"):format(tostring(cap), tostring(t._w)))
        end
      end
    end
  end
  K.BM.missingMedia = {}
end
_G.DN_KAPUTT = nil
K.done("band180 kaputt")
