-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j7_nebenansichten.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund 5: dasselbe wie Fund 1 in den Nebenansichten, in denen Plakat, Seite oder Zettel in ein kleineres
-- Maß gestreckt werden: Groll-Zettel (Plakat in 210x174: der angesengte Rand nimmt mehr vom Blatt), Gildenchronik
-- (Zeitspalte am Falz, „Back to the book“ unten außen), Fenster „Aushängen“ (Plakat in 360x252).
-- Kästen (u0, v0, u1, v1; v von oben) aus den gerenderten Szenen rachsucht-8, gc-chronik, sh-fenster-gilde (enUS).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local M = J.mock()
local ns = M.Load()
local Th = ns.Theme
local ID = "parchment"
local function col(role) return Th.Color(role, ID) end
local function tone(role) return Th.Pick(ID, "tone", role) end
local page, paper = Th.Pick(ID, "tex", "page"), Th.Pick(ID, "tex", "paper")
local CASES = {
  { "Groll-Zettel, Kopf ATTACKED (rot, 10 pt)",                  paper, { 0.050, 0.040, 0.407, 0.078 }, "accentSmall", 1, 4.5 },
  { "Gildenchronik, Zeitspalte just now (10 pt) am Falz",        page,  { 0.043, 0.163, 0.155, 0.181 }, "ink", tone("hand"), 4.5 },
  { "Gildenchronik, Back to the book (13 pt) unten außen",       page,  { 0.668, 0.943, 0.950, 0.962 }, "ink", tone("hint"), 4.5 },
  { "Fenster Aushängen, Close (13 pt) unten rechts",             paper, { 0.857, 0.897, 0.947, 0.940 }, "ink", tone("hint"), 4.5 },
}
for _, c in ipairs(CASES) do
  local bg = J.tgaMean(c[2], c[3][1], c[3][2], c[3][3], c[3][4])
  local r = J.ratio(J.mix(col(c[4]), bg, c[5]), bg)
  J.check(r >= c[6], ("%-56s %5.2f:1 (nötig %.1f)"):format(c[1], r, c[6]))
end
J.done("j7_nebenansichten")
