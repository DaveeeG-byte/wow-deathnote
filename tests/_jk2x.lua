-- shared head of jk20..jk29 (hunt "Kopfgeld", wire part). Project path = arg[1]. All names are made up.
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local K = require("_cl170")
local H, M, G = K.H, K.M, K.G
local J = { K = K, H = H, M = M, G = G, KEY = K.KEY }
function J.party(shooter)
  M.units.party1 = { exists = true, isPlayer = true, name = shooter.name, surname = shooter.surname,
    guid = shooter.env.UnitGUID("player"), faction = "Horde", level = 40 }
end
function J.dabei(c, shooter)
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", shooter.env.UnitGUID("player"), K.GUID)
  M.Advance(0.4)
  c.fire("PLAYER_PVP_KILLS_CHANGED")
end
function J.payday(c) local d = c.env.DeathNoteDB; return d and d.payday or {} end
function J.chat(c)
  c.said = {}
  c.env.SendChatMessage = function(text, ch) c.said[#c.said + 1] = { text = text, ch = ch } end
end
J.FILES = {}
for _, f in ipairs(M.Files()) do J.FILES[#J.FILES + 1] = f end
J.FILES[#J.FILES + 1] = "Share.lua"
function J.vier(gold)
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, files = J.FILES })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  local d = W.client("Dora", "Dill", G, { fullSender = true })
  a.login(); b.login(); c.login(); d.login(); W.run(90)
  b.ns.Guild.SetBounty(K.KEY, gold or 50); W.run(10)
  J.party(a)
  return W, a, b, c, d
end
return J
