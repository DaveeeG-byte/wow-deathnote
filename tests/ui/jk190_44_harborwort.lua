-- Jagd Kopfgeld jk44: der Freibeuter (harbor) nennt den Reiter Gesucht mit dem Wort fuer Kopfgelder; der neue Reiter
-- bekam deshalb ein eigenes Einbandwort (Prisengold, Doubloons, Oro ...). In frFR, zhCN und zhTW fehlt es: dort stehen
-- zwei Reiter nebeneinander, die beide "Kopfgelder" heissen ("Mises a prix" und "Primes", zh: Kopfgeld und Kopfgeld-Gold).
-- Aufruf: luajit jk44_harborwort.lua <projektpfad>      Exit 1 solange der Fehler besteht.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk4x.lua")(DIR, "jk44")
for _, lang in ipairs(K.LANGS) do
  local function word(theme, id)
    local _, _, tabs = K.book(theme, lang)
    for _, tb in ipairs(tabs) do if tb.id == id then return tb.label end end
  end
  local baseW, baseB = word("notebook", "wanted"), word("notebook", "bounty")
  local hW, hB = word("harbor", "wanted"), word("harbor", "bounty")
  if hW ~= baseW then
    K.check("harbor " .. lang .. ": Gesucht hat ein Einbandwort (" .. tostring(hW) .. "), Kopfgeld auch", hB ~= baseB,
      "Kopfgeld bleibt " .. tostring(hB))
  end
  K.check("harbor " .. lang .. ": zwei verschiedene Woerter", hW ~= hB, tostring(hW))
end
K.done("jk44 Einbandwort TAB_BOUNTY im Freibeuter, 21 Sprachen")
