-- 1.10.0 announce: mixed operation with the real code of v1.9.0 (git archive of the tag; skipped without the
-- repository). An old book posts a bounty and a hit list call: the new book takes them and fires BOUNTY_ARRIVED and
-- HUNT_ARRIVED once (the notice board's way in), a repeat in the next sync does not fire again. A new book posts: the
-- old one takes it as before, without errors. The saved data of 1.10.0 (field announce) loaded by v1.9.0 and back:
-- nothing breaks, the memory stays. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")
local KEY = K.KEY

local OLD, why = GitBase.Archive(H.DIR, "v1.9.0")
if not OLD then
  io.write("  uebersprungen (Mischbetrieb 1.9.0): " .. tostring(why) .. "\n")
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
  opts.fullSender, opts.dir, opts.files, opts.version = true, OLD, OLDFILES, "1.9.0"
  return W.client(name, surname, guild, opts)
end
local function heard(c)
  local b, j = {}, {}
  c.ns:On("BOUNTY_ARRIVED", function(r) b[#b + 1] = r end)
  c.ns:On("HUNT_ARRIVED", function(r) j[#j + 1] = r end)
  return b, j
end

H.lauf("(1) 1.9.0 sendet Kopfgeld und Aufruf: 1.10.0 meldet beides genau einmal", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = alt(W, "Berta", "Senf", G)
  local gotB, gotJ = heard(a)
  a.login(); b.login(); W.run(90)
  H.erwartet("1.9.0 setzt Kopfgeld", b.ns.Guild.SetBounty(KEY, 40) == true)
  W.run(10)
  local okR = pcall(b.ns.Guild.Release, KEY, { why = "Grund" })
  W.run(10)
  H.erwartet("BOUNTY_ARRIVED einmal, Absender und Betrag", #gotB == 1 and gotB[1].g == 40 and gotB[1].by == "Berta Senf",
    #gotB)
  H.erwartet("HUNT_ARRIVED einmal (wenn 1.9.0 aufrufen konnte)", not okR or #gotJ == 1, #gotJ)
  -- the next sync repeats both: nothing new
  M.Advance(400)
  a.ns.Guild.SyncNow(); W.run(30)
  H.erwartet("Abgleich: keine Wiederholung", #gotB == 1 and (not okR or #gotJ == 1), #gotB .. "/" .. #gotJ)
  -- raised: once more; lowered: not
  b.ns.Guild.SetBounty(KEY, 60); W.run(10)
  H.erwartet("erhoeht: noch einmal", #gotB == 2 and gotB[2].prev == 40, #gotB)
  b.ns.Guild.SetBounty(KEY, 20); W.run(10)
  H.erwartet("gesenkt: nicht", #gotB == 2, #gotB)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(2) 1.10.0 sendet: 1.9.0 nimmt es wie bisher, ohne Fehler", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = alt(W, "Berta", "Senf", G)
  a.login(); b.login(); W.run(90)
  H.erwartet("1.10.0 setzt Kopfgeld", a.ns.Guild.SetBounty(KEY, 50) == true)
  W.run(10)
  H.erwartet("1.9.0 kennt es", b.ns.Guild.HasBounty(KEY) == true)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.lauf("(3) Buch der 1.10.0 (Feld announce) in 1.9.0 geladen und zurueck", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  a.login(); W.run(30)
  a.env.DeathNoteDB.announce = { seen = { ["B" .. KEY .. "\0berta senf"] = { g = 40, t = a.env.time() } } }
  local o = H.relog(W, a, {})
  -- reopen with the old code
  a.fire("PLAYER_LOGOUT")
  for i = #W.clients, 1, -1 do if W.clients[i] == o then table.remove(W.clients, i) end end
  local old = alt(W, "Anton", "Wurst", G, { db = o.env and o.env.DeathNoteDB or H.tiefe_kopie(a.env.DeathNoteDB) })
  old.login(); W.run(30)
  H.erwartet("1.9.0 laedt ohne Fehler", #M.errors == 0, M.errors[1])
  local back = H.relog(W, old, {})
  back.login(); W.run(30)
  local seen = back.env.DeathNoteDB.announce and back.env.DeathNoteDB.announce.seen
  H.erwartet("zurueck in 1.10.0: Gedaechtnis noch da", type(seen) == "table" and seen["B" .. KEY .. "\0berta senf"] ~= nil)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

GitBase.Clean()
H.fertig()
