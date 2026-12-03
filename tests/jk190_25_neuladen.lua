-- jk25: switch "announce cashed bounties in guild chat" on. The line waits 4 s (Payday.SAY_DELAY) or for the end of
-- the fight only in memory (planned / waiting). A reload or logout in that time loses it for good: nothing is sent
-- after the login although the earned record is there and nothing was said.
-- usage: luajit jk25_neuladen.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk25 Neuladen in der Wartezeit: die Ansage kommt nach dem Login nach (genau einmal)", function()
  local W, a = J.vier(); J.chat(a); a.ns.Store.Setting("guild.bountyChat", true)
  K.toetet(a); W.run(1)
  local a2 = K.weg(W, a, { fullSender = true, files = J.FILES }); J.chat(a2); a2.login(); W.run(60)
  H.erwartet("Eintrag verdient ist da", #K.earned(a2) == 1)
  H.erwartet("eine Zeile im Gildenchat", #a2.said == 1, #a2.said)
end)
H.fertig()
