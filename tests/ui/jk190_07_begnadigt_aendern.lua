-- jk07: eigenes Kopfgeld auf einen spaeter Begnadigten: das Blatt des Ziels bietet "Deins aendern" an, das Blatt
-- "Kopfgeld ausloben" lehnt dann jede Zahl ab ("Du hast ihn begnadigt"). Ein Knopf, der nie etwas tun kann.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, L, BU = W.ns, W.L, W.ns.BountyUI
ns.Store.AddManual("Boese Wicht"); ns.Guild.SetBounty("Boese-Wicht", 20); ns.Store.SetStatus("Boese-Wicht", "pardoned")
W.open(); W.tab("bounty"); W.settle()
local _, _, RP, P = W.frames()
BU.sel = "Boese-Wicht"; ns.UI.Refresh(); W.tick()
local S = P.bounty
local offered = S.bA:IsShown() and S.bA.text._text == L.BU_CHANGE
local works = false
if offered then
  W.click(S.bA)
  RP.bountyPost.gold:SetText("30")
  works = BU.DoPost() == true
end
check("'Deins aendern' wird nur angeboten, wenn es geht", (not offered) or works, RP.bountyPost and RP.bountyPost.msg._text)
J.done("jk07_begnadigt_aendern")
