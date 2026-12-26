-- After-hunt 200 a 01 (niedrig): since the fix of tempo 2 RealmBounty looks through its table in pieces (C.START_STEP per
-- frame) and is not on() until the last one. An own killing blow in those frames (a /reload in the middle of a fight) is
-- dropped by onKill for good: no record, no claim, the bounty of 50g is never earned. Before the fix the table was read
-- within READY. The list (Realm.lua) keeps an own death for after its start (lateDeaths); the kill has no such place.
-- luajit tests/jagd200/nach_a_01_start_kill.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, H, KEY = F.soll, F.H, F.KEY
F.lauf("ein Kill in den Frames des Starts", function()
  local W, X, a, b = F.runde(3)
  soll("Vorbedingung: Berta lobt 50g aus, Anton sieht es", b.B.Post(KEY, 50) == true)
  W.run(20)
  soll("Vorbedingung: Anton sieht das Kopfgeld", a.B.Has(KEY))
  -- Anton's table holds 40 more bounties heard (the cap is 300), so the start takes a few frames
  local heard = a.env.DeathNoteDB.realm.bounty.heard
  for i = 1, 40 do heard["Xx" .. string.char(97 + i % 26) .. string.char(97 + math.floor(i / 26)) .. "-Lamm"] = H.tiefe_kopie(heard[KEY]) end
  a.fire("PLAYER_LOGOUT")
  local db = H.tiefe_kopie(a.env.DeathNoteDB)
  a.loggedIn = false
  for i = #W.clients, 1, -1 do if W.clients[i] == a then table.remove(W.clients, i) end end
  local n = W.neu("Anton", "Wurst", { db = db })
  n.login(); F.mods(n)                                   -- /reload
  soll("Vorbedingung: er macht mit, der Gesuchte ist bekannt", n.R.Enabled() and n.R.Tier(KEY) == 2)
  F.toetet(n)                                            -- the killing blow lands in the same frame
  W.run(120)
  soll("Vorbedingung: nach dem Start ist das Kopfgeld wieder da", n.B.Has(KEY) or #n.B.Earned() == 1)
  soll("der Kill waehrend des Starts verdient das Kopfgeld", #n.B.Earned() == 1 and #b.B.Claims() == 1,
    "verdient " .. #n.B.Earned() .. ", Ansprueche bei Berta " .. #b.B.Claims())
end)
F.fertig()
