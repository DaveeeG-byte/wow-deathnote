-- Hunt 200 funktion 07 (mittel): "Danke" for a confirmed catch while the avenger is offline (the usual case: one reads
-- the board in the evening, he played in the morning). T is one whisper, never repeated: the game refuses it ("no
-- player named ..."), RealmNet puts it on the channel instead, where nobody it is meant for listens, and reports it as
-- sent. The book of the thanking player says "thanked" for good (Honor.CanThank: known), the avenger never gets it,
-- also not when he is back an hour later.
-- luajit tests/jagd200/funktion_07_dank_offline.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, H, KEY, M = F.soll, F.H, F.KEY, F.M
F.lauf("Danke an einen, der gerade nicht da ist", function()
  local W, X, a, b, c, d = F.runde(4)
  F.toetet(c)                                           -- Cora kills the wanted player, Dora (her group) saw it
  M.units.party1 = { guid = W.guidOf(c), name = "Cora", surname = "Klee" }
  d.ns:Fire("GROUP_KILL", { name = "Taeter", surname = "Lamm", guid = F.K.GUID }, W.guidOf(c), "party1", time())
  M.units.party1 = nil
  W.run(120)
  local cat = a.Ho.Catches("Cora Klee")[1]
  soll("Vorbedingung: Anton sieht Coras belegten Fang und kann danken", cat ~= nil and a.Ho.CanThank("Cora Klee", cat.key, cat.t) == true)
  c.fire("PLAYER_LOGOUT"); c.loggedIn = false           -- Cora logs out
  local db = H.tiefe_kopie(c.env.DeathNoteDB)
  for i = #W.clients, 1, -1 do if W.clients[i] == c then table.remove(W.clients, i) end end
  W.run(60)
  local ok = a.Ho.Thank("Cora Klee", cat.key, cat.t)
  W.run(120)
  soll("Vorbedingung: der Klick wurde angenommen und gilt als gesagt", ok == true and #a.Ho.Thanks("said") == 1)
  c = W.neu("Cora", "Klee", { db = db }); c.login(); F.mods(c)
  W.run(2 * 3600)                                       -- both online for two hours
  soll("Cora bekommt den Dank, sobald sie wieder da ist", #c.Ho.Thanks("got") == 1, #c.Ho.Thanks("got"))
end)
F.fertig()
