-- 1.11.0 net: the guided channel test (NetProbe.lua) between simulated clients on the channel model of mock_wow.lua:
-- per step "works", "fails", "unclear", the cap of the throttle step, no join without a button, leaving on close, the
-- results over a reload, the suggestion for the model cases, secret values, the counters of the old probe.
-- All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local M = require("mock_wow")
local test, eq, ok, no = M.test, M.eq, M.ok, M.no
M.FILES[#M.FILES + 1] = "NetProbe.lua"
local ROOM = "RevengeBookNet1"

-- anton and berta (same guild), curt (no guild) on one channel model; opts.b, opts.c: settings of X.attach
local function world(opts)
  opts = opts or {}
  M.Reset()
  local W = M.NewWorld()
  local X = M.NewChannels(W)
  local a = W.client("Anton", "Wurst", "Gilde", { fullSender = opts.short ~= true })
  local b = W.client("Berta", "Senf", "Gilde", { fullSender = true })
  local c = W.client("Curt", "Brot", nil, { fullSender = true })
  X.attach(a, { realm = "CAMWOWEU5Realm2PvP" })
  X.attach(b, opts.b)
  X.attach(c, opts.c)
  for _, x in ipairs({ a, b, c }) do x.login() end
  M.Advance(1)
  return W, X, a, b, c
end
local function net(c) return c.ns.NetProbe end
local function press(c, step, sec) ok(net(c).Step(step), "Schritt " .. step .. " nimmt den Klick"); M.Advance(sec or 14) end
local function res(c, step) return net(c).Result(step) or {} end
local function openAll(...) for _, c in ipairs({ ... }) do c.ns.HandleSlash("probe net") end end
-- both windows open, the second tester already in the channel
local function pair(opts)
  local W, X, a, b, c = world(opts)
  openAll(a, b)
  press(b, 1)
  return W, X, a, b, c
end
local function wants(c, step, r, why, text)
  local x = res(c, step)
  eq(x.res, r, (text or "") .. " Schritt " .. step .. " Ergebnis (" .. tostring(x.why) .. ", " .. tostring(x.info) .. ")")
  if why then eq(x.why, why, (text or "") .. " Schritt " .. step .. " Grund") end
end

test("Kein Beitritt und kein Senden ohne Knopf, Schliessen verlaesst den Kanal", function()
  local W, X, a, b = world()
  M.Advance(30)
  openAll(a, b)
  M.Advance(30)
  eq(#X.calls, 0, "nichts gesendet"); eq(X.members(ROOM, "Horde"), 0, "niemand im Kanal")
  press(a, 1)
  ok(X.isMember(a, ROOM), "nach dem Knopf drin")
  net(a).Close(); M.Advance(1)
  no(X.isMember(a, ROOM), "nach dem Schliessen draussen")
  -- closed in the middle of the join
  net(a).Open(); ok(net(a).Step(1)); M.Advance(0.1); net(a).Close(); M.Advance(20)
  no(X.isMember(a, ROOM), "auch mitten im Beitritt geschlossen")
  no(net(a).Step(1), "zu: kein Schritt")
  -- a closed window does not answer
  local n = #X.calls
  net(b).Open(); press(b, 1)
  for i = n + 1, #X.calls do ok(X.calls[i].c == b, "nur Berta sendet") end
end)

test("Schritt 1: geht, unklar (allein), geht nicht (Code, spaete Ablehnung, Kanal voll)", function()
  local _, X, a, b = world()
  openAll(a)
  press(a, 1)
  wants(a, 1, "unclear", "noack", "allein")
  openAll(b)
  press(b, 1); wants(b, 1, "go", nil, "Berta")
  press(a, 1); wants(a, 1, "go", nil, "Anton")
  local s = X.calls[1]
  eq(s.prefix, "RevengeBookNet"); eq(s.target, "3", "Nummer als Text"); eq(s.channel, "CHANNEL")

  _, X, a = pair()
  X.refuse(a, 7); press(a, 1); wants(a, 1, "no", "code"); eq(res(a, 1).info, "7")

  _, X, a = pair()
  X.lateRefusal(a, "NOT_ALLOWED_IN_CHANNEL", 2); press(a, 1); wants(a, 1, "no", "refused")
  eq(res(a, 1).info, "NOT_ALLOWED_IN_CHANNEL")
  eq(a.env.DeathNoteDB.probe.net.codes.id["0"], 1, "der Code davor war 0")

  _, X, a = world()
  X.limit(0); openAll(a); press(a, 1, 40); wants(a, 1, "no", "join")
end)

test("Schritt 1: eine Richtung taub: wer den anderen hoert, sieht 'eine Richtung', der andere 'unklar'", function()
  local _, X, a, b = world()
  openAll(a, b)
  X.deaf(b, a)
  press(b, 1); press(a, 1); press(b, 1)
  wants(a, 1, "unclear", "noack")
  wants(b, 1, "no", "oneway")
  eq(net(b).Suggest(), "yellow")
end)

test("Verloren ohne Meldung: unklar, nie 'geht'", function()
  local _, X, a = pair()
  X.lose(a); net(a).Close(); net(a).Open(); M.Advance(130)
  press(a, 1); wants(a, 1, "unclear", "noack")
end)

test("Unklar verdraengt am selben Tag kein gemessenes Ergebnis", function()
  local _, _, a, b = pair()
  press(a, 1); wants(a, 1, "go")
  net(b).Close(); M.Advance(130)
  press(a, 1); wants(a, 1, "go")
end)

test("Schritt 2: Nummer traegt, Name wird mitgeschrieben", function()
  local _, X, a = pair()
  press(a, 2); wants(a, 2, "go"); ok(res(a, 2).info:find("name: no 7", 1, true), res(a, 2).info)
  _, X, a = pair(); X.nameTarget = true
  press(a, 2); wants(a, 2, "go"); ok(res(a, 2).info:find("name: go", 1, true), res(a, 2).info)
  _, X, a = pair(); X.refuse(a, 7)
  press(a, 2); wants(a, 2, "no", "code")
  _, X, a = world(); openAll(a)
  press(a, 2, 16); wants(a, 2, "unclear", "noack")
end)

test("Schritt 3: nur ein Fremder zaehlt", function()
  local _, X, a, _, c = pair()
  press(a, 3); wants(a, 3, "unclear", "nostranger")
  openAll(c); press(c, 1)
  press(a, 3); wants(a, 3, "go"); eq(res(a, 3).info, "Curt Brot-Forever")
  local p = a.env.DeathNoteDB.probe.net
  ok(p.senders["Curt Brot-Forever"].acks >= 1 and p.senders["Berta Senf-Forever"].acks >= 1, "Zaehler je Absender")
  _, X, a = pair(); X.refuse(a, 7); press(a, 3); wants(a, 3, "no", "code")
end)

test("Schritt 4: der Name kommt vom Server, nicht aus dem Text", function()
  local _, X, a, b = pair()
  press(a, 4); wants(a, 4, "go"); eq(res(a, 4).info, "Anton Wurst-Forever")
  eq(b.env.DeathNoteDB.probe.net.senders["Anton Wurst-Forever"].textName, "Grimmzahn Probe", "beide Namen gespeichert")
  _, X, a = pair({ short = true })
  press(a, 4); wants(a, 4, "no", "firstname")
  _, X, a = pair(); X.emptyRealm()
  press(a, 4); wants(a, 4, "go", nil, "leerer Realmname"); eq(res(a, 4).info, "Anton Wurst")
  _, X, a = world(); openAll(a); press(a, 4); wants(a, 4, "unclear", "noack")
  local J = net(a).JudgeName
  eq((J("Grimmzahn Probe-Forever", "Anton", "Wurst")), "no"); eq((J("Anton-Wurst", "Anton", "Wurst")), "go")
  eq((J("Bruno Wurst", "Anton", "Wurst")), "no"); eq((J("Anton", "Anton", nil)), "unclear")
end)

test("Schritt 5: Horde und Allianz", function()
  local _, X, a, b = world({ b = { faction = "Alliance", realm = "RealmRP" } })
  X.crossFaction = true
  openAll(a, b); press(b, 1); press(a, 5)
  wants(a, 5, "go"); ok(a.env.DeathNoteDB.probe.net.sides["Alliance/RP"] >= 1)
  ok(b.env.DeathNoteDB.probe.net.sides["Horde/PvP"] >= 1)
  _, X, a = pair(); press(a, 5); wants(a, 5, "unclear", "oneside")
  _, X, a, b = world({ b = { faction = "Alliance" } })
  openAll(a, b); press(b, 1); press(a, 5); wants(a, 5, "unclear", "noack", "getrennte Kanaele")
  _, X, a = pair(); X.refuse(a, 3); press(a, 5); wants(a, 5, "no", "code")
end)

test("Schritt 6: Nummern und Chatfenster", function()
  local _, X, a = world()
  openAll(a); press(a, 6); wants(a, 6, "go")
  _, X, a = world(); X.shift = true
  openAll(a); press(a, 6); wants(a, 6, "no", "moved")
  _, X, a = world(); X.shown = true
  openAll(a); press(a, 6); wants(a, 6, "no", "shown")
  _, X, a = world()
  X.attach(a, { general = false })
  openAll(a); press(a, 6); wants(a, 6, "unclear", "nogeneral")
end)

test("Schritt 7: jeder Zustand einzeln, nach /reload und Zonenwechsel", function()
  local W, X, a, b = pair()
  local function st(s) return a.env.DeathNoteDB.probe.net.states[s] or {} end
  press(a, 7); wants(a, 7, "unclear", "states"); eq(st("calm").ok, 1)
  a.combat = true; press(a, 7); a.combat = false; eq(st("combat").ok, 1)
  M.instance = { true, "party" }; press(a, 7); M.instance = { false, "none" }; eq(st("instance").ok, 1)
  a.fire("ZONE_CHANGED_NEW_AREA"); press(a, 7); eq(st("zone").ok, 1)
  wants(a, 7, "unclear"); eq(table.concat(net(a).StatesLeft(), ","), "reload")
  -- /reload: a new client object with the saved data
  a.fire("PLAYER_LOGOUT"); M.Advance(1)
  no(X.isMember(a, ROOM), "Reload verlaesst den Kanal")
  local a2 = W.client("Anton", "Wurst", "Gilde", { fullSender = true, db = a.env.DeathNoteDB })
  a.loggedIn = false
  X.replace(a, a2); a2.login(); a2.fire("PLAYER_ENTERING_WORLD", false, true)
  eq(res(a2, 1).res, nil); eq(res(a2, 7).res, "unclear", "Ergebnis uebersteht den Reload")
  eq(X.members(ROOM, "Horde"), 1, "nach dem Reload kein Beitritt von selbst")
  openAll(a2); press(a2, 7); wants(a2, 7, "go")
  -- refused in combat
  W, X, a = pair(); a.combat = true; X.refuse(a, 11)
  press(a, 7); wants(a, 7, "no", "states"); eq(st("combat").no, 1); eq(net(a).StatesLeft()[1], "combat")
end)

test("Schritt 8: Deckel 30, Halt beim ersten Code, verlorene Nachrichten, allein", function()
  local function sent(X, c, from)
    local n = 0
    for i = (from or 0) + 1, #X.calls do if X.calls[i].c == c then n = n + 1 end end
    return n
  end
  local _, X, a, b = pair()
  local n = #X.calls
  press(a, 8, 60)
  wants(a, 8, "go"); eq(sent(X, a, n), 30, "genau 30"); eq(sent(X, b, n), 1, "eine Antwort")
  press(a, 8, 60); eq(sent(X, a, n), 30, "zweiter Klick: nichts mehr")
  press(a, 8, 60); eq(sent(X, a, n), 30)

  _, X, a = pair(); n = #X.calls
  X.throttle(a, 16, 8, 20); press(a, 8, 60)
  local p = a.env.DeathNoteDB.probe.net
  wants(a, 8, "go"); eq(p.throttle.code, "8"); ok(p.throttle.accepted > 10 and p.throttle.heard == p.throttle.accepted)
  eq(sent(X, a, n), p.throttle.sent + 1, "nach dem ersten Code nur noch das Ende")
  ok(sent(X, a, n) <= 30)

  _, X, a = pair(); n = #X.calls
  X.throttle(a, 4, 3); press(a, 8, 60); wants(a, 8, "no", "code"); eq(sent(X, a, n), 4)
  _, X, a = pair(); X.lateRefusal(a, "THROTTLED", 0.5); n = #X.calls
  press(a, 8, 60); wants(a, 8, "no", "code"); ok(sent(X, a, n) <= 2, "spaete Ablehnung haelt an")
  _, X, a = world(); openAll(a); press(a, 8, 60); wants(a, 8, "unclear", "noack")
  _, X, a = pair(); a.combat = true; n = #X.calls; press(a, 8, 60); eq(sent(X, a, n), 0, "nicht im Kampf")
end)

test("Schritt 9: Hoheit, Passwort nur auf den Knopf und danach wieder weg", function()
  local _, X, a, b = pair()
  local r = X.rooms[ROOM:lower() .. "/Horde"]
  press(a, 1)
  press(b, 9); wants(b, 9, "unclear", "nopassword"); ok(res(b, 9).info:find("Berta Senf", 1, true))
  no(r.pw, "Schritt 9 setzt kein Passwort")
  ok(net(b).Password()); M.Advance(2); eq(r.pw, "probe"); M.Advance(12)
  no(r.pw, "Passwort wieder weg"); wants(b, 9, "no", "taken")
  press(a, 9); wants(a, 9, "no", "taken", "auch der andere hat es gesehen")
  -- closed while the password is on
  local _, X2, _, b2 = pair()
  r = X2.rooms[ROOM:lower() .. "/Horde"]
  net(b2).Password(); M.Advance(2); ok(r.pw); net(b2).Close(); no(r.pw, "Schliessen nimmt es weg")
  -- not the owner: nothing proven
  local _, _, a3 = pair()
  net(a3).Password(); M.Advance(14); wants(a3, 9, "unclear", "notowner")
  -- the owner's password has no effect: harmless
  local _, X4, _, b4 = pair()
  b4.env.SetChannelPassword = function() end
  net(b4).Password(); M.Advance(14); wants(b4, 9, "go")
end)

test("Kanal uebernommen: Rauswurf und Passwort, Ersatzname", function()
  local _, X, a, b = pair()
  press(a, 1)
  X.takeOver(ROOM); M.Advance(1)
  no(X.isMember(a, ROOM))
  press(a, 9, 20); wants(a, 9, "no", "taken")
  eq((net(a).Channel()), "RevengeBookNet2", "Ersatzname")
  press(b, 1, 20); wants(b, 1, "go", nil, "beide treffen sich auf dem Ersatznamen")
  local log = {}
  for _, l in ipairs(a.env.DeathNoteDB.probe.net.log) do log[l.type] = true end
  ok(log.PLAYER_KICKED and log.WRONG_PASSWORD and log.PASSWORD_CHANGED, "mitgeschrieben")
  X.ban(a, "RevengeBookNet2"); M.Advance(1)
  press(a, 1, 30); eq((net(a).Channel()), "RevengeBookNet3")
end)

test("Schritt 10: GUID des Ziels auf beiden Clients und am naechsten Tag", function()
  local _, X, a, b = pair()
  press(a, 10); wants(a, 10, "unclear", "target")
  M.AddEnemy("target", { name = "Feind", surname = "Schmidt", guid = "Player-93-0000BEEF" })
  press(a, 10); wants(a, 10, "unclear", "second")
  press(b, 10); wants(b, 10, "go"); wants(a, 10, "go", nil, "Anton erfaehrt es von Berta")
  M.epoch = M.epoch + 86400
  M.units.target.guid = "Player-93-0000CAFE"
  press(a, 10); wants(a, 10, "no", "nextday")
  _, X, a, b = pair()
  M.AddEnemy("target", { name = "Feind", surname = "Schmidt", guid = "Player-93-0000BEEF" })
  press(a, 1)
  press(b, 10); M.units.target.guid = "Player-93-0000CAFE"
  press(a, 10); wants(a, 10, "no", "otherguid"); wants(b, 10, "no", "otherguid")
  eq(net(a).JudgeGuid({ d = "x" }, { guid = "y", day = "d" }, "d"), "no")
  _, X, a = pair()
  M.AddEnemy("target", { name = "Feind", guid = M.Secret("guid") })
  press(a, 10); wants(a, 10, "no", "secret")
end)

test("Schritt 11: Gegenprobe am naechsten Tag, beide Tage da", function()
  local _, X, a = pair()
  press(a, 11); wants(a, 11, "unclear", "firstday"); wants(a, 1, "go")
  local day = net(a).Day()
  M.epoch = M.epoch + 86400
  press(a, 11); wants(a, 11, "go"); wants(a, 1, "go")
  eq(net(a).EarlierDay(), day); eq(net(a).Result(1, day).res, "go")
  X.refuse(a, 7); press(a, 11); wants(a, 11, "no", "code")
  for _ = 1, 12 do M.epoch = M.epoch + 86400; press(a, 11) end
  local n = 0
  for _ in pairs(a.env.DeathNoteDB.probe.net.days) do n = n + 1 end
  eq(n, 7, "hoechstens sieben Tage")
end)

test("Schritt 12: YELL ohne Beitritt, nie Teil der Weiche", function()
  local _, X, a, b = world()
  openAll(a, b)
  press(a, 12); wants(a, 12, "go"); eq(X.members(ROOM, "Horde"), 0); eq(net(a).Suggest(), "open")
  X.refuse(a, 9); press(a, 12); wants(a, 12, "no", "code")
  _, X, a = world(); openAll(a); press(a, 12); wants(a, 12, "unclear", "noack")
end)

test("Weiche: gruen, gelb, rot, offen", function()
  local _, _, a = world()
  local function sw(t) return net(a).Switch(function(s) local r = t[s] or "unclear"; return r, t.why end) end
  local all = { [1] = "go", [4] = "go", [6] = "go", [7] = "go", [9] = "go" }
  eq(sw(all), "green")
  for _, s in ipairs({ 4, 6, 7, 9 }) do
    all[s] = "no"; eq(sw(all), "yellow", "Schritt " .. s .. " fehlt")
    all[s] = nil; eq(sw(all), "yellow", "Schritt " .. s .. " unklar"); all[s] = "go"
  end
  eq(sw({ [1] = "no", why = "oneway" }), "yellow"); eq(sw({ [1] = "no", why = "code" }), "red"); eq(sw({}), "open")
end)

test("Secrets in allen Ereignissen: kein Fehler, nichts gespeichert, nie 'geht' beim Namen", function()
  local _, X, a, b = pair()
  local S = M.Secret
  local msg = "P1\tN\t1\t99\tX\tHorde\tPvP\t1\tid"
  for i = 1, 4 do
    local v = { "RevengeBookNet", msg, "CHANNEL", "Berta Senf-Forever" }
    v[i] = S("arg" .. i)
    a.fire("CHAT_MSG_ADDON", v[1], v[2], v[3], v[4])
  end
  a.fire("CHAT_MSG_CHANNEL_NOTICE", S("t"), S("x"), S("x"), S("c"), S("x"), S("x"), S("n", "number"), S("n", "number"), S("b"))
  a.fire("CHAT_MSG_CHANNEL_NOTICE", "MUTED", "", "", S("c"), "", "", 0, 0, S("b"))
  a.fire("CHAT_MSG_CHANNEL_NOTICE_USER", S("t"), S("w"), "", S("c"), S("b"), "", 0, 0, S("b"))
  a.fire("CHAT_MSG_CHANNEL_NOTICE_USER", "OWNER_CHANGED", S("w"), "", ROOM, S("b"), "", 0, 0, ROOM)
  a.fire("CHAT_MSG_SYSTEM", S("text"))
  X.secretSender()
  press(a, 4); wants(a, 4, "no", "secret")
  a.env.GetChannelName = function() return S("id", "number"), S("name") end
  press(a, 1, 30)
  eq(#M.errors, 0, tostring(M.errors[1]))
  no(M.ContainsSecret(a.env.DeathNoteDB.probe) or M.ContainsSecret(b.env.DeathNoteDB.probe), "Secret gespeichert")
end)

test("Statisch: Ereigniswerte gehen zuerst durch IsSecret", function()
  local h = assert(io.open(M.ADDON_DIR .. "NetProbe.lua")); local src = h:read("*a"); h:close()
  ok(src:find("if IsSecret(prefix) or prefix ~= C.PREFIX", 1, true)); ok(src:find("if IsSecret(channel) or type(channel)", 1, true))
  ok(src:find("if not IsSecret(sender) then", 1, true)); ok(src:find("if IsSecret(text) or type(text)", 1, true))
end)

test("Fremdes und Kaputtes auf dem Praefix: verworfen; Antworten gedeckelt", function()
  local _, X, a = pair()
  local D = net(a).Decode
  for _, s in ipairs({ "", "P1", "P2\tN\t1\t9\tX\tH\tP\t1\tid", "P1\tN\t1\t9", "P1\tN\tx\t9\tX\tH\tP\t1\tid", "P1\tZ\t1\t9",
    "P1\tL\t1\t9\t9", "P1\tL\t1\t%zz", "P1\tG\t1\t9\tName\tKeineGuid\t2026-12-25", "P1\tN\t1\t9\t" .. ("x"):rep(90) .. "\tH\tP\t1\tid" }) do
    no(D(s), "verworfen: " .. s)
  end
  ok(D("P1\tL\t1\t9"))
  net(a).Step(1); M.Advance(14)
  local n = #X.calls
  for i = 1, 60 do a.fire("CHAT_MSG_ADDON", "RevengeBookNet", "P1\tN\t" .. i .. "\t99\tX\tHorde\tPvP\t1\tid", "CHANNEL", "Flut" .. i .. "-Forever") end
  ok(#X.calls - n <= 20, "hoechstens 20 Antworten je Minute: " .. (#X.calls - n))
  local c = 0
  for _ in pairs(a.env.DeathNoteDB.probe.net.senders) do c = c + 1 end
  ok(c <= 20, "Absender gedeckelt: " .. c)
end)

test("Gespeichertes: kaputte Daten, /dn probe und die alten Zaehler", function()
  local W, X, a = world()
  local db = a.env.DeathNoteDB
  db.probe = { call = { counts = {}, net = { heard = { CHANNEL = 4 }, join = "1" } },
    net = { days = { ["2026-12-24"] = { s1 = { res = "quatsch" }, s2 = 5, s4 = { res = "go", why = {} } }, x = 3 }, states = 7,
      senders = { A = { heard = "x" } }, sides = { a = "b" }, codes = { id = { ["0"] = {} } }, guids = { N = { d = 4 } },
      heardGuids = { N = {} }, chan = 1, throttle = 2, log = "x" } }
  local a2 = W.client("Anton", "Wurst", "Gilde", { fullSender = true, db = db })
  a.loggedIn = false; X.replace(a, a2); a2.login()
  local p = a2.env.DeathNoteDB.probe
  eq(p.net.days["2026-12-24"].s1, nil); eq(p.net.days["2026-12-24"].s4.res, "go"); eq(p.net.days.x, nil)
  eq(p.call.net.heard.CHANNEL, 4, "alte Zaehler bleiben")
  a2.fire("CHAT_MSG_ADDON", "DeathNoteSOS", "1\tN\t5", "CHANNEL", "Berta Senf-Forever")
  eq(p.call.net.heard.CHANNEL, 5, "alte Versionen werden weiter gezaehlt")
  openAll(a2); press(a2, 1); wants(a2, 1, "unclear")
  a2.ns.Probe.Run(false)
  a2.fire("PLAYER_LOGOUT")
  eq(a2.env.DeathNoteDB.probe.net.days[net(a2).Day()].s1.res, "unclear", "/dn probe wirft nichts weg")
end)

test("Modell: Grundverhalten ohne Schalter (fuer den Rechenkern)", function()
  local _, X, a, b, c = world()
  local got = {}
  for _, x in ipairs({ a, b, c }) do
    x.ns:RegisterEvent("CHAT_MSG_ADDON", function(_, p, t, ch, s) if p == "Probe" then got[#got + 1] = x.name .. ":" .. t .. ":" .. ch .. ":" .. s end end)
    x.env.JoinTemporaryChannel("Raum")
  end
  eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "zu frueh", "CHANNEL", "3"), 7)
  M.Advance(1)
  eq((a.env.GetChannelName("Raum")), 3); eq(X.members("Raum", "Horde"), 3)
  eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "hallo", "CHANNEL", "3"), 0)
  eq(#got, 0, "nicht sofort"); M.Advance(1)
  eq(table.concat(got, " "), "Anton:hallo:CHANNEL:Anton Wurst-Forever Berta:hallo:CHANNEL:Anton Wurst-Forever Curt:hallo:CHANNEL:Anton Wurst-Forever")
  X.limit(3); X.leave(c, "Raum"); X.limit(2); c.env.JoinTemporaryChannel("Raum"); M.Advance(1); no(X.isMember(c, "Raum"), "voll")
  X.throttle(a, 2, 3, 10)
  eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "x", "CHANNEL", "3"), 0); eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "x", "CHANNEL", "3"), 3)
  M.Advance(11); eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "x", "CHANNEL", "3"), 0, "nach dem Fenster wieder frei")
  -- guild messages keep their old way
  eq(a.env.C_ChatInfo.SendAddonMessage("Probe", "gilde", "GUILD"), 0)
end)

M.done("test_sonde200_kanal")
