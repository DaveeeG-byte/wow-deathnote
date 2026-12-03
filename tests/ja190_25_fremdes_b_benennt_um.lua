-- ja25: fixer E2, Bounty.LearnFull: a B of a colleague (or friend) on "Taeter-Fuchs" renames MY entry by hand "Taeter"
-- (no surname yet; I mean Taeter Lamm) to "Taeter Fuchs", although my book never saw that player. My own bounty moves
-- to Taeter Fuchs and is announced to the guild, and when Taeter Lamm passes, the book does not know him any more (no
-- ENEMY_SPOTTED, no alarm). Without that B the same sighting gives the entry its surname and the alarm (control run).
-- A message from outside must not rewrite an entry of the own book.
-- usage: luajit ja25_fremdes_b_benennt_um.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, M, G = J.K, J.H, J.M, J.G
local function lauf(withB)
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  a.login(); b.login(); W.run(90)
  local ka = a.ns.Store.AddManual("Taeter")                 -- Anton means Taeter Lamm
  a.ns.Guild.SetBounty(ka, 20); W.run(10)
  if withB then
    local kf = b.ns.Store.AddManual("Taeter", "Fuchs")      -- Berta posts a bounty on another player of that first name
    b.ns.Guild.SetBounty(kf, 50); W.run(30)
  end
  local spotted = {}
  a.ns:On("ENEMY_SPOTTED", function(key) spotted[#spotted + 1] = key end)
  local before = {}
  for k in pairs(a.ns.Store.All()) do before[#before + 1] = k end
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.run(5)   -- Taeter Lamm passes Anton
  return ka, before, spotted, a
end
H.lauf("ja25 ein fremdes Kopfgeld auf einen Namensvetter benennt den eigenen Hand-Eintrag nicht um", function()
  local ka, before, spotted = lauf(false)
  H.erwartet("Kontrolle ohne fremdes B: der Eintrag steht unveraendert", #before == 1 and before[1] == ka, before[1])
  H.erwartet("Kontrolle ohne fremdes B: Taeter Lamm wird erkannt", spotted[1] == K.KEY, spotted[1])
  local ka2, before2, spotted2, a = lauf(true)
  H.erwartet("nach Bertas B auf Taeter Fuchs steht Antons Eintrag unveraendert", #before2 == 1 and before2[1] == ka2, before2[1])
  H.erwartet("Taeter Lamm wird weiter erkannt (Alarm)", spotted2[1] == K.KEY, tostring(spotted2[1]))
  local own = a.env.DeathNoteDB.bounty or {}
  H.erwartet("Antons Kopfgeld liegt nicht auf Taeter Fuchs", own["Taeter-Fuchs"] == nil)
end)
H.fertig()
