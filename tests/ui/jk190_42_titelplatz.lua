-- Jagd Kopfgeld jk42: mit sechs Reitern beginnt das Band bei 152, der Buchtitel hat 122 Einheiten (22 bis 144, dann 8
-- Luft). Im Einband parchment ist "Revenge Book" in der kleinsten Stufe (16 pt, eigene Schrift) breiter als dieser
-- Platz: die Luft zum ersten Reiter schrumpft (UI-Mock: 3,3 statt 8; Bild-Werkzeug: der Titel beruehrt den Reiter).
-- In 1.8.0 stand der Titel in 19 pt mit 154 Einheiten Platz.
-- Aufruf: luajit jk42_titelplatz.lua <projektpfad>      Exit 1 solange der Fehler besteht.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk4x.lua")(DIR, "jk42")
for _, theme in ipairs(K.THEMES) do
  for _, lang in ipairs(K.LANGS) do
    local ns, F = K.book(theme, lang)
    local tw = K.BM.Unbounded(F.bookTitle) or 0
    local room = ns.UI.Kit.UX.FIT_BOOK_TITLE.width
    K.check(theme .. " " .. lang .. ": der Buchtitel passt in seinen Platz vor dem ersten Reiter", tw <= room + 0.5,
      ("%.1f breit, Platz %d, Schrift %s pt"):format(tw, room, tostring(F.bookTitle._fontSize)))
  end
end
K.done("jk42 Buchtitel und erster Reiter, 4 Einbaende x 21 Sprachen")
