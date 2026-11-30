-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j5_name_klein.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund: /dn theme <Name> findet den Namen des Pergaments nicht, wenn er in ruRU oder ukUA klein
-- geschrieben wird (so tippt man im Chat), und nicht in Großbuchstaben in csCZ, huHU, trTR: Theme.FromName und
-- Locale.themeNames senken nur ASCII (string.lower). CHANGELOG 1.8.0 verspricht „or its name in your language“,
-- der Test des Bauers „in any case“. Altbestand der Namenssuche, trifft den neuen Namen genauso.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local M = J.mock()
local CASES = { { "ruRU", "старый пергамент" }, { "ruRU", "СТАРЫЙ ПЕРГАМЕНТ" }, { "ukUA", "старий пергамент" },
  { "csCZ", "STARÝ PERGAMEN" }, { "huHU", "A RÉGI PERGAMEN" }, { "trTR", "ESKİ PARŞÖMEN" } }
for _, c in ipairs(CASES) do
  M.locale = c[1]
  local ns = M.Load({})
  _G.SlashCmdList.DEATHNOTE("theme " .. c[2])
  J.check(ns.Theme.StoredChoice() == "parchment", ("%s: /dn theme %s -> %s"):format(c[1], c[2], tostring(ns.Theme.StoredChoice())))
end
J.done("j5_name_klein")
