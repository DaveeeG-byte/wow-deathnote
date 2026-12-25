-- 1.11.0 api: the interface RevengeBookAPI (API.lua): registering, the payload as a copy, no secret values, foreign
-- errors, every event once (also after /reload), GetAvengers, the switches of the notices do not matter. Names made up.
-- Usage: luajit tests/test_api200_schnittstelle.lua [project]
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_api200")
local H, M, KEY = D.H, D.M, D.KEY
local soll = H.erwartet

H.lauf("(1) Anmelden, ersetzen, abmelden, falsche Angaben", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G)
  local API = b.env.RevengeBookAPI
  soll("Tabelle vor der Anmeldung da, Version 1", API and API.API_VERSION == 1)
  soll("GetAvengers vor der Anmeldung: leer, legt nichts an", #API.GetAvengers() == 0 and b.env.DeathNoteDB == nil)
  b.env.DeathNoteDB = {}
  soll("leere Daten bleiben leer (sonst hielte Store.Init sie fuer Version 1)", #API.GetAvengers() == 0 and next(b.env.DeathNoteDB) == nil)
  b.login()
  local x, y, z = {}, {}, {}
  local own = {}
  soll("Anmelden gibt true", API.RegisterCallback("x", "AVENGED", function() x[#x + 1] = 1 end) == true)
  soll("Tabelle als Besitzer", API.RegisterCallback(own, "AVENGED", function(ev, i) y[#y + 1] = { ev, i } end) == true)
  local function bad(...) local ok, why = API.RegisterCallback(...); return ok == false and why end
  local f = function() end
  soll("falsche Angaben", bad(nil, "AVENGED", f) == "owner" and bad(5, "AVENGED", f) == "owner" and bad("", "AVENGED", f) == "owner"
    and bad("x", "NOPE", f) == "event" and bad("x", nil, f) == "event" and bad("x", "AVENGED", 1) == "func")
  soll("Geheimnisse als Angabe", bad(M.Secret("a"), "AVENGED", f) == "owner" and bad("x", M.Secret("a"), f) == "event"
    and bad("x", "AVENGED", M.Secret("f", "function")) == "func" and API.UnregisterCallback(M.Secret("a"), "AVENGED") == false)
  H.tod(b, "Taeter", "Lamm"); H.tod(b, "Rabe", "Schwarz")
  D.raecht(W, b, KEY, "Anton Wurst")
  soll("beide gerufen, Ereignisname und Tabelle", #x == 1 and #y == 1 and y[1][1] == "AVENGED" and type(y[1][2]) == "table")
  API.RegisterCallback("x", "AVENGED", function() z[#z + 1] = 1 end)
  soll("Abmelden: true, dann false", API.UnregisterCallback(own, "AVENGED") == true and API.UnregisterCallback(own, "AVENGED") == false
    and API.UnregisterCallback("x", "REVENGE_TAKEN") == false)
  D.raecht(W, b, D.KEY2, "Anton Wurst")
  soll("ersetzt statt doppelt, Abgemeldeter still", #x == 1 and #y == 1 and #z == 1, #x .. #y .. #z)
end)

H.lauf("(2) AVENGED: die Felder, ohne Schalter der Meldung", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", D.G)
  local b = W.client("Berta", "Senf", D.G)
  a.login(); b.login()
  b.ns.Store.Setting("guild.announceHunt", false)
  H.tod(b, "Taeter", "Lamm"); W.run(90)
  local got = D.hoert(b)
  D.K.toetet(a); W.run(20)
  local i = got[1] and got[1].info or {}
  soll("genau eins", #got == 1 and got[1].ev == "AVENGED", #got)
  soll("Raecher, Ziel, Opfer", i.avenger == "Anton Wurst" and i.target == "Taeter Lamm" and i.victim == "Berta Senf",
    tostring(i.avenger) .. "/" .. tostring(i.target) .. "/" .. tostring(i.victim))
  soll("Zeit, Quelle, Sicherheit, id", math.abs((i.time or 0) - time()) < 60 and i.source == "guild" and i.confidence == "reported"
    and type(i.id) == "string")
  soll("Ort unbekannt ist nil", i.zone == nil)
  soll("die Meldung selbst blieb aus", H.zaehle(b, "AVENGED") == 0)
  soll("beim Raecher selbst: keine Rache (nicht in seinem Buch)", #a.env.RevengeBookAPI.GetAvengers() == 0)
end)

H.lauf("(3) Quelle Freund; Verdacht und Fremde geben nichts", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", nil, { friends = { "Berta Senf" } })
  local b = W.client("Berta", "Senf", nil, { friends = { "Anton Wurst" } })
  a.login(); b.login(); W.run(60)
  H.tod(b, "Taeter", "Lamm"); W.run(60)
  local got = D.hoert(b)
  D.K.toetet(a); W.run(20)
  soll("Quelle friend", #got == 1 and got[1].info.source == "friend", got[1] and got[1].info.source or #got)
  local c = W.client("Cora", "Klee", D.G); c.login()
  local still = D.hoert(c)
  c.ns.Store.ApplyKill({ name = "Taeter", surname = "Lamm" }, { t = time(), me = "Cora Klee", source = "suspect" }, false)
  D.raecht(W, c, KEY, "Anton Wurst")
  D.raecht(W, c, D.KEY2, "Anton Wurst")
  c.ns.Attribution.Revenge(KEY, "partykill")
  soll("Verdacht und Unbekannter: nichts", #still == 0, #still)
end)

H.lauf("(4) die Nutzlast ist eine Kopie", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm")
  b.ns.Store.SetNote(KEY, "geheime Notiz")
  local API = b.env.RevengeBookAPI
  local second
  API.RegisterCallback("1", "AVENGED", function(_, i) for k in pairs(i) do i[k] = "kaputt" end; i.neu = {} end)
  API.RegisterCallback("2", "AVENGED", function(_, i) second = i end)
  D.raecht(W, b, KEY, "Anton Wurst")
  soll("der zweite sieht nichts vom ersten", second and second.avenger == "Anton Wurst" and second.neu == nil)
  second.avenger = "kaputt"
  local l = API.GetAvengers(); l[1].target = "kaputt"; l[2] = {}
  local n = API.GetAvengers()
  soll("Buch und Gedaechtnis unberuehrt", #n == 1 and n[1].avenger == "Anton Wurst" and n[1].target == "Taeter Lamm"
    and b.ns.Store.Get(KEY).name == "Taeter")
  local t = {}
  for k, v in pairs(n[1]) do t[#t + 1] = tostring(k) .. "=" .. tostring(v); soll("kein Verweis auf Tabellen", type(v) ~= "table", k) end
  soll("keine Notiz", not table.concat(t, " "):find("geheime", 1, true))
end)

H.lauf("(5) secret-Werte kommen nie hinaus", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm"); H.tod(b, "Rabe", "Schwarz")
  local got = D.hoert(b)
  local s, n = M.Secret("name", "string"), M.Secret("zahl", "number")
  b.ns:Fire("AVENGED_HEARD", KEY, s, time(), "guild")
  b.ns:Fire("AVENGED_HEARD", s, "Anton Wurst", time(), "guild")
  b.ns:Fire("AVENGED_HEARD", KEY, "Anton Wurst", n, "guild")
  b.ns:Fire("REVENGE", s)
  b.ns:Fire("DEBT_PAID", M.SecretTable(), "mail"); b.ns:Fire("DEBT_RECEIVED", M.SecretTable(), "mail")
  b.ns:Fire("DEBT_PAID", { key = s, by = s, t = n, g = n }, s)
  soll("ohne Namen oder Zeit kein Ereignis", #got == 0, #got)
  b.ns:Fire("AVENGED_HEARD", KEY, "Anton Wurst", time(), s)
  b.env.GetRealZoneText = function() return s end
  b.env.GetZoneText = b.env.GetRealZoneText
  b.ns.Attribution.Revenge(D.KEY2, "partykill")
  b.ns:Fire("DEBT_PAID", { key = KEY, by = "Anton Wurst", t = time(), g = n, char = "Berta Senf", name = s }, s)
  soll("drei Ereignisse, geheime Felder nil", #got == 3 and got[1].info.source == nil and got[2].info.zone == nil
    and got[3].info.gold == nil and got[3].info.way == nil, #got)
  soll("nirgends ein secret-Wert", not M.ContainsSecret(got) and not M.ContainsSecret(b.env.DeathNoteDB.api))
  local e = b.ns.Store.Get(KEY)
  b.env.UnitName = function() return s, s end
  b.ns.Store.AddRevenge(KEY)
  soll("eigener Name geheim: kein Ereignis", #got == 3 and e.revenge == 1, #got)
  -- (the made-up claims above are no records of the book: its own listeners may stumble over them, API.lua must not)
  local mine = 0
  for _, err in ipairs(M.errors) do if tostring(err):find("API.lua", 1, true) then mine = mine + 1 end end
  soll("kein Fehler aus API.lua", mine == 0, M.errors[1])
  M.errors = {}
end)

H.lauf("(6) ein fremder Fehler reisst nichts mit und meldet sich einmal", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm"); H.tod(b, "Rabe", "Schwarz")
  local API = b.env.RevengeBookAPI
  local n, late = 0, 0
  API.RegisterCallback("kaputt", "AVENGED", function() n = n + 1; error("fremder Fehler") end)
  API.RegisterCallback("faul", "AVENGED", function()
    API.UnregisterCallback("faul", "AVENGED"); API.UnregisterCallback("weg", "AVENGED")
    API.RegisterCallback("neu", "AVENGED", function() late = late + 1 end)
  end)
  local gone = 0
  API.RegisterCallback("weg", "AVENGED", function() gone = gone + 1 end)
  local got = D.hoert(b)
  D.raecht(W, b, KEY, "Anton Wurst")
  soll("der Naechste bekommt es trotzdem", #got == 1, #got)
  soll("waehrend des Rufs abgemeldet: nicht mehr gerufen; neu angemeldet: erst beim naechsten", gone == 0 and late == 0)
  D.raecht(W, b, D.KEY2, "Anton Wurst")
  soll("weiter gerufen, ein Fehler gemeldet", n == 2 and late == 1 and #M.errors == 1
    and tostring(M.errors[1]):find("fremder Fehler", 1, true) ~= nil, n .. " " .. #M.errors)
  soll("das Buch hat beide Taten", (b.ns.Guild.AvengedTotal(KEY)) == 1 and b.ns.Guild.AvengedTotal(D.KEY2) == 1)
  M.errors = {}
end)

H.lauf("(7) REVENGE_TAKEN: erkannt, vermutet, von Hand; zurueckgenommen und neu notiert", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm"); W.run(5)
  local got = D.hoert(b)
  D.K.toetet(b)
  local i = got[1] and got[1].info or {}
  soll("eigener Todesstoss: sicher, mit Ort", #got == 1 and got[1].ev == "REVENGE_TAKEN" and i.avenger == "Berta Senf"
    and i.target == "Taeter Lamm" and i.victim == "Berta Senf" and i.zone == "Schlingendorntal" and i.source == "self"
    and i.confidence == "certain", i.confidence)
  W.run(200)
  b.ns.Attribution.Revenge(KEY, "pvpkills")
  soll("nur vermutet: reported", #got == 2 and got[2].info.confidence == "reported")
  W.run(200)
  local S = b.ns.Store
  S.AddRevenge(KEY, true)
  i = got[3] and got[3].info or {}
  soll("von Hand: reported, ohne Ort", #got == 3 and i.confidence == "reported" and i.zone == nil)
  W.run(5); S.UndoRevenge(KEY); S.AddRevenge(KEY, true)
  soll("zurueckgenommen und gleich neu notiert: kein zweites", #got == 3, #got)
  W.run(120); S.AddRevenge(KEY, true)
  soll("spaeter noch eine: ein neues", #got == 4, #got)
  soll("GetAvengers nennt nur AVENGED", #b.env.RevengeBookAPI.GetAvengers() == 0)
end)

H.lauf("(8) jedes Ereignis einmal, auch nach /reload; GetAvengers", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm"); H.tod(b, "Rabe", "Schwarz")
  local got = D.hoert(b)
  local t1 = D.raecht(W, b, KEY, "Anton Wurst")
  D.raecht(W, b, KEY, "Anton Wurst", t1)
  soll("dieselbe Nachricht noch einmal: nichts", #got == 1, #got)
  W.run(200)
  local t2 = D.raecht(W, b, D.KEY2, "Anton Wurst")
  local id = got[2].info.id
  b = H.relog(W, b)
  local API = b.env.RevengeBookAPI
  local after = D.hoert(b)
  soll("vor PLAYER_LOGIN schon lesbar", #API.GetAvengers() == 2, #API.GetAvengers())
  b.login(); W.run(5)
  soll("nach dem Neuladen nichts wiederholt", #after == 0, #after)
  b.env.DeathNoteDB.avenged = {}      -- the counter table forgot it (cap): the interface did not
  D.raecht(W, b, D.KEY2, "Anton Wurst", t2)
  soll("dieselbe Tat nach dem Neuladen: nichts", #after == 0, #after)
  local l = API.GetAvengers()
  soll("beide da, aelteste zuerst, dieselbe id", #l == 2 and l[1].time == t1 and l[2].time == t2 and l[2].id == id)
  soll("ab der Zeit, sie selbst dabei", #API.GetAvengers(t2) == 1 and #API.GetAvengers(t2 + 1) == 0 and #API.GetAvengers(t1) == 2)
  soll("Unsinn als Zeit: alles", #API.GetAvengers("x") == 2 and #API.GetAvengers(0 / 0) == 2 and #API.GetAvengers(M.Secret("t", "number")) == 2)
end)

H.lauf("(9) Deckel und kaputte Daten", function()
  local W = D.welt()
  local b = W.client("Berta", "Senf", D.G); b.login()
  H.tod(b, "Taeter", "Lamm")
  local t = time()
  b.ns:Fire("DEBT_PAID", { key = KEY, by = "Anton Wurst", t = t, g = 5, char = "Berta Senf" }, "mail")
  for i = 1, 130 do b.ns:Fire("AVENGED_HEARD", KEY, "Anton Wurst", t + i * 1000, "guild") end
  local l = b.env.RevengeBookAPI.GetAvengers()
  soll("hoechstens 100, die neuesten; die Zahlung blieb", #l == 100 and l[100].time == t + 130000
    and #b.env.DeathNoteDB.api.log == 101, #l)
  b = H.relog(W, b)
  local log = b.env.DeathNoteDB.api.log
  log[1] = "x"; log[2].by = 5; log[3].t = 0 / 0; log[4].ev = "FREMD"; log[5].target = {}
  b.login()
  l = b.env.RevengeBookAPI.GetAvengers()
  soll("kaputte Zeilen fallen, kaputtes Feld wird nil", #l == 96 and l[96].target == nil, #l)
  b = H.relog(W, b); b.env.DeathNoteDB.api = 7; b.login()
  D.raecht(W, b, KEY, "Anton Wurst")
  soll("kaputte Tabelle: neu angelegt", #b.env.RevengeBookAPI.GetAvengers() == 1)
end)

H.lauf("(10) BOUNTY_PAID beim Zahler und beim Schuetzen, einmal", function()
  local W = D.welt()
  local a, b = W.client("Anton", "Wurst", D.G), W.client("Berta", "Senf", D.G)
  a.login(); b.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  D.K.toetet(a); W.run(10)
  local ga, gb = D.hoert(a), D.hoert(b)
  local cl = D.K.claims(b)[1]
  b.ns.Claim.Pay(cl, "mail"); W.run(10)
  local i = gb[1] and gb[1].info or {}
  soll("Zahler: Felder", #gb == 1 and gb[1].ev == "BOUNTY_PAID" and i.avenger == "Anton Wurst" and i.payer == "Berta Senf"
    and i.target == "Taeter Lamm" and i.gold == 50 and i.way == "mail" and i.source == "self" and i.confidence == "certain"
    and i.victim == nil and i.killTime == cl.t, tostring(i.target))
  i = ga[1] and ga[1].info or {}
  soll("Schuetze: Felder", #ga == 1 and i.avenger == "Anton Wurst" and i.payer == "Berta Senf" and i.gold == 50
    and i.way == "mail" and i.source == nil and i.confidence == "reported", #ga)
  b.ns.Feud.SetClaim(cl, "open"); W.run(200); b.ns.Claim.Pay(cl, "hand"); W.run(10)
  soll("wieder offen und noch einmal bezahlt: kein zweites", #gb == 1 and #ga == 1, #gb .. " " .. #ga)
end)
H.fertig()
