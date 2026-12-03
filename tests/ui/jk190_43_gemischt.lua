-- Jagd Kopfgeld jk43: im schwarzen Buch (kein eigenes Band) wird jeder Reiter einzeln eingepasst, mit sechs Reitern
-- bis 9 pt (GF.FIT_TAB6). Schon mit zweistelligen Zahlen stehen dann 11 pt und 9 pt nebeneinander in einer Reihe
-- (1.8.0: hoechstens 11 und 10). Die Einbaende mit eigenem Band waehlen eine Groesse fuer alle Reiter.
-- Aufruf: luajit jk43_gemischt.lua <projektpfad>      Exit 1 solange der Fehler besteht.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk4x.lua")(DIR, "jk43")
for _, num in ipairs({ "42", "999" }) do
  for _, lang in ipairs(K.LANGS) do
    local _, _, tabs = K.book("notebook", lang, num)
    local lo, hi = 99, 0
    for _, tb in ipairs(tabs) do local s = tb.text._fontSize or 11; lo = math.min(lo, s); hi = math.max(hi, s) end
    K.check(("notebook %s, Zahl %s: Reiter einer Reihe hoechstens 1 pt auseinander"):format(lang, num), hi - lo <= 1,
      lo .. " und " .. hi .. " pt")
  end
end
K.done("jk43 Schriftgroessen der Reiter in einer Reihe, schwarzes Buch x 21 Sprachen")
