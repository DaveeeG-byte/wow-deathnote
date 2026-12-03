-- 1.9.0 bounty (package 1, K6 to K9, K11): who took part (W), what guild and friends heard, the guild chat line.
-- Anton kills, Berta posted the bounty, Cora is in Anton's group and proves taking part (her own book), Dora only hears.
-- All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local KEY = K.KEY

local function party(shooter)
  M.units.party1 = { exists = true, isPlayer = true, name = shooter.name, surname = shooter.surname,
    guid = shooter.env.UnitGUID("player"), faction = "Horde", level = 40 }
end
-- Cora took part: she sees the target, the mate's PARTY_KILL comes, then her proof (PLAYER_PVP_KILLS_CHANGED)
local function dabei(c, shooter)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", shooter.env.UnitGUID("player"), K.GUID)
  M.Advance(0.4)
  c.fire("PLAYER_PVP_KILLS_CHANGED")
end
local function payday(c) local d = c.env.DeathNoteDB; return d and d.payday or {} end
local function chat(c)
  c.said = {}
  c.env.SendChatMessage = function(text, ch) c.said[#c.said + 1] = { text = text, ch = ch } end
end
-- the logic files plus Share.lua (the guild chat line goes through Share.Send)
local FILES = {}
for _, f in ipairs(M.Files()) do FILES[#FILES + 1] = f end
FILES[#FILES + 1] = "Share.lua"
local function vier(opts)
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, files = FILES })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  local d = W.client("Dora", "Dill", G, { fullSender = true })
  a.login(); b.login(); c.login(); d.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  party(a)
  return W, a, b, c, d
end

H.lauf("(1) Gruppen-Kill: Cora meldet W, Anton, Berta und Dora kennen die Beteiligte; Dora hoert das Kassieren", function()
  local W, a, b, c, d = vier()
  local with, heard = {}, {}
  c.ns:On("PAYDAY_WITH", function(e) with[#with + 1] = e end)
  d.ns:On("PAYDAY_HEARD", function(e) heard[#heard + 1] = e end)
  K.toetet(a)
  dabei(c, a)
  W.run(10)
  H.erwartet("Cora: eine Meldung 'mit erlegt'", #with == 1 and with[1].by == "Anton Wurst" and with[1].g == 50, #with)
  H.erwartet("genau ein W von Cora", #K.msgs(W, "W", c) == 1, #K.msgs(W, "W", c))
  local t = (K.earned(a)[1] or {}).t
  H.erwartet("Anton: Eintrag verdient", t ~= nil)
  local ha = a.ns.Payday.Helpers(KEY, "Anton Wurst", t)
  H.erwartet("Anton kennt Cora als Beteiligte", ha[1] == "Cora Klee", ha[1])
  local hb = b.ns.Payday.Helpers(KEY, "Anton Wurst", t)
  H.erwartet("Berta (Ausloberin) kennt Cora", hb[1] == "Cora Klee", hb[1])
  H.erwartet("Berta: Anspruch steht beim Schuetzen", #K.claims(b) == 1 and K.claims(b)[1].by == "Anton Wurst")
  H.erwartet("Dora: gehoert, 50g von Berta", #heard == 1 and heard[1].g == 50 and heard[1].owner == "Berta Senf", #heard)
  local ring = d.env.DeathNoteDB.glog and d.env.DeathNoteDB.glog.ring or {}
  local cashed = 0
  for _, e in ipairs(ring) do if e.k == "cashed" then cashed = cashed + 1 end end
  H.erwartet("Dora: Chronik hat das Kassieren", cashed == 1, cashed)
  local rows, bal = a.ns.Payday.History()
  H.erwartet("Antons Verlauf: eine Zeile, Bilanz 1 / 50g", #rows == 1 and bal.n == 1 and bal.g == 50, #rows .. " " .. bal.n)
  H.erwartet("Antons Verlauf nennt Cora", rows[1] and rows[1].helpers[1] == "Cora Klee")
  local rd = d.ns.Payday.History()
  H.erwartet("Doras Verlauf: eine gehoerte Zeile", #rd == 1 and rd[1].parts[1].side == "heard")
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(2) ohne Kopfgeld eines anderen: kein W, keine Meldung", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); c.login(); W.run(90)
  party(a)
  K.toetet(a); dabei(c, a); W.run(10)
  H.erwartet("kein W", #K.msgs(W, "W") == 0)
  H.erwartet("Cora hat nichts gespeichert", #(payday(c).heard or {}) == 0)
end)

H.lauf("(3) ohne Beleg (kein Zaehler, keine Ehre-Zeile): kein W", function()
  local W, a, b, c = vier()
  K.toetet(a)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", a.env.UnitGUID("player"), K.GUID)
  W.run(10)
  H.erwartet("kein W ohne Beleg", #K.msgs(W, "W") == 0)
end)

H.lauf("(4) Strafregister aus: der Beleg zaehlt trotzdem fuer das Kopfgeld, das Strafregister bucht nichts", function()
  local W, a, b, c = vier()
  c.ns.Store.Setting("ledger.enabled", false)
  K.toetet(a); dabei(c, a); W.run(10)
  H.erwartet("W trotzdem", #K.msgs(W, "W", c) == 1)
  H.erwartet("Strafregister leer", #c.ns.Ledger.Log() == 0)
end)

H.lauf("(5) in einer Instanz: kein W", function()
  local W, a, b, c = vier()
  M.instance = { true, "pvp" }
  K.toetet(a); dabei(c, a); W.run(10)
  M.instance = { false, "none" }
  H.erwartet("kein W in der Instanz", #K.msgs(W, "W") == 0)
end)

H.lauf("(6) W: gefaelscht (Absender ist nicht der Beteiligte), zu alt, Flut", function()
  local W, a, b, c = vier()
  local P = a.ns.Guild.Proto
  local t = time()
  local function from(sender, text)
    for _, x in ipairs(W.clients) do
      if x.guild == G then x.fire("CHAT_MSG_ADDON", "DeathNote", text, "GUILD", sender) end
    end
    W.run(1)
  end
  from("Cora Klee-Forever", P.EncodeWith(KEY, "Dora Dill", t, "Anton Wurst"))
  H.erwartet("falscher Absender: nichts", #a.ns.Payday.Helpers(KEY, "Anton Wurst", t) == 0)
  from("Cora Klee-Forever", P.EncodeWith(KEY, "Cora Klee", t - 3600, "Anton Wurst"))
  H.erwartet("zu alt: nichts", #a.ns.Payday.Helpers(KEY, "Anton Wurst", t - 3600) == 0)
  for i = 1, 6 do from("Cora Klee-Forever", P.EncodeWith(KEY, "Cora Klee", t - i * 10, "Emil Eiche" .. string.char(96 + i))) end
  local n = 0
  for _, e in ipairs(payday(a).help or {}) do if e.by == "Cora Klee" then n = n + 1 end end
  H.erwartet("Flut: hoechstens 3 je Absender in 10 Minuten", n == 3, n)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(7) Gildenchat: Schalter aus (Standard): nichts; an: genau eine Zeile nach 4 s, nie zweimal", function()
  local W0, a0 = vier()
  chat(a0)
  K.toetet(a0); W0.run(10)
  H.erwartet("Standard aus: keine Zeile", #a0.said == 0 and #K.earned(a0) == 1, #a0.said)
  local W, a, b, c = vier()
  chat(a)
  a.ns.Store.Setting("guild.bountyChat", true)
  K.toetet(a); dabei(c, a)
  W.run(2)
  H.erwartet("noch nicht nach 2 s", #a.said == 0)
  W.run(5)
  H.erwartet("eine Zeile in GUILD", #a.said == 1 and a.said[1].ch == "GUILD", #a.said)
  local line = a.said[1] and a.said[1].text or ""
  H.erwartet("Zeile nennt Ziel, Gold, Auslober und Beteiligte", line:find("Taeter", 1, true) and line:find("50", 1, true)
    and line:find("Berta", 1, true) and line:find("Cora", 1, true), line)
  local t = (K.earned(a)[1] or {}).t
  local ok, why = a.ns.Payday.Say(a.ns.Payday.Kill(K.earned(a)[1]), "click")
  H.erwartet("Knopf danach: schon gesagt", ok == false and why == "said", why)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(8) Gildenchat im Kampf: wartet bis nach dem Kampf; in der Instanz und ohne Gilde: nie", function()
  local W, a, b, c = vier()
  chat(a)
  a.ns.Store.Setting("guild.bountyChat", true)
  a.combat = true
  K.toetet(a); W.run(10)
  H.erwartet("im Kampf: keine Zeile", #a.said == 0)
  a.combat = false
  a.fire("PLAYER_REGEN_ENABLED"); W.run(1)
  H.erwartet("nach dem Kampf: eine Zeile", #a.said == 1, #a.said)
  -- instance
  M.Advance(400)
  local x = { key = KEY, name = "Taeter Lamm", char = "Anton Wurst", t = time(), g = 10, recs = {}, helpers = {} }
  M.instance = { true, "party" }
  local ok, why = a.ns.Payday.Say(x, "click")
  M.instance = { false, "none" }
  H.erwartet("Instanz: nein", ok == false and why == "instance", why)
  a.guild = nil
  ok, why = a.ns.Payday.Say(x, "click")
  H.erwartet("ohne Gilde: nein", ok == false and why == "noguild", why)
end)

H.lauf("(9) Neuladen: gesagt bleibt gesagt", function()
  local W, a, b, c = vier()
  chat(a)
  a.ns.Store.Setting("guild.bountyChat", true)
  K.toetet(a); W.run(10)
  H.erwartet("eine Zeile", #a.said == 1)
  local x = K.earned(a)[1]
  local a2 = K.weg(W, a, { fullSender = true, files = FILES }); a2.login(); W.run(5)
  chat(a2)
  local ok, why = a2.ns.Payday.Say(a2.ns.Payday.Kill(K.earned(a2)[1]) or x, "click")
  H.erwartet("nach Neuladen: nicht noch einmal", ok == false and why == "said", why)
end)

H.lauf("(10) Daten: kaputte Eintraege fallen beim Laden, Deckel 50 / 100 / 50, Verfall 30 Tage", function()
  local W = K.welt()
  local heard, help = {}, {}
  local t = time()
  for i = 1, 70 do heard[i] = { key = KEY, by = "Anton Wurst", t = t - i, g = 5, owner = "Berta Senf", n = 1 } end
  heard[71] = { key = "kaputt", by = "x", t = t, g = 1 }
  heard[72] = { key = KEY, by = "Anton Wurst", t = t - 40 * 86400, g = 5 }
  heard[73] = "Unsinn"
  for i = 1, 130 do help[i] = { key = KEY, shooter = "Anton Wurst", by = "Cora Klee", t = t - i } end
  local db = { payday = { heard = heard, help = help, said = { { key = KEY, t = t, how = "auto" }, { key = 3 } }, junk = 1 } }
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = db })
  a.login(); W.run(5)
  local p = a.env.DeathNoteDB.payday
  H.erwartet("gehoert: 50", #p.heard == 50, #p.heard)
  H.erwartet("Beteiligte: 100", #p.help == 100, #p.help)
  H.erwartet("gesagt: kaputtes raus", #p.said == 1, #p.said)
  H.erwartet("fremdes Feld raus", p.junk == nil)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.fertig()
