-- jk09: Zwischenstand nach einem Update bei laufendem Spiel (Payday.lua und BountyUI.lua fehlen bis zum Neustart): der
-- Reiter Kopfgeld fehlt, die Ansprueche stehen unter Zu klaeren > Ansprueche, aber die Gebrauchsanweisung (Kapitel Zu
-- klaeren, Absatz 3; "?" in dieser Ansicht oeffnet jetzt genau dieses Kapitel) schickt den Spieler in den Reiter
-- Kopfgeld, und Erste Schritte zaehlt den Reiter auf.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE", { ohne = true })
local ns, L = W.ns, W.L
check("Vorbedingung: Zwischenstand", ns.BountyUI == nil and ns.Payday == nil)
ns.Feud.AddClaim("Taeter-Lamm", "Taeter Lamm", "Carl Kraut", time() - 60, 30, ns.Util.PlayerFullName())
W.open(); ns.FeudUI.ShowClaims(); W.settle()
check("Vorbedingung: Ansprueche stehen unter Zu klaeren", ns.UI.Kit.state.filter == "open" and ns.FeudUI.oview == "claims")
local D = ns.UI.Manual(true)
local ctx = ns.UI.Kit.GF.ManualContext()
local ch = D.chapters[ctx]
check("Vorbedingung: ? oeffnet ein Kapitel", ch ~= nil, ctx)
local says
for i, p in ipairs(ch and ch.paras or {}) do if p[2]:find(L.TAB_BOUNTY, 1, true) and p[2]:find(L.VIEW_CLAIMS, 1, true) then says = p[2] end end
check("das Kapitel hinter ? schickt nicht in einen Reiter, den es nicht gibt", says == nil, says)
J.done("jk09_zwischenstand")
