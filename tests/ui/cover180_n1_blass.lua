-- 1.8.0 second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/n1_blass.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Nachjagd 1.8.0, Fund N-1: der blasseste Text des Buchs (Tinte mit Deckkraft sub * 0,8 = 0,64, Spalte „1.2.0 · older“
-- der Gildenchronik, Blatt „Wer das Buch hat“, GuildLogUI.lua:467, 11 pt) hält auf der Seite des Pergaments 4,5:1 nicht,
-- im schwarzen Buch schon. Gemessen wird die Seiten-Textur dort, wo die Zeilen stehen (rechte Seite, nicht gespiegelt;
-- Kästen u0, v0, u1, v1 mit v von oben, aus der Szene gc-chronik 760x560, enUS).
-- Aufruf: luajit n1_blass.lua <projektpfad>. Exit 1, solange das Pergament darunter liegt und das schwarze Buch nicht.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local M = J.mock()
local ns = M.Load()
local Th = ns.Theme
local function at(id, box)
  local t = Th.ParseColor(Th.Pick(id, "tint", "page")) or { 1, 1, 1 }
  local c = J.tgaMean(Th.Pick(id, "tex", "page"), box[1], box[2], box[3], box[4])
  local bg = { c[1] * t[1], c[2] * t[2], c[3] * t[3] }
  local a = Th.Pick(id, "tone", "sub") * 0.8
  return J.ratio(J.mix(Th.Color("ink", id), bg, a), bg), a
end
for row = 0, 3 do
  local box = { 0.468, 0.215 + row * 0.0408, 0.689, 0.238 + row * 0.0408 }
  local p, a = at("parchment", box)
  local n = at("notebook", box)
  J.check(p >= 4.5 or n < 4.5, ("Zeile %d, Deckkraft %.2f: Pergament %.2f:1, schwarzes Buch %.2f:1 (nötig 4,5)"):format(row + 1, a, p, n))
end
J.done("n1_blass")
