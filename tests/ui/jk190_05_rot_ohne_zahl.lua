-- jk05: K1 und Gebrauchsanweisung ("Roter Reiter: ein Anspruch auf deins wartet."): steht kein Kopfgeld mehr (zurueck-
-- genommen oder abgelaufen), wartet aber noch ein offener Anspruch auf ein eigenes, zeigt der Reiter Kopfgeld gar
-- nichts (GF.TabText gibt bei Zahl 0 nur das Wort zurueck, vor der Pruefung auf Urgent).
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, BU = W.ns, W.ns.BountyUI
W.open()
local F = W.frames()
local t
for _, x in ipairs(F.tabs) do if x.id == "bounty" then t = x end end
local c = ns.Feud.AddClaim("Taeter-Lamm", "Taeter Lamm", "Carl Kraut", time() - 60, 30, ns.Util.PlayerFullName())
ns.UI.Refresh(); W.tick()
check("Vorbedingung: ein offener Anspruch, kein stehendes Kopfgeld", c ~= nil and BU.OpenClaims() == 1 and BU.Count() == 0)
check("der Reiter zeigt, dass etwas wartet (rote Marke)", tostring(t.text._text):find("|c", 1, true) ~= nil, t.text._text)
J.done("jk05_rot_ohne_zahl")
