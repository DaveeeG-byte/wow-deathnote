-- 1.8.0 band fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/b1_zwischenstand.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- Jagd Band 1.8.0, Fund B-1: Update bei laufendem Client, danach /reload. Die neue Lua läuft, die neuen Dateien
-- (Schriften, Bandbilder *_tab.tga, *_tab_on.tga, *_rail.tga) kennt der Client erst nach einem Neustart.
-- Die Schrift fällt richtig auf die Client-Schrift zurück. Das Bild der offenen Lasche fällt auf die Rückfallfarbe
-- fallback.tabOn zurück, die nur das schwarze Buch setzt (dunkelgrau 0,20 / 0,19 / 0,18); der Text der offenen Lasche
-- bleibt aber in der dunklen Farbe tabOn des Einbands (für die helle Lasche gedacht): dunkel auf dunkel.
-- Nachgestellt mit der Attrappe: SetFont der eigenen Schrift und SetTexture liefern false.
-- Aufruf: luajit b1_zwischenstand.lua <projektpfad>. Exit 1, solange der offene Reiter unter 4,5:1 liegt.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
arg[1] = ROOT
local K = dofile(ROOT .. "/tests/ui/layout_kit.lua")(ROOT, "b1_zwischenstand")
for _, theme in ipairs({ "harbor", "trade", "parchment" }) do
  local code = "enUS"
  local ns = K.world(code, { before = function(AM, BM)
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = theme } }, enemies = {}, deaths = {} }
    BM.ownFontFails = true; BM.textureFails = true
  end })
  ns.Store.AddManual("Grimwald", "Beispiel")
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  local F = rawget(K.G, "DeathNoteFrame")
  for _, t in ipairs(F.tabs) do
    if t:IsShown() and t.skinOff then
      local on = t.skinOn[2]:IsShown()
      local bg = (on and t.skinOn or t.skinOff)[2]._color
      local r, g, b = t.text._tc[1], t.text._tc[2], t.text._tc[3]
      local c = bg and J.ratio({ r, g, b }, bg) or 0
      J.check(c >= 4.5, ("%s Reiter %s (%s): Text %.2f/%.2f/%.2f auf Rückfallfarbe %s = %.2f:1 (nötig 4,5)"):format(
        theme, t.id, on and "offen" or "zu", r, g, b, bg and ("%.2f/%.2f/%.2f"):format(bg[1], bg[2], bg[3]) or "keine", c))
    end
  end
  K.BM.ownFontFails = false; K.BM.textureFails = false
end
J.done("b1_zwischenstand")
