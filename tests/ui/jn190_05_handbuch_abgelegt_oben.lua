-- jn05: U12 moved the switch "Open · Filed" of Unsolved to the top, next to the search field (CHANGELOG: "Unsolved
-- shows Open · Filed at the top"). The manual's chapter Unsolved, paragraph 3, still says it shows "at the bottom
-- left" (deDE "unten links", frFR "en bas à gauche", ... in every language).
-- usage: luajit jn05_handbuch_abgelegt_oben.lua <project>   (exit 1 while the bug stands)
local WT = (arg[1] or "."):gsub("/+$", "")
arg[0] = WT .. "/tests/ui/jn05.lua"   -- the project's helpers look for their siblings next to arg[0]
local X = dofile(WT .. "/tests/ui/_fe160.lua")
local J = X.J
local WORDS = { deDE = "unten", enUS = "bottom", frFR = "en bas" }
for _, code in ipairs({ "deDE", "enUS", "frFR" }) do
  local t0 = 1700000000 + 1000
  local db = { days = 50, dayAt = math.floor(t0 / 86400) - 1,
    enemies = { ["Alt-Ling"] = { suspected = 1, status = "suspect", day = 1, deaths = { { t = t0 - 99999, role = "suspect" } } } } }
  local W = X.world(WT, code, db)
  local ns, L = W.ns, W.L
  W.kill("Grimm", "Bart", nil, time() - 500)
  W.open(); W.tab("open")
  local _, LP = W.frames()
  -- 1.9.0 package 3 (rewritten): "Open · Filed" became the views of the Death Log, "Deaths · Unsolved · Filed away" at its
  -- top right (LP.jviews); the old switch stays only for the claims before the restart
  local sw = LP.jviews
  J.check(code .. ": Vorbedingung: Umschalter Offen · Abgelegt steht", sw and sw:IsVisible())
  local _, sb, _, sh = W.BM.RectUI(sw)
  local _, pb, _, ph = W.BM.RectUI(LP)
  local top = sb and pb and (sb + sh / 2) > (pb + ph / 2)
  J.check(code .. ": Vorbedingung: er steht in der oberen Haelfte der Seite (U12)", top == true,
    ("Umschalter unten %.0f, Seite %.0f bis %.0f"):format(sb or -1, pb or -1, (pb or 0) + (ph or 0)))
  local says = L.MANUAL_UNSOLVED_3:find(WORDS[code], 1, true) ~= nil
  J.check(code .. ": die Gebrauchsanweisung sagt nicht mehr, er stehe unten", not (top and says), L.MANUAL_UNSOLVED_3)
end
J.done()
