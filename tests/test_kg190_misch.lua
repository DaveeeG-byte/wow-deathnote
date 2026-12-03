-- 1.9.0 bounty next to 1.8.0 (the real code of v1.8.0 from git; skipped without the repository): 1.8.0 drops W as an
-- unknown kind and keeps its data; a V of a 1.8.0 shooter still makes the heard payday at 1.9.0; a 1.9.0 shooter still
-- gets his claim at a 1.8.0 poster; the book of 1.9.0 loaded by 1.8.0 and back loses nothing. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")
local KEY = K.KEY

local OLD, why = GitBase.Archive(H.DIR, "v1.8.0")
if not OLD then
  io.write("  uebersprungen (Mischbetrieb 1.8.0): " .. tostring(why) .. "\n")
  GitBase.Clean()
  H.fertig()
  return
end
local OLDFILES = {}
for _, f in ipairs(M.FILES) do
  local fh = io.open(OLD .. f, "r")
  if fh then fh:close(); OLDFILES[#OLDFILES + 1] = f end
end
local function alt(W, name, surname, guild, opts)
  opts = opts or {}
  opts.fullSender, opts.dir, opts.files, opts.version = true, OLD, OLDFILES, "1.8.0"
  return W.client(name, surname, guild, opts)
end
local function party(shooter)
  M.units.party1 = { exists = true, isPlayer = true, name = shooter.name, surname = shooter.surname,
    guid = shooter.env.UnitGUID("player"), faction = "Horde", level = 40 }
end
local function dabei(c, shooter)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", shooter.env.UnitGUID("player"), K.GUID)
  M.Advance(0.4)
  c.fire("PLAYER_PVP_KILLS_CHANGED")
end
local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}
  seen[t] = o
  for k, v in pairs(t) do o[copy(k, seen)] = copy(v, seen) end
  return o
end

H.lauf("(1) 1.8.0 als Dritter: verwirft W still (Art unbekannt), kein Fehler, nichts gespeichert", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  local d = alt(W, "Dora", "Dill", G)
  a.login(); b.login(); c.login(); d.login(); W.run(90)
  H.erwartet("Vorbedingung: Kopfgeld", b.ns.Guild.SetBounty(KEY, 50) == true)
  W.run(10)
  party(a)
  K.toetet(a); dabei(c, a); W.run(10)
  H.erwartet("W ging hinaus", #K.msgs(W, "W", c) == 1)
  local st = d.ns.Guild.Bridge.gctx.stats
  H.erwartet("1.8.0: W als 'type' verworfen", st.lastReason == "type" or (st.dropped or 0) > 0, st.lastReason)
  H.erwartet("1.8.0: kein payday", d.env.DeathNoteDB.payday == nil)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(2) 1.8.0 als Schuetze: V wie immer; 1.9.0 hoert das Kassieren, die Ausloberin hat den Anspruch", function()
  local W = K.welt()
  local a = alt(W, "Anton", "Wurst", G)
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local d = W.client("Dora", "Dill", G, { fullSender = true })
  a.login(); b.login(); d.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 40); W.run(10)
  K.toetet(a); W.run(10)
  H.erwartet("V von 1.8.0", #K.msgs(W, "V", a) == 1)
  H.erwartet("Berta: Anspruch", #K.claims(b) == 1)
  local rows = d.ns.Payday.History()
  H.erwartet("Dora: gehoert", #rows == 1 and rows[1].g == 40, #rows)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(3) 1.9.0 als Schuetze, 1.8.0 als Ausloberin: Anspruch wie in 1.8.0", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = alt(W, "Berta", "Senf", G)
  a.login(); b.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 40); W.run(10)
  K.toetet(a); W.run(10)
  H.erwartet("1.8.0: Anspruch", #K.claims(b) == 1 and K.claims(b)[1].by == "Anton Wurst")
  H.erwartet("1.9.0: verdient", #K.earned(a) == 1)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(4) Buch der 1.9.0 in 1.8.0 geladen und zurueck: payday und Schalter bleiben, kein Fehler", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  a.login(); W.run(5)
  a.ns.Store.Setting("guild.bountyChat", true)
  a.env.DeathNoteDB.payday = { heard = { { key = KEY, by = "Emil Eiche", t = time(), g = 7, owner = "Berta Senf", n = 1 } },
    help = { { key = KEY, shooter = "Emil Eiche", by = "Cora Klee", t = time() } }, said = {} }
  a.fire("PLAYER_LOGOUT")
  local db = copy(a.env.DeathNoteDB)
  local W2 = K.welt()
  local o = alt(W2, "Anton", "Wurst", G, { db = db })
  o.login(); W2.run(5)
  o.fire("PLAYER_LOGOUT")
  H.erwartet("1.8.0: payday unberuehrt", o.env.DeathNoteDB.payday and #o.env.DeathNoteDB.payday.heard == 1)
  H.erwartet("1.8.0: kein Fehler", #M.errors == 0, M.errors[1])
  local db2 = copy(o.env.DeathNoteDB)
  local W3 = K.welt()
  local n = W3.client("Anton", "Wurst", G, { fullSender = true, db = db2 })
  n.login(); W3.run(5)
  H.erwartet("zurueck in 1.9.0: Eintrag da", #n.ns.Payday.History() == 1)
  H.erwartet("zurueck in 1.9.0: Schalter an", n.ns.Store.Setting("guild.bountyChat") == true)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(5) Buch der 1.8.0 in 1.9.0: liest fehlerfrei, Schalter aus", function()
  local W = K.welt()
  local o = alt(W, "Anton", "Wurst", G)
  local b = alt(W, "Berta", "Senf", G)
  o.login(); b.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 40); W.run(10)
  K.toetet(o); W.run(10)
  o.fire("PLAYER_LOGOUT")
  local db = copy(o.env.DeathNoteDB)
  local W2 = K.welt()
  local n = W2.client("Anton", "Wurst", G, { fullSender = true, db = db })
  n.login(); W2.run(5)
  local rows, bal = n.ns.Payday.History()
  H.erwartet("1.9.0 liest den Eintrag der 1.8.0 als verdient", #rows == 1 and bal.n == 1, #rows)
  H.erwartet("Schalter aus", n.ns.Store.Setting("guild.bountyChat") == false)
  H.erwartet("kein Fehler", #M.errors == 0, M.errors[1])
end)

GitBase.Clean()
H.fertig()
