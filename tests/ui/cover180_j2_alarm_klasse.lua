-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j2_alarm_klasse.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund 2: der Name im Alarm steht in der Klassenfarbe des Spiels (Alert.lua: popup.name:SetTextColor(
-- Look.ClassRGB(e.class))) auf dem Einband. Auf dem hellbraunen Leder des Pergaments halten mehrere Klassenfarben
-- nicht einmal 3:1 (der Name ist 22 pt, bei langen Namen 16 pt). Gemessen gegen den Ausschnitt des Leders, den der
-- Alarm zeigt (bg:SetTexCoord(0, 1, 0.2, 0.5)), Textur mal Tönung. Zum Vergleich das schwarze Buch.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local M = J.mock()
local ns = M.Load()
local Th = ns.Theme
local CLASSES = { { "WARRIOR", "#c79c6e" }, { "PALADIN", "#f58cba" }, { "HUNTER", "#abd473" }, { "ROGUE", "#fff569" },
  { "PRIEST", "#ffffff" }, { "SHAMAN", "#0070de" }, { "MAGE", "#69ccf0" }, { "WARLOCK", "#9482c9" }, { "DRUID", "#ff7d0a" } }
local function leather(id)
  local c = J.tgaMean(Th.Pick(id, "tex", "cover"), 0, 0.2, 1, 0.5)
  local t = Th.ParseColor(Th.Pick(id, "tint", "cover")) or { 1, 1, 1 }
  return { c[1] * t[1], c[2] * t[2], c[3] * t[3] }
end
local P, N = leather("parchment"), leather("notebook")
for _, c in ipairs(CLASSES) do
  local rgb = Th.ParseColor(c[2])
  local r, rn = J.ratio(rgb, P), J.ratio(rgb, N)
  J.check(r >= 3, ("Name im Alarm, Klasse %-8s auf dem Leder des Pergaments %5.2f:1 (nötig 3.0; schwarzes Buch %5.2f:1)"):format(c[1], r, rn))
end
for _, role in ipairs({ "classUnknown", "classOther" }) do
  local r = J.ratio(Th.Color(role, "parchment"), P)
  J.check(r >= 3, ("Name im Alarm, %-14s auf dem Leder des Pergaments %5.2f:1 (nötig 3.0)"):format(role, r))
end
-- die Hinweiszeile des Alarms (10 pt, Rolle hint) dort, wo sie steht (unterer Teil des Ausschnitts, Kasten aus dem
-- gerenderten Alarm 384x108, enUS): das Leder ist dort heller als im Mittel, auf das der Bauer gemessen hat
do
  local c = J.tgaMean(Th.Pick("parchment", "tex", "cover"), 0.222, 0.455, 0.639, 0.481)
  local t = Th.ParseColor(Th.Pick("parchment", "tint", "cover")) or { 1, 1, 1 }
  local bg = { c[1] * t[1], c[2] * t[2], c[3] * t[3] }
  local r = J.ratio(Th.Color("hint", "parchment"), bg)
  J.check(r >= 4.5, ("Hinweiszeile des Alarms (10 pt) auf dem Leder unter ihr %5.2f:1 (nötig 4.5)"):format(r))
end
J.done("j2_alarm_klasse")
