-- jk02: ein halber Name ("Grimm") im Blatt wird ohne Hinweis angenommen: das Kopfgeld liegt auf dem Platzhalter
-- "Grimm-<Realm>". Lernt das Buch den Nachnamen (Eintrag zieht nach "Grimm-Bart"), bleibt das Kopfgeld verwaist zurueck:
-- Ausgelobt zeigt "Grimm Forever", am Eintrag Grimm Bart steht kein Kopfgeld, ein Kill bringt keinen Anspruch.
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, BU = W.ns, W.ns.BountyUI
W.open(); W.tab("bounty"); W.settle()
local _, _, RP = W.frames()
BU.OpenPost(); W.tick()
local R = RP.bountyPost
R.name:SetText("Grimm"); R.gold:SetText("25"); W.tick()
local ok = BU.DoPost()
if ok ~= true then
  check("halber Name abgelehnt: mit eigenem Grund", R.msg._text ~= nil and R.msg._text ~= "" and R.msg._text ~= W.L.BU_ERR_GOLD, R.msg._text)
  J.done("jk02_halbname")
end
local key = ns.Store.Upsert({ name = "Grimm", surname = "Bart", guid = "Player-93-GrimmBart", class = "MAGE", level = 40 }, true)
check("Vorbedingung: der Eintrag traegt jetzt den vollen Namen", key == "Grimm-Bart" and ns.Store.Get("Grimm-Bart") ~= nil, key)
check("das Kopfgeld liegt auf dem Eintrag mit vollem Namen", ns.Bounty.Own("Grimm-Bart") == 25, ns.Bounty.Own("Grimm-Bart"))
local names = {}
for _, it in ipairs(BU.Posted()) do names[#names + 1] = it.name end
local realm = ns.Util.OwnRealm()
check("Ausgelobt zeigt nicht den Realm als Nachnamen", not table.concat(names, ","):find("Grimm " .. realm, 1, true), table.concat(names, ","))
J.done("jk02_halbname")
