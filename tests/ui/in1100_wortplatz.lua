-- 1.10.0 input (fix N1 b): the word left of the keyword over the value is never cut, in all 21 languages, also in
-- the tightest case: a stamp of the second place (REVENGE TAKEN) moves the value to the left, the keyword is the wider
-- one (BOOK VALUE: no posted bounty) and the word is "post" or, with an own bounty, "change". Where the word does not
-- fit even at 9 pt, the language's short word (POSTER_WORD_*_SHORT) stands. The width is the estimate of the proof
-- tests (tests/belege/_kopf_ui.lua). Names made up. Usage: luajit tests/ui/in1100_wortplatz.lua <project>
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
for _, code in ipairs(X.CODES) do
  local W = X.world(code)
  local ns, L, BM = W.ns, W.L, W.BM
  BM.measure = true
  local key = W.kill("Grimm", "Bart")
  ns.Store.Get(key).revenge = 2
  W.open()
  local P = select(4, W.kit().Frames())
  local E = P.enemy
  for _, own in ipairs({ false, true }) do
    if own then ns.Guild.SetBounty(key, 40); W.tick() end
    ns.UI.ShowEnemy(key); W.tick()
    local B = E.postBounty
    local shifted = E.bountyX == -62
    local t = B.text:GetText() or ""
    local cut = B.text:IsTruncated() or (Look and false)
    local tw = (B.text.GetUnboundedStringWidth and B.text:GetUnboundedStringWidth()) or B.text:GetStringWidth() or 0
    check(("%s %s: Stempel rueckt den Wert (enger Fall)"):format(code, own and "aendern" or "ausloben"), shifted, tostring(E.bountyX))
    check(("%s %s: Wort sichtbar und nicht abgeschnitten (%q, %.0f von %.0f)"):format(code, own and "aendern" or "ausloben",
      t, tw, B:GetWidth()), B:IsVisible() and t ~= "" and not t:find("…", 1, true) and not cut and tw <= B:GetWidth() + 0.5)
    local want = own and { L.POSTER_WORD_CHANGE, L.POSTER_WORD_CHANGE_SHORT } or { L.POSTER_WORD_POST, L.POSTER_WORD_POST_SHORT }
    check(("%s %s: das Wort der Sprache (lang oder kurz)"):format(code, own and "aendern" or "ausloben"), t == want[1] or t == want[2], t)
  end
  local n, er = W.errs()
  check(code .. ": keine Fehler", n == 0, er)
end
X.done("in1100_wortplatz")
