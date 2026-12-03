-- jk21: the killing blow of a mate's PET: Ledger's roster maps the pet's GUID to "partypet1", Payday takes the pet's
-- name as the shooter. (a) W names the pet, the hunter's book never lists the helper; (b) the hunter's OWN bounty is
-- not skipped: the helper gets "bounty shared ... from <hunter>" and sends W although nobody can claim.
-- usage: luajit jk21_begleiter.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
local PET = "Pet-0-1-1-1-1-0000000001"
H.lauf("jk21a Begleiter des Schuetzen toetet: W nennt den Besitzer, der Schuetze kennt die Beteiligte", function()
  local W, a, b, c = J.vier()
  a.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  M.units.pet = { exists = true, name = "Wolf", guid = PET }
  a.fire("UNIT_PET", "player")
  a.fire("PARTY_KILL", PET, K.GUID)
  M.units.pet = nil
  M.units.partypet1 = { exists = true, name = "Wolf", guid = PET }
  c.fire("UNIT_PET", "party1")
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", PET, K.GUID)
  M.Advance(0.4); c.fire("PLAYER_PVP_KILLS_CHANGED"); W.run(10)
  local t = (K.earned(a)[1] or {}).t
  H.erwartet("Anton hat den Eintrag verdient (Begleiter zaehlt als eigener Todesstoss)", t ~= nil)
  local w = K.msgs(W, "W", c)[1]
  H.erwartet("W nennt nicht den Begleiter als Schuetzen", not (w and w.text:find("\tWolf$")), w and (w.text:gsub("\t", " | ")))
  local h = t and a.ns.Payday.Helpers(KEY, "Anton Wurst", t) or {}
  H.erwartet("Anton kennt Cora als Beteiligte", h[1] == "Cora Klee", h[1])
  M.units.partypet1 = nil
end)
H.lauf("jk21b eigenes Kopfgeld des Jaegers, sein Begleiter toetet: keine Meldung 'mit erlegt', kein W", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true })
  local c = W.client("Cora", "Klee", G, { fullSender = true })
  a.login(); c.login(); W.run(90)
  a.ns.Guild.SetBounty(KEY, 50); W.run(10)
  J.party(a)
  local with = {}
  c.ns:On("PAYDAY_WITH", function(e) with[#with + 1] = e end)
  M.units.partypet1 = { exists = true, name = "Wolf", guid = PET }
  c.fire("UNIT_PET", "party1")
  c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9")
  c.fire("PARTY_KILL", PET, K.GUID)
  M.Advance(0.4); c.fire("PLAYER_PVP_KILLS_CHANGED"); W.run(10)
  H.erwartet("keine Meldung (der Auslober hat selbst getoetet)", #with == 0, (with[1] or {}).by)
  H.erwartet("kein W", #K.msgs(W, "W") == 0, #K.msgs(W, "W"))
  M.units.partypet1 = nil
end)
H.fertig()
