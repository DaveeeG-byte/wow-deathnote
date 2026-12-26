-- After-hunt 200 a 02 (niedrig): "Danke" to an avenger who is online but said nothing in the channel for a minute (the
-- usual case: a client speaks every few hours). The whisper arrives at the first try, but RealmHonor.sayThanks takes it
-- as delivered only when he was heard within C.THANKS_NEAR = 60 s. So it stays "late": it is whispered six times, and
-- Honor.Thanks("said")[i].waiting / Catches()[i].thanksWaiting say "not arrived" for up to 14 days. The receiver counts
-- every copy against the sender's 10 thanks a day before it sees that it has it already (hearing.T: flood before known).
-- luajit tests/jagd200/nach_a_02_dank_still.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, KEY, M = F.soll, F.KEY, F.M
F.lauf("Danke an einen, der da ist und schweigt", function()
  local W, X, a, b, c, d = F.runde(4)
  F.toetet(c)
  M.units.party1 = { guid = W.guidOf(c), name = "Cora", surname = "Klee" }
  d.ns:Fire("GROUP_KILL", { name = "Taeter", surname = "Lamm", guid = F.K.GUID }, W.guidOf(c), "party1", time())
  M.units.party1 = nil
  W.run(400)
  local cat = a.Ho.Catches("Cora Klee")[1]
  soll("Vorbedingung: Anton kann danken, Cora ist da und sprach seit 60 s nicht",
    cat ~= nil and a.Ho.CanThank("Cora Klee", cat.key, cat.t) == true and not a.N.Heard("Cora Klee", 60))
  soll("Vorbedingung: der Klick wird angenommen", a.Ho.Thank("Cora Klee", cat.key, cat.t) == true)
  W.run(30)
  soll("Vorbedingung: der Dank ist nach 30 s bei Cora", #c.Ho.Thanks("got") == 1)
  W.run(6 * 3600)
  local got = c.N.Counters()["heard.T"] or 0
  soll("er wird ihr nicht noch einmal gefluestert", got == 1, got .. " mal gehoert, davon " .. tostring(c.Ho.Counters()["T-known"]) .. " mal 'schon da'")
  soll("und gilt bei Anton als angekommen", a.Ho.Thanks("said")[1].waiting == false and a.Ho.Catches("Cora Klee")[1].thanksWaiting == false)
end)
F.fertig()
