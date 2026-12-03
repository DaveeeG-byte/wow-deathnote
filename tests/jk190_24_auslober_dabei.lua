-- jk24: W is only checked for "the sender is the one who took part". The poster herself (who was not in the group,
-- and whose own book would never send it: Pd.Others skips own bounties) can send W for her own bounty and then stands
-- as "took part" in the shooter's notice, in Cashed and in the guild chat line. Also a W for a kill nobody made
-- (invented shooter) is stored (3 per sender per 10 minutes, and again after every reload).
-- usage: luajit jk24_auslober_dabei.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk24 W der Ausloberin auf ihr eigenes Kopfgeld wird nicht als Beteiligte gefuehrt", function()
  local W, a, b, c, d = J.vier()
  K.toetet(a); W.run(10)
  local t = (K.earned(a)[1] or {}).t
  local P = a.ns.Guild.Proto
  for _, x in ipairs(W.clients) do
    x.fire("CHAT_MSG_ADDON", "DeathNote", P.EncodeWith(KEY, "Berta Senf", t, "Anton Wurst"), "GUILD", "Berta Senf-Forever")
  end
  W.run(2)
  local h = a.ns.Payday.Helpers(KEY, "Anton Wurst", t)
  H.erwartet("Anton: Berta (Ausloberin) steht nicht unter 'Dabei'", #h == 0, h[1])
  local hd = d.ns.Payday.Helpers(KEY, "Anton Wurst", t)
  H.erwartet("Dora: ebenso", #hd == 0, hd[1])
end)
H.fertig()
