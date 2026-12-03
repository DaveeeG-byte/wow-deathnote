-- jn03: a bounty posted on half a name lies on the placeholder key "Name-<realm>" (fix jk02: the POSTER's own bounty
-- follows when HIS book learns the surname). Two colleagues post on the same half name. (1) Until the poster's own
-- book has seen the target, a kill by a third colleague (whose book knows the full name) cashes nothing. (2) When
-- Berta's book learns the surname her bounty moves, Cora's stays on the placeholder: the list Posted shows two
-- targets for one player, and the kill cashes only Berta's 50g; Cora's 30g cannot be earned until Cora herself sees him.
-- usage: luajit jn03_platzhalter_kollegin.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("jn03 zwei Kolleginnen loben auf den halben Namen aus: der Kill kassiert beide", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); b.login(); c.login(); W.run(90)
  local kb = b.ns.Store.AddManual("Taeter")
  b.ns.Guild.SetBounty(kb, 50); W.run(10)
  local kc = c.ns.Store.AddManual("Taeter")
  c.ns.Guild.SetBounty(kc, 30); W.run(10)
  H.erwartet("Vorbedingung: beide Kopfgelder liegen auf dem Platzhalter", kb == kc and kb ~= "Taeter-Lamm", tostring(kb))
  K.toetet(a); W.run(30)
  H.erwartet("(1) Anton erlegt Taeter Lamm: ein Anspruch entsteht", #K.earned(a) >= 1, #K.earned(a))
  b.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(700)   -- Berta's book learns the surname
  K.toetet(a); W.run(30)
  local n = 0
  for _ in pairs(a.ns.Guild.Bridge.gctx.bounty or {}) do n = n + 1 end
  H.erwartet("(2) Antons Gildenbuch fuehrt ein Ziel, nicht zwei", n == 1, n)
  H.erwartet("(2) der Kill kassiert beide Kopfgelder (Berta und Cora)", #K.earned(a) == 2, #K.earned(a))
end)
H.fertig()
