-- jk26: the only bounty on the target is a FRIEND's who is not in the guild. The shooter's book still puts a line
-- into the guild chat with the friend's amount (no name). The guild has nothing to do with this bounty; the builder's
-- rule only keeps the friend's name out. A decision for the owner rather than a bug: exit 1 while the line goes out.
-- usage: luajit jk26_freundesgold.lua <project>
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk26 Kopfgeld nur eines Freundes ausserhalb der Gilde: keine Zeile im Gildenchat", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, friends = { "Fritz Frei" }, files = J.FILES })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local f = W.client("Fritz", "Frei", nil, { fullSender = true, friends = { "Anton Wurst" } })
  a.login(); b.login(); f.login(); W.run(90)
  f.ns.Guild.SetBounty(KEY, 70); W.run(10)
  J.chat(a); a.ns.Store.Setting("guild.bountyChat", true)
  K.toetet(a); W.run(10)
  H.erwartet("Eintrag verdient", #K.earned(a) == 1)
  H.erwartet("keine Zeile im Gildenchat", #a.said == 0, a.said[1] and a.said[1].text)
end)
H.fertig()
