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
  H.erwartet("G: Name, Rang 6, Weg e, 194, 0 Kerben, Zeit; sonst nichts", #f == 8 and f[3] == "Anton Wurst" and f[4] == "6"
    and f[5] == "e" and f[6] == "194" and f[7] == "0", table.concat(f, "|"))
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
  end)
else
  io.write("  uebersprungen (1.8.0): " .. tostring(why) .. "\n")
end
GitBase.Clean()
H.fertig()
