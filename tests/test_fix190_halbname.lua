-- 1.9.0 fixer (E2, hunt jn03): a bounty on half a name ("Taeter", key "Taeter-<realm>", an entry by hand without surname)
-- can be cashed by guild and friends before the poster's own book has seen the player: at the kill it belongs to the
-- victim "Taeter Lamm" by the rule of the book for such entries (Store.Promote: the same first name, no other player of it
-- the book can tell apart). Two posters on the same half name: one target with the sum, the kill claims both. When any
-- book learns the full name the bounties move there, none twice, none left behind, and a claim made on the half name
-- follows its bounty. The careful side: when the killer's book knows another player of that first name with a surname,
-- it is ambiguous: no claim. A guildmate's own char never makes a claim on himself (the rule of 1.7.0 stays).
-- Names made up. Usage: luajit tests/test_fix190_halbname.lua [project]
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local function count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end; return n end

H.lauf("E2 Kill vor jeder Sichtung der Auslober: beide Kopfgelder auf dem halben Namen werden beansprucht", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); b.login(); c.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  local kc = c.ns.Store.AddManual("Taeter"); c.ns.Guild.SetBounty(kc, 30); W.run(10)
  H.erwartet("ein Ziel im Gildenbuch, Summe 80", count(a.ns.Guild.Bridge.gctx.bounty) == 1)
  K.toetet(a); W.run(200)
  local e = K.earned(a)
  H.erwartet("zwei Ansprueche (Berta und Cora)", #e == 2, #e)
  local open = 0
  for _, x in ipairs(e) do if x.state == "open" then open = open + 1 end end
  H.erwartet("beide Auslober nehmen den Anspruch an (offen)", open == 2, open)
  H.erwartet("Berta hat den Anspruch", #K.claims(b) == 1, #K.claims(b))
end)

H.lauf("E2 mehrdeutig: kennt das Buch des Schuetzen einen zweiten Taeter mit Nachnamen, kein Anspruch", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  a.login(); b.login(); W.run(90)
  a.ns.Store.AddManual("Taeter", "Fuchs")   -- another player with the same first name in Anton's book
  local kb = b.ns.Store.AddManual("Taeter"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  K.toetet(a); W.run(200)
  H.erwartet("kein Anspruch bei Mehrdeutigkeit", #K.earned(a) == 0, #K.earned(a))
end)

H.lauf("E2 ein Buch lernt den Namen: sein Kopfgeld zieht um, fremde Buecher benennen nichts um; beide Kopfgelder werden beansprucht", function()
  -- final fix 1.9.0 (G1, hunt ja25): only the own sighting teaches the surname. Berta's book sees him, her bounty moves
  -- to the full key; Cora's entry and bounty stay on the half name (two targets until Cora sees him). The kill claims both.
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); b.login(); c.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter"); b.ns.Guild.SetBounty(kb, 50); W.run(10)
  local kc = c.ns.Store.AddManual("Taeter"); c.ns.Guild.SetBounty(kc, 30); W.run(10)
  b.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(120)   -- Berta's book learns "Taeter Lamm"
  H.erwartet("Bertas Eintrag und Kopfgeld auf dem vollen Namen", b.ns.Store.Get(K.KEY) ~= nil and K.bountyT(b, K.KEY) ~= nil and K.bountyT(b, kb) == nil)
  H.erwartet("Coras Eintrag bleibt ohne Nachnamen (keine fremde Nachricht benennt um)", c.ns.Store.Get(kc) ~= nil and c.ns.Store.Get(K.KEY) == nil)
  H.erwartet("Coras Kopfgeld bleibt auf dem halben Namen", K.bountyT(c, kc) ~= nil and K.bountyT(c, K.KEY) == nil)
  local gb = a.ns.Guild.Bridge.gctx.bounty or {}
  H.erwartet("Anton: zwei Ziele (voller und halber Name), keins doppelt", count(gb) == 2 and gb[K.KEY] ~= nil and gb[kb] ~= nil, count(gb))
  K.toetet(a); W.run(200)
  local e = K.earned(a)
  local full, half = 0, 0
  for _, x in ipairs(e) do if x.key == K.KEY then full = full + 1 elseif x.key == kc then half = half + 1 end end
  H.erwartet("zwei Ansprueche: Berta auf dem vollen, Cora auf dem halben Namen", #e == 2 and full == 1 and half == 1, #e)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(120)   -- now Cora's own book sees him
  H.erwartet("Coras eigene Sichtung: Eintrag und Kopfgeld ziehen um", c.ns.Store.Get(K.KEY) ~= nil and K.bountyT(c, K.KEY) ~= nil and K.bountyT(c, kc) == nil)
end)

H.lauf("G1 Kontrolle: ein fremdes B auf den Gemeinten benennt nicht um, der Alarm kommt bei der eigenen Sichtung", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  a.login(); b.login(); W.run(90)
  local ka = a.ns.Store.AddManual("Taeter"); a.ns.Guild.SetBounty(ka, 20); W.run(10)
  local kf = b.ns.Store.AddManual("Taeter", "Lamm"); b.ns.Guild.SetBounty(kf, 50); W.run(30)
  H.erwartet("Antons Eintrag steht nach Bertas B unveraendert", a.ns.Store.Get(ka) ~= nil and a.ns.Store.Get(K.KEY) == nil)
  H.erwartet("Antons Kopfgeld bleibt auf dem halben Namen", K.bountyT(a, ka) ~= nil and K.bountyT(a, K.KEY) == nil)
  local spotted = {}
  a.ns:On("ENEMY_SPOTTED", function(key) spotted[#spotted + 1] = key end)
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(5)
  H.erwartet("Taeter Lamm geht vorbei: erkannt (Alarm)", spotted[1] == K.KEY, tostring(spotted[1]))
  H.erwartet("jetzt traegt Antons Eintrag den Nachnamen, sein Kopfgeld zieht mit", a.ns.Store.Get(K.KEY) ~= nil and K.bountyT(a, K.KEY) ~= nil and K.bountyT(a, ka) == nil)
end)
H.fertig()
