-- 1.10.0 announce (P6 of the orchestrator's notes): the two buttons on the board notice take their own clicks (they lie
-- above the clickable slip), and "Bid too" opens the book with the sheet "Post a bounty" for the target, also when the
-- book was closed and also in combat (the book and the sheet are no secure frames). All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

for _, combat in ipairs({ false, true }) do
  local tag = combat and "im Kampf" or "ausserhalb"
  local W = X.world("deDE")
  local ns = W.ns
  W.bounty("Knopf-Ziel", "Anna", 50)
  W.tick(5)
  local b = W.board()
  check(tag .. ": Meldung steht", b ~= nil)
  if b then
    check(tag .. ": der Knopf bekommt den Klick, nicht der Zettel", W.BM.TopFrame(b, b.dnBoardBid) == b.dnBoardBid
      and W.BM.TopFrame(b, b.dnBoardAdopt) == b.dnBoardAdopt)
    local F = rawget(W.G, "DeathNoteFrame")
    check(tag .. ": Buch zu", not (F and F:IsShown()))
    if combat then W.BM.combat = true; W.AM.inCombat = true end
    b.dnBoardBid._scripts.OnClick(b.dnBoardBid, "LeftButton")
    W.tick(0.2)
    F = rawget(W.G, "DeathNoteFrame")
    local _, _, RP = ns.UI.Kit.Frames()
    local R = RP and RP.bountyPost
    check(tag .. ": Buch offen", F and F:IsShown(), F)
    check(tag .. ": Blatt Kopfgeld ausloben sichtbar", R and R:IsVisible())
    check(tag .. ": mit dem Ziel", R and tostring(R.name:GetText()):find("Knopf Ziel", 1, true) ~= nil, R and R.name:GetText())
    check(tag .. ": Meldung bleibt, ihr Knopf geht", b:IsShown() and not b.dnBoardBid:IsShown())
  end
  local n, e = W.errs()
  check(tag .. ": keine Fehler", n == 0, e)
end
X.done("an1100 knoepfe")
