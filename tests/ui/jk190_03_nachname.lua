-- jk03: ein Kopfgeld eines Kollegen auf einen Platzhalter-Schluessel ("Hugo-<Realm>", nur Vorname bekannt) steht in
-- Ausgelobt als "Hugo Forever", und "Ins eigene Buch" legt einen Eintrag mit dem NACHNAMEN "Forever" an (der Alarm
-- sucht dann einen Spieler, den es nicht gibt).
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_jk.lua")
local check = J.check
local W = J.world("deDE")
local ns, BU = W.ns, W.ns.BountyUI
local realm = ns.Util.OwnRealm()
local KEY = "Hugo-" .. realm
W.bounty(KEY, "Berta", 60); W.tick(1)
local it
for _, x in ipairs(BU.Posted()) do if x.key == KEY then it = x end end
check("Vorbedingung: das Kopfgeld steht in Ausgelobt", it ~= nil)
check("Zeile zeigt den Realm nicht als Nachnamen", it and it.name ~= "Hugo " .. realm, it and it.name)
local k = BU.ToOwnBook(KEY)
local e = k and ns.Store.Get(k)
check("Ins eigene Buch: kein Nachname aus dem Realm", e and e.surname == nil, e and e.surname)
J.done("jk03_nachname")
