-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j3_stempel.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund 3: die Stempelrahmen des Pergaments haben runde Ecken und breitere, verlaufene Linien; der Textkasten
-- der Meldung (Stempel 120x60, Text 96 breit, zwei Zeilen 11 pt) ragt in den Rahmen, beim Rahmen des schwarzen Buchs nicht.
-- Gemessen: freie Breite im zurückgedrehten Rahmen (bis Alpha > 30 %) auf der Höhe der Oberkante der ersten und der
-- Unterkante der zweiten Textzeile. Rot, solange ein Pergament-Rahmen dort mehr als 1 Einheit schmaler ist als der
-- Rahmen des schwarzen Buchs (das Vorbild, in dem dieselben Wörter stehen).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ANG = { nr1 = -11, guild = -9, rache = 9, pardon = -6, suspect = 7, hunt = 8 }
local function load(file)
  local s = assert(J.read(J.DIR .. "Media/" .. file), file)
  return { s = s, w = s:byte(13) + s:byte(14) * 256, h = s:byte(15) + s:byte(16) * 256, off = 18 + s:byte(1) }
end
local function alpha(t, x, y)   -- x, y in Pixeln von oben links
  x, y = math.floor(x + 0.5), math.floor(y + 0.5)
  if x < 0 or y < 0 or x >= t.w or y >= t.h then return 0 end
  return t.s:byte(t.off + ((t.h - 1 - y) * t.w + x) * 4 + 4) / 255
end
-- freie Breite im Rahmen (zurückgedreht um deg) auf der Höhe dy über/unter der Mitte, in Einheiten eines Stempels der Breite W
local function free(t, dy, deg, W)
  local a = math.rad(deg)
  local ca, sa = math.cos(a), math.sin(a)
  local k = t.w / W
  local function run(dir)
    local n = 0
    while n < W do
      local x, y = dir * n * k, dy * k
      local rx, ry = x * ca - y * sa, x * sa + y * ca
      if alpha(t, t.w / 2 + rx, t.h / 2 + ry) > 0.3 then break end
      n = n + 0.25
    end
    return n
  end
  return run(1) + run(-1)
end
local function width(file, deg, dy, W)
  local t = load(file)
  -- der Drehsinn der Datei: der, in dem der Rahmen gerade liegt (die größere freie Breite)
  local a = math.min(free(t, dy, deg, W), free(t, -dy, deg, W))
  local b = math.min(free(t, dy, -deg, W), free(t, -dy, -deg, W))
  return math.max(a, b)
end
-- Oberkante der ersten und Unterkante der zweiten Zeile: Meldung 120x60 mit zwei Zeilen 11 pt (13 über/unter der Mitte),
-- Plakat 140x70 mit zwei Zeilen 13 pt (15 über/unter der Mitte)
local BOX = { { "Meldung 120x60", 120, 13, 96 }, { "Plakat 140x70", 140, 15, 104 } }
for _, b in ipairs(BOX) do
  for _, k in ipairs({ "nr1", "guild", "rache", "pardon", "suspect", "hunt" }) do
    local p = width("parchment_stamp_" .. k .. ".tga", ANG[k], b[3], b[2])
    local n = width("stamp_" .. k .. "_blank.tga", ANG[k], b[3], b[2])
    J.check(p >= n - 1, ("%s %-8s freie Breite an den Zeilenkanten: Pergament %5.1f, schwarzes Buch %5.1f (Textkasten %d)"):format(b[1], k, p, n, b[4]))
  end
end
J.done("j3_stempel")
