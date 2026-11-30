-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j1_rand.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund 1: Text steht auf den angesengten Rändern von Seite und Plakat des Pergaments.
-- Gemessen wird die Textur dort, wo der Text wirklich steht: Kästen (u0, v0, u1, v1; v von oben, in Texturkoordinaten,
-- die linke Seite ist im Buch gespiegelt, hier schon zurückgerechnet) aus dem gerenderten Buch 760x560, Szenen
-- buch-gesucht, buch-voll, buch-voll-journal (enUS). Kleiner Text braucht 4,5:1, Text ab 16 pt 3:1.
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
  -- was, Textur, Kasten, Farbe, Deckkraft, nötig
  { "Rangzahl 1. (rot, 19 pt), linke Seite außen",        page,  { 0.911, 0.095, 0.937, 0.117 }, "accent", 1, 3 },
  { "Rangzahl 46. (Tinte, 19 pt), linke Seite außen",     page,  { 0.911, 0.095, 0.970, 0.117 }, "ink", 1, 3 },
  { "Stand 2 : 5 (rot, 10 pt), linke Seite am Falz",      page,  { 0.074, 0.154, 0.125, 0.167 }, "accentSmall", 1, 4.5 },
  { "Sortierung Rank (11 pt), linke Seite oben am Falz",  page,  { 0.072, 0.038, 0.139, 0.052 }, "ink", tone("hint"), 4.5 },
  { "Filter (11 pt), linke Seite oben",                   page,  { 0.228, 0.038, 0.293, 0.052 }, "ink", tone("hint"), 4.5 },
  { "Suchfeld Search or add (16 pt), linke Seite oben",   page,  { 0.450, 0.030, 0.786, 0.056 }, "ink", tone("hand"), 3 },
  { "Reiter Causes im Sterbebuch (11 pt), oben am Falz",  page,  { 0.047, 0.034, 0.149, 0.048 }, "ink", tone("hint"), 4.5 },
  { "Reiter All im Sterbebuch (11 pt), oben",             page,  { 0.230, 0.034, 0.264, 0.048 }, "ink", 1, 4.5 },
  { "8 CANDIDATES (rot, 10 pt), linke Seite am Falz",     page,  { 0.072, 0.154, 0.276, 0.167 }, "accentSmall", 1, 4.5 },
  { "Strike (13 pt), Plakat unten",                       paper, { 0.717, 0.939, 0.827, 0.963 }, "ink", tone("hint"), 4.5 },
}
for _, c in ipairs(CASES) do
  local bg = J.tgaMean(c[2], c[3][1], c[3][2], c[3][3], c[3][4])
  local r = J.ratio(J.mix(col(c[4]), bg, c[5]), bg)
  J.check(r >= c[6], ("%-52s %5.2f:1 (nötig %.1f)"):format(c[1], r, c[6]))
end
J.done("j1_rand")
