-- Jagd Kopfgeld jk47: der Beteiligte liest den Namen des Schuetzen beim Beleg (0,4 bis 1 s nach dem Todesstoss) ueber
-- das Einheiten-Token, das Ledger beim Todesstoss kannte (roster[guid], z. B. "party1"), ohne zu pruefen, ob dort noch
-- dieselbe GUID steht (Payday.lua shooterName; Ledger selbst prueft das mit stillThere). Wechselt die Gruppe in dieser
-- Zeit die Plaetze, nennt die Meldung "mit erlegt" einen falschen Schuetzen, W traegt ihn hinaus, und der echte
-- Schuetze erfaehrt nie, wer dabei war. Namen erfunden.
-- Aufruf: luajit jk47_schuetzenname.lua <projektpfad>      Exit 1 solange der Fehler besteht.
local DIR = assert(arg[1], "Projektpfad fehlt"):gsub("/+$", "")
package.path = DIR .. "/tests/?.lua;" .. package.path
arg[0] = DIR .. "/tests/jk47.lua"
local K = require("_cl170")
local M, G = K.M, K.G
local KEY = K.KEY
local bad = 0
local function check(name, cond, info)
  if not cond then bad = bad + 1; io.write("ROT ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end
local W = K.welt()
local a = W.client("Anton", "Wurst", G, { fullSender = true })
local b = W.client("Berta", "Senf", G, { fullSender = true })
local c = W.client("Cora", "Klee", G, { fullSender = true })
local e = W.client("Emil", "Eiche", G, { fullSender = true })
a.login(); b.login(); c.login(); e.login(); W.run(90)
b.ns.Guild.SetBounty(KEY, 50); W.run(10)
local function unit(x, n, s)
  return { exists = true, isPlayer = true, name = n, surname = s, guid = x.env.UnitGUID("player"), faction = "Horde", level = 40 }
end
M.units.party1 = unit(a, "Anton", "Wurst")
local with = {}
c.ns:On("PAYDAY_WITH", function(x) with[#with + 1] = x end)
K.toetet(a)
c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
c.fire("PARTY_KILL", a.env.UnitGUID("player"), K.GUID)
-- zwischen Todesstoss und Beleg wechselt die Gruppe die Plaetze: Emil steht jetzt auf party1, Anton auf party2
M.units.party2 = M.units.party1
M.units.party1 = unit(e, "Emil", "Eiche")
c.fire("GROUP_ROSTER_UPDATE")
M.Advance(0.4)
c.fire("PLAYER_PVP_KILLS_CHANGED")
W.run(10)
M.units.party1, M.units.party2 = nil, nil
check("Cora: eine Meldung mit erlegt", #with == 1, #with)
check("sie nennt den echten Schuetzen (Anton Wurst)", with[1] and with[1].by == "Anton Wurst", with[1] and with[1].by)
local t = (K.earned(a)[1] or {}).t
local h = t and a.ns.Payday.Helpers(KEY, "Anton Wurst", t) or {}
check("Anton (Schuetze) kennt Cora als Beteiligte", h[1] == "Cora Klee", h[1])
check("kein Fehler", #M.errors == 0, M.errors[1])
io.write(("jk47_schuetzenname: %d rot\n"):format(bad))
os.exit(bad == 0 and 0 or 1)
