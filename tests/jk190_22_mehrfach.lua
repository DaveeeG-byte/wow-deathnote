-- jk22: one standing bounty, the same shooter kills the target four times (12 minutes apart, the poster has not
-- settled yet). The shooter's own book has ONE earned record (Claim.lua "covered"), but every V makes a new heard
-- payday at the bystanders: four chat lines, four chronicle lines, four rows "Cashed" (200g for a 50g bounty).
-- usage: luajit jk22_mehrfach.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk22 ein Kopfgeld, vier Kills desselben Schuetzen: Dritte hoeren es einmal", function()
  local W, a, b, c, d = J.vier()
  local heard = {}
  d.ns:On("PAYDAY_HEARD", function(e) heard[#heard + 1] = e end)
  for i = 1, 4 do K.toetet(a); W.run(700) end
  H.erwartet("Anton: ein Eintrag verdient", #K.earned(a) == 1, #K.earned(a))
  H.erwartet("Dora: einmal gehoert", #heard == 1, #heard)
  local rows = d.ns.Payday.History()
  local sum = 0
  for _, r in ipairs(rows) do sum = sum + r.g end
  H.erwartet("Doras Verlauf: eine Zeile, 50g", #rows == 1 and sum == 50, #rows .. " Zeilen, " .. sum .. "g")
end)
H.fertig()
