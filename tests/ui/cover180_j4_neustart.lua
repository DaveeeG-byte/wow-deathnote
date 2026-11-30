-- 1.8.0 fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/j4_neustart.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (cover180_*) with the project root as argument.
-- Jagd 1.8.0, Fund 4: Update bei laufendem Client, danach nur /reload. Der Client kennt neue Dateien (und die neue TOC)
-- erst nach einem Neustart: Themes\parchment.lua wird nicht geladen, Start.lua (schon bekannt) aber in der neuen Fassung.
-- Dann sagt news180 „ein vierter Einband … zu wählen unter …“, der Einband ist aber nicht da, und der Merker news180
-- ist gesetzt: die Zeile kommt nach dem Neustart nicht wieder.
-- Nachgestellt: alle Dateien von 1.8.0 außer Themes/parchment.lua. Rot, solange die Zeile kommt, obwohl der Einband fehlt.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
local realLoad = loadfile
_G.loadfile = function(p, ...)
  if type(p) == "string" and p:find("Themes/parchment.lua", 1, true) then return function() end end
  return realLoad(p, ...)
end
arg[1] = ROOT; arg[0] = ROOT .. "/tests/ui/jagd.lua"   -- tests/mock_wow.lua leitet den Addon-Ordner aus arg[0] ab
local K = dofile(ROOT .. "/tests/ui/_mv164.lua")
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
for _, code in ipairs({ "enUS", "deDE" }) do
  local st = { welcomed = true, firstRun = "done", lang = code, news171 = true, news170 = true, news164 = true,
    news160 = true, news150 = true, news140 = true }
  local d = { version = 5, settings = st, enemies = {}, deaths = {} }
  local W = K.world(code, { db = d })
  W.tick(60)
  local ns = W.ns
  local known = ns.Theme.Known("parchment")
  local said = 0
  local head = plain(ns.L.CHAT_NEWS_180):match("^[^{]+")
  for _, l in ipairs(W.chat()) do if plain(l):find(head, 1, true) then said = said + 1; io.write("  Chat: ", plain(l), "\n") end end
  J.check(not known, code .. ": Nachstellung stimmt, der Einband ist nicht registriert")
  J.check(known or said == 0, code .. ": keine Zeile news180, solange der Einband fehlt (Zeilen: " .. said .. ")")
  J.check(known or st.news180 == nil, code .. ": Merker news180 bleibt offen, bis der Einband da ist (" .. tostring(st.news180) .. ")")
  -- der Befehl aus der Zeile
  W.slash("theme parchment")
  J.check(known or ns.Theme.StoredChoice() ~= "parchment", code .. ": Gegenprobe, /dn theme parchment kennt ihn hier nicht")
end
J.done("j4_neustart")
