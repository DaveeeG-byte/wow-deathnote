-- 1.8.0 band fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/b2_kachel.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- Jagd Band 1.8.0, Fund B-2: Erststart-Fenster (/dn start oder erster Start), Kachel „Das alte Pergament“.
-- Die Kachel eines Einbands ohne eigene Wörter (schwarzes Buch, Pergament) zeigt als Buchtitel das Wort des gerade
-- gewählten bzw. aktiven Einbands (Start.lua ThemeWord: Rückfall auf die Wörter der Auswahl; das war schon vor diesem
-- Bau so). Neu: die Kachel schreibt den Titel in der eigenen Schrift des Pergaments (Metamorphous), und deren Liste
-- `langs` nennt alle 21 Sprachen, weil der Titel des Pergaments überall „Revenge Book“ heißt. Ist das Kaperbuch oder
-- die Werkstatt gewählt, steht in der Pergament-Kachel aber „Капер“, „사략 일지“, „私掠日志“ in einer Schrift, die
-- diese Zeichen nicht hat (Kästchen oder leer im Client).
-- Geprüft wird: jedes Zeichen eines Kacheltitels steht in der Zeichentabelle der Schrift, in der er gesetzt ist.
-- Aufruf: luajit b2_kachel.lua <projektpfad>. Exit 1, solange ein Zeichen fehlt.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
arg[1] = ROOT
local K = dofile(ROOT .. "/tests/ui/layout_kit.lua")(ROOT, "b2_kachel")
local OWN = "Interface\\AddOns\\DeathNote\\Media\\"
-- Zeichentabelle einer TTF (cmap 3/10 Format 12 oder 3/1 Format 4)
local function u16(s, i) return s:byte(i) * 256 + s:byte(i + 1) end
local function u32(s, i) return u16(s, i) * 65536 + u16(s, i + 2) end
local cache = {}
local function cmap(path)
  if cache[path] then return cache[path] end
  local s = assert(J.read(J.DIR .. "Media/" .. path:sub(#OWN + 1):gsub("\\", "/")), path)
  local base
  for k = 0, u16(s, 5) - 1 do
    local r = 13 + k * 16
    if s:sub(r, r + 3) == "cmap" then base = u32(s, r + 8) + 1 end
  end
  local best, fmt
  for k = 0, u16(s, base + 2) - 1 do
    local r = base + 4 + k * 8
    local pid, eid, off = u16(s, r), u16(s, r + 2), u32(s, r + 4)
    local f = u16(s, base + off)
    if pid == 3 and eid == 10 and f == 12 then best, fmt = base + off, 12
    elseif pid == 3 and eid == 1 and f == 4 and fmt ~= 12 then best, fmt = base + off, 4 end
  end
  local has = {}
  if fmt == 12 then
    for g = 0, u32(s, best + 12) - 1 do
      local r = best + 16 + g * 12
      for c = u32(s, r), u32(s, r + 4) do has[c] = true end
    end
  else
    local n = u16(s, best + 6) / 2
    local ends, starts = best + 14, best + 16 + n * 2
    local deltas, ranges = starts + n * 2, starts + n * 4
    for g = 0, n - 1 do
      local e, st, delta, ro = u16(s, ends + g * 2), u16(s, starts + g * 2), u16(s, deltas + g * 2), u16(s, ranges + g * 2)
      for c = st, e do
        if c ~= 0xFFFF then
          local glyph
          if ro == 0 then glyph = (c + delta) % 65536 else
            glyph = u16(s, ranges + g * 2 + ro + (c - st) * 2)
            if glyph ~= 0 then glyph = (glyph + delta) % 65536 end
          end
          if glyph ~= 0 then has[c] = true end
        end
      end
    end
  end
  cache[path] = has
  return has
end
local function missing(text, has)
  local out = {}
  for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local b, n = ch:byte(1), #ch
    local cp = n == 1 and b or n == 2 and (b - 0xC0) * 64 + ch:byte(2) - 0x80
      or n == 3 and ((b - 0xE0) * 64 + ch:byte(2) - 0x80) * 64 + ch:byte(3) - 0x80
      or (((b - 0xF0) * 64 + ch:byte(2) - 0x80) * 64 + ch:byte(3) - 0x80) * 64 + ch:byte(4) - 0x80
    if cp > 32 and not has[cp] then out[#out + 1] = ("U+%04X"):format(cp) end
  end
  return out
end
J.check(cmap(OWN .. "Fonts\\Metamorphous\\Metamorphous-Regular.ttf")[65] and not cmap(OWN .. "Fonts\\Metamorphous\\Metamorphous-Regular.ttf")[0x41A],
  "Leser: Metamorphous hat A und kein kyrillisches К")
for _, code in ipairs({ "ruRU", "ukUA", "koKR", "zhCN", "zhTW", "deDE", "trTR", "csCZ" }) do
  for _, theme in ipairs({ "harbor", "trade" }) do
    local ns = K.world(code, { before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = theme } }, enemies = {}, deaths = {} }
    end })
    K.BM.Load(K.ADDON .. "/Start.lua", ns)
    K.tick(1)
    ns.Start.Show("slash"); K.tick(1)
    local seen = 0
    for _, f in ipairs(K.BM.frames) do
      if rawget(f, "otherTheme") and f.id and f.title and f:IsVisible() then
        seen = seen + 1
        local font, text = f.title._font, tostring(f.title._text or "")
        if type(font) == "string" and font:find(OWN, 1, true) == 1 then
          local miss = missing(text, cmap(font))
          J.check(#miss == 0, ("%s, aktiv %s, Kachel %s: Titel „%s“ in %s, fehlende Zeichen: %s"):format(
            code, theme, f.id, text, font:match("[^\\]+$"), #miss == 0 and "keine" or table.concat(miss, " ")))
        end
      end
    end
    J.check(seen == 4, code .. " " .. theme .. ": vier Kacheln gesehen (" .. seen .. ")")
  end
end
J.done("b2_kachel")
