-- Hunt 200 funktion 06 (mittel): the poster's word "paid" (Q with s = 1 to all) goes out once, at the moment of the
-- booking. The shooter's word "the gold came" (R) is repeated daily for 7 days, the taking back (b) every 2 hours. A
-- client that saw the bounty and the kill (A) but was offline in the minute of the payment (a letter takes an hour,
-- people pay the next day) hears R and b for days, never the Q: REALM_CLAIM_SETTLED never fires there, RealmBounty.
-- Confirmed stays nil, and the board of the avengers never shows the catch that a paid bounty proves. Half of the
-- repeating (R) is there, the other half (Q) is missing.
-- luajit tests/jagd200/funktion_06_quittung_einmal.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, H, KEY = F.soll, F.H, F.KEY
F.lauf("bezahlt, waehrend einer offline war", function()
  local W, X, a, b, c = F.runde(3)
  soll("Vorbedingung: ausgehaengt", b.B.Post(KEY, 50) == true)
  W.run(10)
  F.toetet(a); W.run(70)
  soll("Vorbedingung: Cora sah das Kopfgeld und hoerte Antons Kill", c.B.Has(KEY) and c.Ho.Counters()["A-ok"] == 1)
  c.fire("PLAYER_LOGOUT"); c.loggedIn = false                       -- Cora goes to bed
  local db = H.tiefe_kopie(c.env.DeathNoteDB)
  for i = #W.clients, 1, -1 do if W.clients[i] == c then table.remove(W.clients, i) end end
  F.brief(b, a, 50); W.run(20); F.nimmt(a); W.run(120)              -- paid and received
  local t = a.B.Earned()[1].t
  soll("Vorbedingung: bei Anton und Berta belegt", a.B.Confirmed(KEY, "Anton Wurst", t) == "Berta Senf" and #b.Ho.List("week") == 1)
  F.tage(1)
  c = W.neu("Cora", "Klee", { db = db }); c.login(); F.mods(c)
  for _ = 1, 3 do W.run(3 * 3600); F.tage(1) end                    -- three days, all three online for hours
  soll("Vorbedingung: Cora hoerte in den Tagen Antons 'Gold ist da'", (c.B.Counters()["recv.R"] or 0) >= 1)
  soll("Cora erfaehrt die bestaetigte Auszahlung", c.B.Confirmed(KEY, "Anton Wurst", t) == "Berta Senf" and F.zahl(c, "REALM_CLAIM_SETTLED") == 1,
    "recv.Q " .. tostring(c.B.Counters()["recv.Q"]))
  soll("Coras Ehrentafel zeigt den belegten Fang wie die der anderen", #c.Ho.List("all") == #a.Ho.List("all") and #a.Ho.List("all") == 1,
    #c.Ho.List("all") .. " / " .. #a.Ho.List("all"))
end)
F.fertig()
