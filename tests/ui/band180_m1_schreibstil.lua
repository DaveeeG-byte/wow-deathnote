-- 1.8.0 band, second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/m1_schreibstil.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- Nachjagd Band M1: der zweite Halt in Look.Font (Look.FontSet) vergleicht den Pfad, den GetFont liefert, mit dem
-- gesetzten Pfad (ohne Gross/Klein, / gleich \). Liefert ein Client den Pfad in anderem Schreibstil (ohne
-- "Interface\AddOns\", nur den Dateinamen, als Zahl), faellt jede eigene Schrift still auf die Schrift des Spiels
-- zurueck, obwohl SetFont sie gesetzt hat. Misst je Schreibstil, ob Titel und Reiter die eigene Schrift behalten.
-- Aufruf: luajit m1_schreibstil.lua <projekt>   Exit 1, solange ein Schreibstil, unter dem die Schrift gesetzt ist,
-- zum Rueckfall fuehrt.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "m1_schreibstil")
local OWN = "Interface\\AddOns\\DeathNote\\Media\\Fonts\\"
local function own(p) return type(p) == "string" and p:find(OWN, 1, true) == 1 end

local STYLES = {
  { "wie gesetzt",            function(p) return p end, true },
  { "klein",                  function(p) return p:lower() end, true },
  { "gross",                  function(p) return p:upper() end, true },
  { "mit /",                  function(p) return (p:gsub("\\", "/")) end, true },
  { "Interface\\Addons (a klein)", function(p) return (p:gsub("AddOns", "Addons")) end, true },
  { "ohne Interface\\AddOns\\", function(p) return (p:gsub("^Interface\\AddOns\\", "")) end, false },
  { "nur Dateiname",          function(p) return p:match("([^\\]+)$") end, false },
  { "als Zahl (Datei-ID)",    function() return 123456 end, false },
}

local bad = 0
for _, st in ipairs(STYLES) do
  local name, fn, plain = st[1], st[2], st[3]
  local ns = K.world("deDE", { before = function(_, BM)
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = "deDE", ui = { theme = "harbor" } }, enemies = {}, deaths = {} }
    -- GetFont des Mocks: eigener Pfad im Schreibstil des Falls, alles andere unveraendert
    local mt
    for _, f in ipairs(BM.frames) do mt = getmetatable(f); if mt then break end end
    local idx = mt.__index
    local i, methods = 1, nil
    while true do
      local n, v = debug.getupvalue(idx, i)
      if not n then break end
      if n == "methods" then methods = v end
      i = i + 1
    end
    methods.GetFont = function(self)
      local p = self._font
      if own(p) then return fn(p), self._fontSize, self._fontFlags end
      return p, self._fontSize, self._fontFlags
    end
  end })
  for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  local F = rawget(K.G, "DeathNoteFrame")
  local nOwn, nAll = 0, 0
  for _, fs in ipairs({ F.bookTitle, F.tabs[1].text, F.tabs[2].text, F.tabs[3].text }) do
    nAll = nAll + 1
    if own(fs._font) then nOwn = nOwn + 1 end
  end
  local keeps = nOwn == nAll
  io.write(("%-28s eigene Schrift behalten: %d von %d%s\n"):format(name, nOwn, nAll,
    plain and "" or "   (Schreibstil, den die Normalisierung nicht kennt)"))
  if not keeps then bad = bad + 1 end
end
io.write(("m1_schreibstil: %d Schreibstile fuehren zum Rueckfall\n"):format(bad))
os.exit(bad == 0 and 0 or 1)
