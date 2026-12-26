-- Hunt 200 funktion 01 (mittel): a guild bounty AND a bounty in reach on the same target, same poster, same shooter.
-- One letter of 50g: the poster's book books it on the guild debt of 30g (Debt.Book: oldest first, the guild claim
-- stands first) and keeps the reach debt of 50g open; the shooter's book books the same 50g on the reach record
-- (RealmBounty.Incoming) and takes the guild record as paid by the receipt P. Both books disagree, the shooter's shows
-- 80g as received for 50g, and his client tells everybody in reach "the gold came" (R).
-- luajit tests/jagd200/funktion_01_zwei_kassen.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, D, KEY, G = F.soll, F.D, F.KEY, F.G
F.lauf("ein Brief, zwei Schulden", function()
  local W, X, a, b = F.runde(3, { { guild = G }, { guild = G }, {}, wait = 90 })
  soll("Vorbedingung: beide Kopfgelder haengen", b.B.Post(KEY, 50) == true)
  b.ns.Guild.SetBounty(KEY, 30); W.run(20)
  F.toetet(a); W.run(70)
  local list, sum = b.De.Owed()
  soll("Vorbedingung: Berta schuldet Anton 30g (Gilde) und 50g (Reichweite)", #list == 2 and sum == 80, sum)
  F.brief(b, a, 50); W.run(20)      -- one letter with 50 gold
  F.nimmt(a); W.run(60)
  local gPaid, rPaid = D.claims(b)[1].state == "paid", b.B.Claims()[1].state == "paid"
  local gGot, rGot = D.earned(a)[1].state == "paid", a.B.Earned()[1].state == "paid"
  local got = (gGot and 30 or 0) + (rGot and 50 or 0)
  soll("Antons Buch nennt nicht mehr Gold als erhalten, als ankam (50g)", got <= 50, got .. "g")
  soll("beide Buecher meinen dieselbe Schuld: Gilde", gPaid == gGot, tostring(gPaid) .. " / " .. tostring(gGot))
  soll("beide Buecher meinen dieselbe Schuld: Reichweite", rPaid == rGot, tostring(rPaid) .. " / " .. tostring(rGot))
  local r = 0
  for _, m in ipairs(X.sent) do if m.sender == a and m.text:match("^%dR") then r = r + 1 end end
  soll("kein 'Gold ist da' (R) an alle fuer eine Schuld, die bei Berta noch offen ist", not (r > 0 and not rPaid), r)
end)
F.fertig()
