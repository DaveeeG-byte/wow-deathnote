-- 1.8.0 fixer: copy of dev/berichte/180/jagd-tests/_lib.lua (the hunt of 1.8.0), the shared part of tests/ui/cover180_j*.lua
-- Gemeinsames der Belegtests der Jagd 1.8.0. Aufruf jedes Tests: luajit j<nr>_<wort>.lua <projektpfad>
-- Exit 1, solange der Fehler besteht, Exit 0, wenn er behoben ist.
local J = {}
J.ROOT = (arg[1] or "."):gsub("/+$", "")
J.DIR = J.ROOT .. "/DeathNote/"
function J.mock()
  arg[0] = J.ROOT .. "/tests/jagd.lua"          -- tests/mock_wow.lua leitet den Addon-Ordner aus arg[0] ab
  package.path = J.ROOT .. "/tests/?.lua;" .. J.ROOT .. "/tests/ui/?.lua;" .. package.path
  return require("mock_wow")
end
function J.read(p) local f = io.open(p, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
-- unkomprimierte 32-Bit-TGA, Ursprung unten links: Mittelwert r, g, b (0..1) im Kasten u0..u1, v0..v1 (v von oben)
function J.tgaMean(file, u0, v0, u1, v1)
  local s = assert(J.read(J.DIR .. "Media/" .. file), file)
  local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
  local off = 18 + s:byte(1)
  local r, g, b, n = 0, 0, 0, 0
  for yt = math.floor(v0 * h), math.min(h - 1, math.ceil(v1 * h) - 1) do
    local y = h - 1 - yt
    for x = math.floor(u0 * w), math.min(w - 1, math.ceil(u1 * w) - 1) do
      local i = off + (y * w + x) * 4
      b, g, r, n = b + s:byte(i + 1), g + s:byte(i + 2), r + s:byte(i + 3), n + 1
    end
  end
  return { r / n / 255, g / n / 255, b / n / 255 }
end
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
function J.L(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
function J.mix(fg, bg, a) return { fg[1] * a + bg[1] * (1 - a), fg[2] * a + bg[2] * (1 - a), fg[3] * a + bg[3] * (1 - a) } end
function J.ratio(a, b) local x, y = J.L(a), J.L(b); return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) end
J.bad = 0
function J.check(cond, text)
  if cond then io.write("  ok    ", text, "\n") else J.bad = J.bad + 1; io.write("  FEHLER ", text, "\n") end
end
function J.done(name)
  io.write(("%s: %s\n"):format(name, J.bad == 0 and "behoben (Exit 0)" or (J.bad .. " Beleg(e), Fehler besteht (Exit 1)")))
  os.exit(J.bad == 0 and 0 or 1)
end
return J
