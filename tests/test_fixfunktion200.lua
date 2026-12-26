-- 2.0.0, fixes after the hunts "funktion", "feature" and "tempo": the edges of the fixes (the finds themselves are in
-- tests/jagd200). The real modules on the channel model. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
arg[0] = (arg[0]:match("^(.*)/tests/[^/]*$") or (arg[0]:find("^tests/") and ".") or "..") .. "/tests/jagd200/../test_fixfunktion200.lua"
local F = dofile((arg[0]:match("^(.*/jagd200)/")) .. "/_funktion.lua")
local soll, lauf, KEY, KEY2, G, M = F.soll, F.lauf, F.KEY, F.KEY2, F.G, F.M

local function sent(X, c, kind, from)
  local n = 0
  for i = (from or 0) + 1, #X.sent do if X.sent[i].sender == c and X.sent[i].text:match("^%d" .. kind) then n = n + 1 end end
  return n
end
local function beide(c) F.wanted(c, KEY2) end
-- Cora goes offline / comes back with her data
local function weg(c)
  c.fire("PLAYER_LOGOUT"); c.loggedIn = false
  for i = #F.W.clients, 1, -1 do if F.W.clients[i] == c then table.remove(F.W.clients, i) end end
  return F.H.tiefe_kopie(c.env.DeathNoteDB)
end
local function da(name, surname, db, o)
  o = o or {}; o.db = db
  local c = F.W.neu(name, surname, o); c.login(); F.mods(c); return c
end

lauf("die Seite: tauschen und zurueck, jede hat ihre Daten", function()
  local W, X, a, b = F.runde(2)
  a.R.Hide(KEY, true)
  local z = F.relog(a, { name = "Alwin", surname = "Licht", attach = { faction = "Alliance" } }); W.run(20)
  local r = z.env.DeathNoteDB.realm
  soll("Allianz: leer, macht mit, nichts ausgeblendet", z.R.Enabled() and #z.R.List() == 0 and not z.R.Hidden(KEY) and r.side == "A")
  soll("die Daten der Horde liegen daneben", r.other and r.other.killers[KEY] ~= nil and r.killers[KEY] == nil)
  F.wanted(z, "Horst-Horde"); W.run(10)
  local h = F.relog(z, { name = "Anton", surname = "Wurst" }); W.run(20)
  r = h.env.DeathNoteDB.realm
  soll("zurueck: die Liste der Horde, ausgeblendet wie vorher", h.R.Tier(KEY) == 2 and h.R.Hidden(KEY) and h.R.Tier("Horst-Horde") == 0)
  soll("die der Allianz daneben", r.side == "H" and r.other.killers["Horst-Horde"] ~= nil)
end)

lauf("Daten ohne Seite (vor dem Fix) gehoeren dem ersten, der sich anmeldet; Kaputtes schadet nicht", function()
  local W, X, a = F.runde(1)
  local db = weg(a); db.realm.side, db.realm.other = nil, nil
  a = da("Anton", "Wurst", db); W.run(20)
  soll("uebernommen", a.R.Tier(KEY) == 2 and a.env.DeathNoteDB.realm.side == "H")
  db = weg(a); db.realm.side, db.realm.other = "A", 5
  a = da("Anton", "Wurst", db); W.run(20)
  soll("kaputtes Nebenfach: leer weiter, das andere weggelegt", #a.R.List() == 0 and a.R.Enabled() and a.env.DeathNoteDB.realm.other.killers[KEY] ~= nil)
end)

lauf("die Seite ist noch unbekannt: aus, bis der Client sie nennt", function()
  local W, X, a = F.runde(1)
  local db = weg(a)
  a = F.W.neu("Anton", "Wurst", { db = db })
  local f = a.env.UnitFactionGroup
  a.env.UnitFactionGroup = function() return nil end
  a.login(); F.mods(a); W.run(3)
  soll("aus, nichts angefasst", not a.R.Enabled() and #a.R.List() == 0 and a.env.DeathNoteDB.realm.killers[KEY] ~= nil)
  a.env.UnitFactionGroup = f; W.run(30)
  soll("dann an", a.R.Enabled() and a.R.Tier(KEY) == 2 and a.N.State() ~= "off", a.N.State())
end)

lauf("Taeter der eigenen Seite: Gilde, Freund, spaeter gehoerter Absender", function()
  local W, X, a, b = F.runde(2)
  a.ns.Guild.IsGuildmate = function(n) return n == "Mate Gilde" end
  a.ns.Friends.FriendOf = function(n) if n == "Fritz Freund" then return { surname = "Freund" } elseif n == "Halb Name" then return { first = "Halb" } end end
  local function sagt(name) return a.R.Hear("Wer Anders", { name = name, class = "ROGUE", level = 60, guild = "", t = a.R.Now() - 60, map = 1, vl = 40, vg = "",
    vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 }) end
  local _, w1 = sagt("Mate Gilde"); local _, w2 = sagt("Fritz Freund"); local _, w3 = sagt("Berta Senf")
  soll("abgewiesen mit Grund side", w1 == "side" and w2 == "side", tostring(w1) .. " " .. tostring(w2))
  soll("ein Freund ohne Nachnamen beweist nichts", (sagt("Halb Name")) == true)
  F.wanted(a, "Zora-Zahn"); soll("Vorbedingung", a.R.Tier("Zora-Zahn") == 2)
  a.R.LevelOK("Zora Zahn", 60)
  soll("wer selbst spricht, faellt von der Liste", a.R.Tier("Zora-Zahn") == 0 and a.R.Get("Zora-Zahn") == nil)
end)

lauf("Aufhoeren: ohne Budget bleibt es haengen und ist erkennbar; danach nichts mehr", function()
  local W, X, a, b = F.runde(2)
  b.B.Post(KEY, 50); W.run(20)
  soll("Vorbedingung: nichts haengt", #b.B.Hanging() == 0 and b.B.Any() and a.B.Any())
  for i = 1, 60 do table.insert(b.env.DeathNoteDB.realm.net.times, { b.R.Now() - 60, "D" }) end
  local n = #X.sent
  b.R.SetJoin(false)
  soll("sofort aus", not b.R.Enabled() and b.N.State() == "off" and not b.B.Any())
  W.run(30); soll("wartet noch im Kanal", X.isMember(b, "RevengeBookWanted1"))
  W.run(60)
  local h = b.B.Hanging()
  soll("nach gut einer Minute gegangen, eines haengt", not X.isMember(b, "RevengeBookWanted1") and #h == 1 and h[1].key == KEY and h[1].g == 50 and h[1].mine, #h)
  soll("nichts gesendet", sent(X, b, "%a", n) == 0)
  b.env.DeathNoteDB.realm.net.times = {}
  b.R.SetJoin(true); W.run(200)
  soll("wieder dabei: nachgeholt, haengt nicht mehr", #b.B.Hanging() == 0 and not a.B.Has(KEY), #b.B.Hanging())
end)

lauf("Aufhoeren mit drei Kopfgeldern: drei b, dann sofort weg; vorher zurueck: geblieben", function()
  local W, X, a, b = F.runde(2)
  F.wanted(b, KEY2); F.wanted(b, "Zora-Zahn"); W.run(10)
  for _, k in ipairs({ KEY, KEY2, "Zora-Zahn" }) do b.B.Post(k, 10) end
  W.run(90); local n = #X.sent
  b.R.SetJoin(false); W.run(40)
  soll("drei b, Kanal verlassen, nichts haengt", sent(X, b, "b", n) == 3 and sent(X, b, "%a", n) == 3 and #b.B.Hanging() == 0
    and not X.isMember(b, "RevengeBookWanted1"), sent(X, b, "%a", n))
  b.R.SetJoin(true); W.run(90); b.B.Post(KEY, 10); W.run(20)
  b.R.SetJoin(false); b.R.SetJoin(true); W.run(30)
  soll("Umentscheiden im selben Augenblick: im Kanal geblieben, lebt", X.isMember(b, "RevengeBookWanted1") and b.N.State() ~= "off")
  -- an own statement still waiting at that moment is dropped, not lost: a later round says it
  local at = b.R.Now() - 60
  b.B.Post("Zora-Zahn", 10); b.ns:Fire("REALM_OWN_DEED", { key = KEY, name = "Taeter Lamm", class = "ROGUE", level = 60, guild = "", t = at, map = 1,
    vl = 40, vg = "", vk = 9, fe = 0, cr = 0, rp = 0 })
  b.R.SetJoin(false); b.R.SetJoin(true)
  n = #X.sent; b.ns:Fire("REALM_OWN_DEED", { key = KEY, name = "Taeter Lamm", class = "ROGUE", level = 60, guild = "", t = at, map = 1,
    vl = 40, vg = "", vk = 9, fe = 0, cr = 0, rp = 0 }); W.run(90)
  soll("eine verworfene Aussage darf wieder in die Schlange", sent(X, b, "D", n) == 1, sent(X, b, "D", n))
  F.wanted(a, KEY2); b.B.Post(KEY2, 10); W.run(30); soll("und sendet wieder", a.B.Has(KEY2))
end)

lauf("Kopfgeld eines anderen Charakters haengt; Schuld nach dem Aufhoeren zahlen", function()
  local W, X, a, b = F.runde(2)
  b.B.Post(KEY, 50); W.run(20); F.toetet(a); W.run(70)
  b.R.SetBeta(false); W.run(60)
  soll("Schuld steht auch bei beta off", #b.De.Owed() == 1 and #b.De.Remind(time() + 2 * F.DAY) == 1)
  soll("bezahlt buchen geht, gesendet wird nichts", b.De.Pay(b.De.Owed()[1], "hand") == true and #b.De.Owed() == 0 and a.B.Earned()[1].state == "open")
  F.an(b); W.run(1300)
  soll("wieder dabei: der Schuetze erfaehrt es", a.B.Earned()[1].state == "reported", a.B.Earned()[1].state)
  F.wanted(b, KEY2); b.B.Post(KEY2, 5); W.run(20)
  local z = F.relog(b, { name = "Zweit", surname = "Senf" }); W.run(60)
  z.R.SetJoin(false); W.run(30)
  local h = z.B.Hanging()
  soll("Zweitcharakter hoert auf: das des ersten haengt", #h == 1 and h[1].char == "Berta Senf" and not h[1].mine, #h)
end)

-- Berta owes Anton twice the same sum, pays the newer one with a prepared letter while Anton is offline
lauf("zwei gleiche Betraege, der Schuetze war offline: vermutet, nichts behauptet, dann berichtigt", function()
  local W, X, a, b, c = F.runde(3)
  beide(a); beide(b); beide(c); W.run(6)
  b.B.Post(KEY, 50); b.B.Post(KEY2, 50); W.run(20)
  F.toetet(a); W.run(10); F.toetet(a, F.K.GUID2); W.run(90)
  local neu; for _, x in ipairs(b.B.Claims()) do if x.key == KEY2 then neu = x end end
  local db = weg(a)
  b.De.Prepared(neu); b.mailCopper = 500000; b.De.OnSendMail(a.full); b.fire("MAIL_SEND_SUCCESS"); W.run(30)
  soll("Vorbedingung: das neuere ist gebucht", neu.state == "paid" and #b.De.Owed() == 1)
  a = da("Anton", "Wurst", db); W.run(12); local n = #X.sent
  a.inbox = { { from = b.full, copper = 500000 } }; F.nimmt(a); W.run(5)
  local function st(k) for _, x in ipairs(a.B.Earned()) do if x.key == k then return x.state end end end
  soll("eine der beiden gilt als erhalten, kein R", (st(KEY) == "paid") ~= (st(KEY2) == "paid") and sent(X, a, "R", n) == 0)
  W.run(4 * 3600)
  soll("Bertas Wort legt das Gold auf die richtige", st(KEY2) == "paid" and st(KEY) ~= "paid", tostring(st(KEY)) .. " " .. tostring(st(KEY2)))
  soll("beide Buecher gleich, bestaetigt", neu.conf ~= nil and #b.De.Owed() == 1 and b.De.Owed()[1].conf == nil)
end)

lauf("Gilde und Reichweite mit gleichem Betrag: ein Brief zaehlt einmal, zwei zaehlen zweimal", function()
  local W, X, a, b = F.runde(3, { { guild = G }, { guild = G }, {}, wait = 90 })
  b.B.Post(KEY, 50); b.ns.Guild.SetBounty(KEY, 50); W.run(20)
  F.toetet(a); W.run(70)
  F.brief(b, a, 50); W.run(20); F.nimmt(a); W.run(60)
  local g, r = F.D.claims(b)[1], b.B.Claims()[1]
  local ge, re = F.D.earned(a)[1], a.B.Earned()[1]
  soll("beide: Gilde bezahlt, Reichweite offen", g.state == "paid" and r.state == "open" and ge.state == "paid" and ge.got and re.state ~= "paid", re.state)
  F.brief(b, a, 50); W.run(20); F.nimmt(a); W.run(60)
  soll("der zweite Brief zahlt die Reichweite", r.state == "paid" and re.state == "paid" and r.conf ~= nil, r.state .. " " .. re.state)
end)

lauf("ein Brief, zwei Klicks bei traegem Server: einmal gebucht", function()
  local W, X, a, b = F.runde(2)
  beide(a); beide(b); W.run(6); b.B.Post(KEY, 50); b.B.Post(KEY2, 50); W.run(20)
  F.toetet(a); W.run(5); F.toetet(a, F.K.GUID2); W.run(90)
  a.env.GetInboxNumItems = function() return #a.inbox end
  a.inbox = { { from = b.full, copper = 500000 }, { from = b.full, copper = 500000 } }
  local function n() local k = 0; for _, x in ipairs(a.B.Earned()) do if x.state == "paid" then k = k + 1 end end return k end
  F.nimmt(a); W.run(3); F.nimmt(a); soll("der Brief liegt noch: einmal", n() == 1, n())
  table.remove(a.inbox, 1); F.nimmt(a); soll("er ist weg, der naechste rueckt nach: zwei", n() == 2, n())
end)

lauf("Dank an einen, der nie wiederkommt: begrenzt; das Fenster sieht, dass er noch wartet", function()
  local W, X, a, b, c, d = F.runde(4)
  F.toetet(c)
  M.units.party1 = { guid = W.guidOf(c), name = "Cora", surname = "Klee" }
  d.ns:Fire("GROUP_KILL", { name = "Taeter", surname = "Lamm", guid = F.K.GUID }, W.guidOf(c), "party1", time())
  M.units.party1 = nil
  W.run(120); weg(c); W.run(120)
  local x = a.Ho.Catches("Cora Klee")[1]
  a.Ho.Thank("Cora Klee", x.key, x.t); W.run(24 * 3600)
  x = a.Ho.Catches("Cora Klee")[1]
  soll("bedankt, wartet, kein zweiter Klick", x.thanked and x.thanksWaiting and a.Ho.Thanks("said")[1].waiting and not a.Ho.CanThank("Cora Klee", x.key, x.t))
  soll("hoechstens sechs Versuche", a.N.Counters()["sent.T"] == a.Ho.C.THANKS_TRIES, a.N.Counters()["sent.T"])
end)

lauf("der eigene Fang ist neu, wenn er belegt wird", function()
  local W, X, a, b, c = F.runde(3)
  b.B.Post(KEY, 50); W.run(20); F.toetet(a); W.run(3600)
  F.brief(b, a, 50); W.run(20); F.nimmt(a); W.run(60)
  local function catch(x) local e = F.letztes(x, "REALM_HONOR_CATCH"); return e and e[2] end
  soll("beim Raecher: frisch", catch(a) and catch(a).mine and catch(a).fresh == true)
  soll("bei den anderen nicht", catch(c) and catch(c).fresh == false)
end)

-- after-hunt a, N2
lauf("der eigene Fang, erst nach mehr als einem Tag belegt, ist nicht mehr neu", function()
  local W, X, a, b = F.runde(3)
  b.B.Post(KEY, 50); W.run(20); F.toetet(a); W.run(60)
  F.M.epoch = F.M.epoch + 86460
  F.brief(b, a, 50); W.run(20); F.nimmt(a); W.run(60)
  local e = F.letztes(a, "REALM_HONOR_CATCH")
  soll("belegt, der eigene, nicht frisch", e and e[2].mine and e[2].fresh == false)
end)
F.fertig()
