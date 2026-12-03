-- ja24: a claim on half a name ("Taeter", fixer E2) that the poster accepted BEFORE her book learned the surname stays
-- on the half key. When her bounty has moved to "Taeter-Lamm" (she saw him, or heard a colleague's B on the full name),
-- "paid" finds no bounty on the old key: nothing is taken back, the sheet does not say so (WouldTake false), the paid
-- bounty stays posted for everybody, and the next kill brings new claims on it (a colleague's, and a second one of the
-- first killer): the poster is asked to pay the same bounty again.
-- usage: luajit ja24_bezahlt_bleibt_stehen.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("ja24 Anspruch auf dem halben Namen, Kopfgeld zieht um, dann bezahlt: das Kopfgeld ist weg", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); b.login(); c.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  K.toetet(a); W.run(200)
  local x = K.claims(b)[1]
  H.erwartet("Vorbedingung: Berta hat Antons Anspruch (offen)", x ~= nil and x.state == "open")
  b.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(120)        -- Berta's book learns "Taeter Lamm"
  local own = b.env.DeathNoteDB.bounty or {}
  H.erwartet("Vorbedingung: Bertas Kopfgeld liegt jetzt auf dem vollen Namen", own[K.KEY] ~= nil and own[kb] == nil)
  H.erwartet("das Blatt weiss, dass 'bezahlt' das Kopfgeld zuruecknimmt", (b.ns.Claim.WouldTake(x)) == true)
  b.ns.Feud.SetClaim(x, "paid"); W.run(120)
  own = b.env.DeathNoteDB.bounty or {}
  H.erwartet("nach 'bezahlt' steht Bertas Kopfgeld nicht mehr", own[K.KEY] == nil, own[K.KEY] and "steht noch")
  local seen = (a.ns.Guild.Bridge.gctx.bounty or {})[K.KEY]
  H.erwartet("auch bei den Kollegen nicht mehr ausgelobt", seen == nil, seen and "steht noch")
  W.run(3600); K.toetet(c); W.run(200)
  H.erwartet("ein spaeterer Kill bringt keinen neuen Anspruch auf das bezahlte Kopfgeld", #K.earned(c) == 0, #K.earned(c))
  local open = 0
  for _, y in ipairs(K.claims(b)) do if y.state == "open" then open = open + 1 end end
  H.erwartet("Berta hat danach keinen offenen Anspruch", open == 0, open)
end)
H.fertig()
