-- 1.9.0 overview (U16): the ranking with guild and friends. Message G carries the own rank, path, sum and notches
-- only; it goes out once after the login and when the rank changes, is checked on receipt (sender, bounds, the tier
-- the sum gives), throttled, kept with a cap and an age, withdrawn when the switch goes off; 1.8.0 (the real code of
-- v1.8.0 from git) drops G as an unknown kind without an error. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")

local function book(sum)
  return { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {},
    ledger = { v = 1, victims = {}, log = {}, acc = { r = 0, e = sum, j = 0, s = 0 }, mood = { r = 0, e = sum, j = 0, s = 0 },
      n = 50, counted = 50, tier = 1, path = "e" } }
end
local function rows(c) local d = c.env.DeathNoteDB; return d and d.ranking and d.ranking.rows or {} end

H.lauf("(1) Login: jeder sendet einmal G, jeder kennt die anderen; nur Rang, Weg, Summe, Kerben", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(1600) })
  a.login(); b.login(); W.run(90)
  local ga, gb = K.msgs(W, "G", a), K.msgs(W, "G", b)
  H.erwartet("je ein G", #ga == 1 and #gb == 1, #ga .. "/" .. #gb)
  local f = {}
  for x in (ga[1] and ga[1].text or ""):gmatch("[^\t]+") do f[#f + 1] = x end
  -- fixer E1 (rewritten): the G after the login carries the ask mark "a" as a ninth field, nothing else more
  H.erwartet("G: Name, Rang 6, Weg e, 194, 0 Kerben, Zeit, Frage-Marke; sonst nichts", #f == 9 and f[3] == "Anton Wurst" and f[4] == "6"
    and f[5] == "e" and f[6] == "194" and f[7] == "0" and f[9] == "a", table.concat(f, "|"))
  local r = rows(a)["berta senf"]
  H.erwartet("Anton kennt Berta: Rang 10, 1600, 1 Kerbe", r and r.tier == 10 and r.total == 1600 and r.notch == 1 and r.src == "guild")
  local list, place = a.ns.Ranking.List("all")
  H.erwartet("Liste: Berta vor Anton, Anton auf Platz 2", #list == 2 and list[1].name == "Berta Senf" and place == 2)
end)

H.lauf("(2) Pruefungen beim Empfang: falscher Absender, Rang passt nicht zur Summe, Drossel", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  a.login(); W.run(40)
  local P = a.ns.Guild.Proto
  local t = a.env.time()
  H.gilde(a, P.EncodeRank("Cora Klee", 6, "e", 194, 0, t), "Dora Dill-Forever")
  H.erwartet("fremder Name verworfen", rows(a)["cora klee"] == nil)
  H.gilde(a, P.EncodeRank("Cora Klee", 10, "e", 194, 0, t), "Cora Klee-Forever")
  H.erwartet("Rang 10 bei 194 Punkten verworfen", rows(a)["cora klee"] == nil)
  H.gilde(a, P.EncodeRank("Cora Klee", 6, "e", 194, 3, t), "Cora Klee-Forever")
  H.erwartet("Kerben ohne Rang 10 verworfen", rows(a)["cora klee"] == nil)
  M.Advance(61)
  H.gilde(a, P.EncodeRank("Cora Klee", 6, "e", 194, 0, t), "Cora Klee-Forever")
  H.erwartet("gueltig angenommen", rows(a)["cora klee"] and rows(a)["cora klee"].total == 194)
  t = a.env.time()
  H.gilde(a, P.EncodeRank("Cora Klee", 7, "e", 300, 0, t), "Cora Klee-Forever")
  H.erwartet("zweites G binnen 60 s gedrosselt", rows(a)["cora klee"].total == 194)
end)

H.lauf("(3) Schalter aus: Ruecknahme, Berta streicht Anton sofort; Rangwechsel sendet neu", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(50) })
  a.login(); b.login(); W.run(90)
  H.erwartet("Vorbedingung: Berta kennt Anton", rows(b)["anton wurst"] ~= nil)
  local n0 = #K.msgs(W, "G", a)
  a.ns.Store.Setting("ledger.shareRank", false)
  W.run(70)
  H.erwartet("eine Ruecknahme (Rang 0)", #K.msgs(W, "G", a) == n0 + 1 and K.msgs(W, "G", a)[n0 + 1].text:find("\t0\t%-\t0\t0\t") ~= nil)
  H.erwartet("Berta hat Anton gestrichen", rows(b)["anton wurst"] == nil)
  a.ns.Store.Setting("ledger.shareRank", true)
  W.run(70)
  H.erwartet("wieder an: neu gesendet", rows(b)["anton wurst"] ~= nil)
  local n1 = #K.msgs(W, "G", a)
  a.ns:Fire("REPUTE_RANK", 6, "e", 5, "e"); W.run(70)
  H.erwartet("gleicher Stand: nichts doppelt", #K.msgs(W, "G", a) == n1)
end)

H.lauf("(4) Verfall nach 30 Tagen und Deckel 200", function()
  local W = K.welt()
  local T0 = math.floor(M.epoch + M.now)
  local db = book(194)
  db.ranking = { rows = {} }
  for i = 1, 210 do
    db.ranking.rows["spieler " .. i] = { name = "Spieler " .. i, tier = 2, path = "e", total = 10, notch = 0, t = T0 - i * 60, src = "guild" }
  end
  db.ranking.rows["alt"] = { name = "Alt", tier = 2, total = 10, notch = 0, t = T0 - 31 * 86400, src = "guild" }
  db.ranking.rows["kaputt"] = { name = "Kaputt", tier = 99, total = 10, notch = 0, t = T0, src = "guild" }
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = db })
  a.login(); W.run(5)
  local n = 0
  for _ in pairs(rows(a)) do n = n + 1 end
  H.erwartet("hoechstens 200, alt und kaputt fort", n == 200 and rows(a)["alt"] == nil and rows(a)["kaputt"] == nil, n)
end)

H.lauf("(6) Ruecknahme kurz nach dem eigenen G kommt an (die Drossel haelt nur Staende auf)", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(50) })
  a.login(); b.login(); W.run(35)
  H.erwartet("Vorbedingung: Berta kennt Anton", rows(b)["anton wurst"] ~= nil)
  a.ns.Store.Setting("ledger.shareRank", false)
  W.run(5)
  H.erwartet("Ruecknahme binnen 60 s: Berta hat Anton gestrichen", rows(b)["anton wurst"] == nil)
end)

H.lauf("(7) Schalter in einer frueheren Sitzung gesendet, jetzt aus: Ruecknahme nach dem Login, einmal", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = book(50) })
  a.login(); b.login(); W.run(90)
  H.erwartet("Vorbedingung: Berta kennt Anton", rows(b)["anton wurst"] ~= nil)
  -- off before the next login (another client of the same account, or the setting right at the start)
  a.ns.Store.DB().settings.ledger = a.ns.Store.DB().settings.ledger or {}
  local a2 = H.relog(W, a)
  a2.env.DeathNoteDB.settings.ledger = a2.env.DeathNoteDB.settings.ledger or {}
  a2.env.DeathNoteDB.settings.ledger.shareRank = false
  local n0 = #K.msgs(W, "G", a2)
  a2.login(); W.run(90)
  local g = K.msgs(W, "G", a2)
  H.erwartet("genau eine Ruecknahme", #g == n0 + 1 and g[#g].text:find("\t0\t%-\t0\t0\t") ~= nil, #g - n0)
  H.erwartet("Berta hat Anton gestrichen", rows(b)["anton wurst"] == nil)
  local a3 = H.relog(W, a2)
  local n1 = #K.msgs(W, "G", a3)
  a3.login(); W.run(90)
  H.erwartet("naechste Sitzung: keine zweite Ruecknahme", #K.msgs(W, "G", a3) == n1)
end)

local OLD, why = GitBase.Archive(H.DIR, "v1.8.0")
if OLD then
  local OLDFILES = {}
  for _, f in ipairs(M.FILES) do
    local fh = io.open(OLD .. f, "r")
    if fh then fh:close(); OLDFILES[#OLDFILES + 1] = f end
  end
  H.lauf("(5) 1.8.0 (echter Code) verwirft G still, ohne Fehler", function()
    local W = K.welt()
    local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
    local d = W.client("Dora", "Dill", G, { fullSender = true, dir = OLD, files = OLDFILES, version = "1.8.0" })
    a.login(); d.login(); W.run(90)
    H.erwartet("Anton sendete G", #K.msgs(W, "G", a) >= 1)
    local st = d.ns.Guild.Bridge.gctx.stats
    H.erwartet("1.8.0: als 'type' verworfen", st.lastReason == "type" or (st.dropped or 0) > 0, st.lastReason)
    H.erwartet("1.8.0: kein Fehler, nichts gespeichert", #M.errors == 0 and d.env.DeathNoteDB.ranking == nil, M.errors[1])
    -- exactly this message: one G more, one drop more, reason "type"
    local d0 = st.dropped or 0
    H.gilde(d, a.ns.Guild.Proto.EncodeRank("Anton Wurst", 6, "e", 194, 0, d.env.time()), "Anton Wurst-Forever")
    H.erwartet("1.8.0: genau dieses G als 'type' verworfen", (st.dropped or 0) == d0 + 1 and st.lastReason == "type",
      tostring(st.lastReason) .. " " .. tostring((st.dropped or 0) - d0))
  end)
  H.lauf("(5b) andere Richtung: 1.9.0 neben 1.8.0 (Hallo, Antworten, Kopfgeld) ohne Fehler, 1.8.0 nicht in der Rangliste", function()
    local W = K.welt()
    local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(194) })
    local d = W.client("Dora", "Dill", G, { fullSender = true, dir = OLD, files = OLDFILES, version = "1.8.0" })
    a.login(); d.login(); W.run(90)
    H.erwartet("1.8.0 sendet kein G", #K.msgs(W, "G", d) == 0)
    local list = a.ns.Ranking.List("all")
    H.erwartet("Rangliste bei 1.9.0: nur Anton", #list == 1 and list[1].me == true, #list)
    local known = false
    for _, m in ipairs(a.ns.Guild.Members()) do if m.full == "Dora Dill" or m.name == "Dora" then known = true end end
    H.erwartet("1.9.0 kennt Dora (1.8.0) als Kollegin mit Buch", known)
    -- a newcomer of 1.8.0 in the running session of 1.9.0: Anton's reply logic meets no G
    local d2 = W.client("Emil", "Eiche", G, { fullSender = true, dir = OLD, files = OLDFILES, version = "1.8.0" })
    d2.login(); W.run(90)
    H.erwartet("1.8.0 nach Neuanmeldung: weiter kein G, keine Zeile", #K.msgs(W, "G", d2) == 0 and #a.ns.Ranking.List("all") == 1)
    H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
  end)
  H.lauf("(5c) Buch der 1.9.0 (Rangliste, Gesehen, Kerben, Schalter aus) in 1.8.0 und zurueck: nichts bricht, nichts geht verloren", function()
    local W = K.welt()
    local a = W.client("Anton", "Wurst", G, { fullSender = true, db = book(1600) })
    a.login(); W.run(90)
    local db0 = a.env.DeathNoteDB
    db0.ranking.rows["cora klee"] = { name = "Cora Klee", tier = 6, path = "e", total = 194, notch = 0, t = a.env.time(), src = "guild" }
    db0.seen = { rows = { { key = "Taeter-Lamm", name = "Taeter", surname = "Lamm", class = "ROGUE", level = 40,
      t = a.env.time(), zone = "Schlingendorntal" } } }
    a.ns.Store.Setting("ledger.shareRank", false)
    H.erwartet("Vorbedingung: Kerbe gemerkt", db0.ledger.notch == 1, db0.ledger.notch)
    a.fire("PLAYER_LOGOUT")
    local db = H.tiefe_kopie(a.env.DeathNoteDB)
    local W2 = K.welt()
    local o = W2.client("Anton", "Wurst", G, { fullSender = true, dir = OLD, files = OLDFILES, version = "1.8.0", db = db })
    o.login(); W2.run(90)
    H.erwartet("1.8.0: kein Fehler beim Laden und in 90 s", #M.errors == 0, M.errors[1])
    H.erwartet("1.8.0: Strafregister liest 1600 Punkte", o.ns.Ledger.Repute().total == 1600)
    o.fire("PLAYER_LOGOUT")
    local back = H.tiefe_kopie(o.env.DeathNoteDB)
    H.erwartet("1.8.0 laesst ranking, seen, notch, Schalter stehen", back.ranking and back.ranking.rows["cora klee"]
      and back.seen and back.seen.rows and #back.seen.rows == 1 and back.ledger.notch == 1
      and back.settings.ledger.shareRank == false)
    local W3 = K.welt()
    local n = W3.client("Anton", "Wurst", G, { fullSender = true, db = back })
    n.login(); W3.run(90)
    local list = n.ns.Ranking.List("all")
    H.erwartet("zurueck in 1.9.0: Cora in der Rangliste", #list == 2 and list[2].name == "Cora Klee", #list)
    H.erwartet("zurueck in 1.9.0: Schalter aus, kein Stand gesendet", #K.msgs(W3, "G", n) == 0 or
      K.msgs(W3, "G", n)[1].text:find("\t0\t%-\t0\t0\t") ~= nil)
    H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
  end)
else
  io.write("  uebersprungen (1.8.0): " .. tostring(why) .. "\n")
end
GitBase.Clean()
H.fertig()
