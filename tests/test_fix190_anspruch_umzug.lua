-- 1.9.0 final fix G3 (hunt ja24): a claim and its bounty belong together, also when the bounty moves from half a name
-- ("Taeter", key "Taeter-<realm>") to the full key after the claim came in (the poster's own book learned the surname).
-- (1) The killer's C after the move names the full key (Claim.Retarget): it is the same claim (a repeat), not a second
-- one. That was the origin of the second open claim of the first killer in the hunt. (2) "paid" takes the moved bounty
-- back (the sheet says so before), the killer's record turns paid, and a later kill gives no new claim on it.
-- Names made up. Usage: luajit tests/test_fix190_anspruch_umzug.lua [project]
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local K = require("_cl170")
local H, G = K.H, K.G

H.lauf("G3 Anspruch auf dem halben Namen, Kopfgeld zieht um: ein Anspruch, bezahlt nimmt das Kopfgeld zurueck", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); b.login(); c.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  K.toetet(a); W.run(200)
  H.erwartet("Vorbedingung: Berta hat Antons Anspruch (offen) auf dem halben Namen", #K.claims(b) == 1
    and K.claims(b)[1].state == "open" and K.claims(b)[1].key == kb, #K.claims(b))
  b.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(120)   -- Berta's book learns "Taeter Lamm"
  H.erwartet("Vorbedingung: Bertas Kopfgeld liegt auf dem vollen Namen", K.bountyT(b, K.KEY) ~= nil and K.bountyT(b, kb) == nil)
  H.erwartet("der Anspruch zog mit dem Kopfgeld um", K.claims(b)[1].key == K.KEY, K.claims(b)[1].key)
  -- Anton comes back: his open record goes out again, now on the full key (the bounty moved)
  a = K.weg(W, a); a.login(); W.run(600)
  H.erwartet("Antons C auf dem vollen Namen ist derselbe Anspruch: Berta hat genau einen", #K.claims(b) == 1, #K.claims(b))
  local x = K.claims(b)[1]
  H.erwartet("das Blatt weiss, dass 'bezahlt' das Kopfgeld zuruecknimmt", (b.ns.Claim.WouldTake(x)) == true)
  b.ns.Feud.SetClaim(x, "paid"); W.run(120)
  H.erwartet("nach 'bezahlt' steht Bertas Kopfgeld nicht mehr", K.bountyT(b, K.KEY) == nil and K.bountyT(b, kb) == nil)
  H.erwartet("bei den Kollegen nicht mehr ausgelobt", (c.ns.Guild.Bridge.gctx.bounty or {})[K.KEY] == nil)
  local e = K.earned(a)[1]
  H.erwartet("Antons Eintrag ist bezahlt", e ~= nil and e.state == "paid", e and e.state)
  W.run(3600); K.toetet(c); W.run(200)
  H.erwartet("ein spaeterer Kill bringt keinen Anspruch auf das bezahlte Kopfgeld", #K.earned(c) == 0, #K.earned(c))
  local open = 0
  for _, y in ipairs(K.claims(b)) do if y.state == "open" then open = open + 1 end end
  H.erwartet("Berta hat keinen offenen Anspruch", open == 0, open)
end)

H.lauf("G3 ohne Umzug bleibt alles wie im Bestand (Kontrolle)", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  a.login(); b.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter", "Lamm"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  K.toetet(a); W.run(200)
  local x = K.claims(b)[1]
  H.erwartet("ein Anspruch auf dem vollen Namen", x ~= nil and x.key == K.KEY and #K.claims(b) == 1)
  H.erwartet("'bezahlt' nimmt zurueck", (b.ns.Claim.WouldTake(x)) == true)
  b.ns.Feud.SetClaim(x, "paid"); W.run(120)
  H.erwartet("Kopfgeld weg", K.bountyT(b, K.KEY) == nil)
end)
H.fertig()
