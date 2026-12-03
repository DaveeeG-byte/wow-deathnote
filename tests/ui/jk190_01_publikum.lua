-- jk01: das Blatt "Kopfgeld ausloben" sagt "Sehen 2 Kollegen mit Revenge Book.", obwohl das Teilen mit der Gilde aus ist
-- (guild.share = false) und Bounty.Set dann nichts in die Gilde sendet. Namen erfunden.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, L, BU = W.ns, W.L, W.ns.BountyUI
W.bounty("Taeter-Lamm", "Berta", 50); W.bounty("Boese-Wicht", "Carl", 70); W.tick(5)
check("Vorbedingung: zwei Kollegen mit Buch gehoert", (BU.Audience()) == 2, (BU.Audience()))
ns.Store.Setting("guild.share", false); W.tick(2)
local sent = 0
local C = W.AM.G and W.AM.G.C_ChatInfo or _G.C_ChatInfo
local o = C.SendAddonMessage
C.SendAddonMessage = function(pre, text, ch, to) if ch == "GUILD" then sent = sent + 1 end; return o(pre, text, ch, to) end
check("Vorbedingung: Kopfgeld gesetzt", ns.Guild.SetBounty("Taeter-Lamm", 33) == true)
W.tick(30)
check("Vorbedingung: nichts ging in die Gilde", sent == 0, sent)
local line = BU.AudienceLine()
check("Teilen aus: das Blatt nennt keine Kollegen als Publikum", line == L.BU_SEES_NONE, line)
J.done("jk01_publikum")
