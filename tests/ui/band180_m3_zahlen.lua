-- 1.8.0 band, second fix round: copy of the after-hunt's proof dev/berichte/180/jagd-tests/m3_zahlen.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- Nachjagd Band M3: GF.BandSize setzt bei jedem Aufruf ohne Messwert (der Client liefert keine Breite) alle Reiter auf
-- ihr nacktes Wort zurueck (t.text:SetText(t.label)) und merkt sich die Groesse nicht. UX.UpdateTabs ruft es fuer jeden
-- Reiter einzeln: jeder Reiter verliert die Zahl, die der vorige Durchlauf gesetzt hat. Das schwarze Buch behaelt sie.
-- Nachgestellt mit der Attrappe ohne Breiten (BM.measure = false: GetStringWidth liefert nichts).
-- Aufruf: luajit m3_zahlen.lua <projekt>   Exit 1, solange ein Reiter eines eigenen Bands seine Zahl verliert.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "m3_zahlen")
local bad = 0
for _, id in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, code in ipairs({ "deDE", "enUS" }) do
    local ns = K.world(code, { before = function(_, BM)
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = id } }, enemies = {}, deaths = {} }
      BM.measure = false
    end })
    for i = 1, 3 do ns.Store.AddManual("Grimwald" .. i, "Beispiel") end
    K.tick(30); K.settle()
    ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
    local F = rawget(K.G, "DeathNoteFrame")
    local t1 = F.tabs[1]
    local txt = tostring(t1.text._text)
    local ok = txt:find("3", 1, true) ~= nil
    io.write(("%-9s %s  erster Reiter %-22q %s\n"):format(id, code, txt, ok and "mit Zahl" or "OHNE Zahl (3 Eintraege)"))
    if not ok then bad = bad + 1 end
  end
end
io.write(("m3_zahlen: %d Faelle ohne Zahl\n"):format(bad))
os.exit(bad == 0 and 0 or 1)
