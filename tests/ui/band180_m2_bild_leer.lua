-- 1.8.0 band, second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/m2_bild_leer.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- Nachjagd Band M1/M2: der zweite Halt gilt nur fuer Schriften. Ein Bandbild, das der Client noch nicht kennt, faellt nur
-- dann auf die Rueckfallfarbe, wenn SetTexture false liefert (Look.Tex). Liefert der Client nichts (oder true) und
-- zeichnet nichts, steht der dunkle Text der offenen Lasche direkt auf dem dunklen Einband (die Glasur ist im eigenen
-- Band versteckt). Attrappe: SetTexture liefert fuer die Bandbilder nichts und setzt nichts.
-- Aufruf: luajit m2_bild_leer.lua <projekt>   Exit 1, solange ein Reitertext dann unter 4,5:1 liegt.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "m2_bild_leer")
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function L(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
local function ratio(a, b) local x, y = L(a), L(b); return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) end
local BAND = { "_tab.tga", "_tab_on.tga", "_rail.tga" }
local function isBand(p)
  if type(p) ~= "string" then return false end
  for _, s in ipairs(BAND) do if p:sub(-#s) == s then return true end end
  return false
end
local bad = 0
for _, id in ipairs({ "harbor", "trade", "parchment" }) do
  local ns = K.world("deDE", { before = function(_, BM)
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = "deDE", ui = { theme = id } }, enemies = {}, deaths = {} }
    local mt
    for _, f in ipairs(BM.frames) do mt = getmetatable(f); if mt then break end end
    local i, methods = 1, nil
    while true do
      local n, v = debug.getupvalue(mt.__index, i)
      if not n then break end
      if n == "methods" then methods = v end
      i = i + 1
    end
    local orig = methods.SetTexture
    methods.SetTexture = function(self, path, ...)
      if isBand(path) then self._tex = nil; return end     -- answers nothing, draws nothing
      return orig(self, path, ...)
    end
  end })
  for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  local F = rawget(K.G, "DeathNoteFrame")
  local t = F.tabs[1]                           -- the open tab ("wanted")
  local bg = t.skinOn[2]._color
  local under = bg or ns.Look.FALLBACK.cover    -- no picture, no colour: the cover shows through
  local r = ratio(t.text._tc, under)
  io.write(("%-9s offene Lasche: %s, Text %.2f:1\n"):format(id, bg and "Rueckfallfarbe" or "nichts gezeichnet, Einband darunter", r))
  if r < 4.5 then bad = bad + 1 end
end
io.write(("m2_bild_leer: %d Einbaende unter 4,5:1\n"):format(bad))
os.exit(bad == 0 and 0 or 1)
