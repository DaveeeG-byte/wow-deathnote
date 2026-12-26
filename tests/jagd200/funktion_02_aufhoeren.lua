-- Hunt 200 funktion 02 (mittel): "Nicht mehr mitmachen" (Realm.SetJoin(false)) with an own bounty that hangs and a claim
-- on it. (a) nothing is taken back: the others keep showing the bounty for up to 7 days, kill for it and claim into
-- the void. (b) the own open debt drops out of the book of debts (RealmBounty.Claims is empty while off, Debt.Owed
-- reads only that), so the poster no longer sees that he owes 50g.
-- luajit tests/jagd200/funktion_02_aufhoeren.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, KEY = F.soll, F.KEY
F.lauf("aufhoeren mit haengendem Kopfgeld", function()
  local W, X, a, b, c = F.runde(3)
  soll("Vorbedingung: ausgehaengt", b.B.Post(KEY, 50) == true and b.B.Post(F.KEY2, 20) == false)
  F.wanted(b, F.KEY2); F.wanted(a, F.KEY2); F.wanted(c, F.KEY2); W.run(6)
  soll("Vorbedingung: zweites Kopfgeld", b.B.Post(F.KEY2, 20) == true)
  W.run(15)
  F.toetet(a); W.run(70)
  soll("Vorbedingung: Anspruch offen, steht im Schuldbuch", #b.B.Claims() == 1 and #b.De.Owed() == 1)
  soll("Vorbedingung: die anderen sehen das zweite Kopfgeld", c.B.Has(F.KEY2) and a.B.Has(F.KEY2))
  local n0 = #X.sent
  b.R.SetJoin(false); W.run(120)
  local taken = 0
  for i = n0 + 1, #X.sent do if X.sent[i].sender == b and X.sent[i].text:match("^%db") then taken = taken + 1 end end
  soll("(a) das noch haengende Kopfgeld wird beim Aufhoeren zurueckgenommen (b geht hinaus)", taken >= 1, taken)
  soll("(a) die anderen zeigen es nicht weiter", not c.B.Has(F.KEY2) and not a.B.Has(F.KEY2))
  soll("(b) die offene Schuld von 50g steht weiter im Schuldbuch", #b.De.Owed() == 1, #b.De.Owed())
end)
F.fertig()
