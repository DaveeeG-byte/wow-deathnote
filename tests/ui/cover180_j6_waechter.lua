-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j6_waechter.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund: zwei Wächter sehen das Pergament nicht dort, wo es anders ist als die alten Einbände.
-- (a) Der Kontrastwächter (tests/ui/gesamtschau.lua) und tests/test_theme_parchment_kontrast.lua mitteln nur die Mitte
--     der Textur (Zeilen 25 bis 75 %, Spalten 15 bis 85 %). Die angesengten Ränder des Pergaments liegen außerhalb;
--     dort steht aber Text (Fund 1). Rot, solange die Mitte gut misst und zugleich mehr als 10 % der Fläche von Seite
--     oder Plakat für den Hinweis-Ton unter 3:1 liegen (im schwarzen Buch: 0 bis 1 %).
-- (b) tests/ui/theme_fallback.lua (Rückfallfarben, wenn eine Textur nicht lädt) läuft nur über harbor und trade.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local M = J.mock()
local ns = M.Load()
local Th = ns.Theme
local function share(id, key)
  local file = Th.Pick(id, "tex", key)
  local tint = Th.ParseColor(Th.Pick(id, "tint", key)) or { 1, 1, 1 }
  local ink, a = Th.Color("ink", id), Th.Pick(id, "tone", "hint")
  local low, n = 0, 0
  for i = 0, 31 do for k = 0, 31 do
    local c = J.tgaMean(file, k / 32, i / 32, (k + 1) / 32, (i + 1) / 32)
    c = { c[1] * tint[1], c[2] * tint[2], c[3] * tint[3] }
    n = n + 1
    if J.ratio(J.mix(ink, c, a), c) < 3 then low = low + 1 end
  end end
  local m = J.tgaMean(file, 0.15, 0.25, 0.85, 0.75)
  m = { m[1] * tint[1], m[2] * tint[2], m[3] * tint[3] }
  return low / n, J.ratio(J.mix(ink, m, a), m)
end
for _, key in ipairs({ "page", "paper" }) do
  local s, mid = share("parchment", key)
  local sn = share("notebook", key)
  J.check(not (mid >= 4.5 and s > 0.10), ("(a) %s: Mitte misst %.2f:1 (Wächter grün), aber %.0f %% der Fläche unter 3:1 für den Hinweis-Ton (schwarzes Buch %.0f %%)"):format(key, mid, s * 100, sn * 100))
end
local src = J.read(J.ROOT .. "/tests/ui/theme_fallback.lua") or ""
J.check(src:find("parchment", 1, true) ~= nil or src:find("Theme.List", 1, true) ~= nil, "(b) tests/ui/theme_fallback.lua prüft auch das Pergament")
J.done("j6_waechter")
