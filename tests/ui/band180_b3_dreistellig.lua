-- 1.8.0 band fixer: copy of the hunt's proof dev/berichte/180/jagd-tests/b3_dreistellig.lua (exit 1 while the finding stands).
-- Run by tests/ui/run.sh (band180_*) with the project root as argument.
-- 1.9.0 package 3 (rewritten): Unsolved is a view of the Death Log, the band carries GF.BandN tabs (four here, five with
-- BountyUI.lua); the red number stands on the Death Log. The rule is the same: nothing cut that fits in the black book.
-- Jagd Band 1.8.0, Fund B-3: fünf Reiter, dreistellige Zahl, Sprachen mit Rückfall-Schrift (ruRU, ukUA).
-- Die Reiter schreiben dort weiter in der Schrift des Spiels (gleiche Textbreite wie vor dem Bau), das eigene Band nimmt
-- ihnen aber Platz: `inset` (harbor 2, parchment 4 je Seite) geht vom Textfeld ab, und weil die Reihe mit fünf Reitern
-- schon voll ist, wird nichts breiter. Ergebnis: Reiter, die im schwarzen Buch und vor dem Bau passten, gelten als
-- breiter sind als ihr Textfeld (im Client „…“, voller Text nur im Tooltip).
-- Gemessen mit den Breiten der Attrappe des Projekts (tests/ui/mock.lua). Die Zahl kommt über GF.TabText, damit der
-- Test keine hundert Einträge anlegen muss.
-- Aufruf: luajit b3_dreistellig.lua <projektpfad>. Exit 1, solange ein Reiter im Einband breiter ist als sein Textfeld,
-- der im schwarzen Buch derselben Sprache mit demselben Wort und derselben Zahl passt.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_j180")
local ROOT = J.ROOT
arg[1] = ROOT
local K = dofile(ROOT .. "/tests/ui/layout_kit.lua")(ROOT, "b3_dreistellig")
local function cuts(code, theme, n)
  local ns = K.world(code, { before = function()
    _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = code, ui = { theme = theme } }, enemies = {}, deaths = {} }
  end })
  ns.Store.AddManual("Grimwald", "Beispiel")
  K.tick(30); K.settle()
  ns:Fire("TOGGLE_UI"); K.tick(); K.settle()
  local F = rawget(K.G, "DeathNoteFrame")
  local GF = ns.UI.JK.GF
  GF.TabText = function(t, on)
    if t.id == "record" then return t.label end
    if t.id == "journal" then return t.label .. "  " .. (on and ns.Look.HEX.tabOnAccent or ns.Look.HEX.accentOnCover) .. n .. "|r" end
    return t.label .. "  " .. n
  end
  F.tabSig = nil
  ns.UI.JK.Refresh(); K.tick(); K.settle()
  local out, shown = {}, 0
  for _, t in ipairs(F.tabs) do
    if t:IsShown() then
      shown = shown + 1
      local w, field = t.text:GetStringWidth() or 0, t.text._w or 0
      out[t.id] = { cut = w > field + 0.5, text = (tostring(t.text._text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")),
        w = t.text:GetStringWidth() or 0, field = t.text._w or 0 }
    end
  end
  return out, shown, GF.BandN and GF.BandN() or 5
end
for _, code in ipairs({ "ruRU", "ukUA" }) do
  local base, n0, want = cuts(code, "notebook", 123)
  J.check(n0 == want, code .. ": alle Reiter des Bands im schwarzen Buch (" .. n0 .. ")")
  for _, theme in ipairs({ "harbor", "parchment" }) do
    local c, n, want2 = cuts(code, theme, 123)
    J.check(n == want2, code .. " " .. theme .. ": alle Reiter des Bands (" .. n .. ")")
    for _, id in ipairs({ "wanted", "open", "journal", "guild", "record" }) do
      local a, b = c[id], base[id]
      if a and b and a.text == b.text then      -- nur gleiche Wörter (das Kaperbuch hat für vier Reiter eigene)
        J.check(not a.cut or b.cut, ("%s %s Reiter %s „%s“: Text %.1f in Feld %.1f, zu breit %s (schwarzes Buch „%s“: %.1f in %.1f, zu breit %s)"):format(
          code, theme, id, a.text, a.w, a.field, tostring(a.cut), b.text, b.w, b.field, tostring(b.cut)))
      end
    end
  end
end
J.done("b3_dreistellig")
