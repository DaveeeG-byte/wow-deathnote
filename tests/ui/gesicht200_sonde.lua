-- 2.0.0 face: /dn probe faces: the proof of the race sheet, the race atlases, GetPlayerInfoByGUID for players of the book
-- and for strangers, asked twice; saved in DeathNoteDB.probe.faces and kept by a plain /dn probe. No name, no GUID in it.
-- Usage: luajit tests/ui/gesicht200_sonde.lua <project>
local H = dofile((arg[0]:match("^(.*)/") or ".") .. "/_gesicht200.lua")
local check, J = H.check, H.J
local W = H.world("notebook")
local ns, AM = W.ns, W.AM
W.kill("Olaf", "Offen", 1, { race = "Orc", sex = 2 })
local asked, late = {}, false
local real, realU = _G.GetPlayerInfoByGUID, _G.UnitGUID
_G.UnitGUID = function(u) if u == "player" then return "Player-93-0000FFFF" end return realU(u) end
_G.GetPlayerInfoByGUID = function(g)
  asked[#asked + 1] = g
  if g:find("Olaf") then return "Schurke", "ROGUE", "Orc", "Orc", 2, "Olaf", "" end
  if g == "Player-93-00010000" then return AM.Secret and AM.Secret("x") or nil, AM.Secret and AM.Secret("x") or nil end
  if late then return "Magier", "MAGE", "Mensch", "Human", 3, "Geheimname", "" end
  return nil
end
H.client(W, { sheet = true, atlas = { ["raceicon128-human-male"] = true } })
W.slash("probe faces")
local p = _G.DeathNoteDB.probe and _G.DeathNoteDB.probe.faces
check("saved in probe.faces", type(p) == "table")
check("sheet proven, answers kept", p and p.sheet == "set" and p.real.set == true and p.bogus.set == false, p and tostring(p.sheet))
check("atlas names", p and p.atlasApi == true and p.atlas == 1 and p.races.Human2 == "raceicon128-human-male" and p.races.Orc2 == false, p and p.atlas)
check("one of the book, three strangers", p and #p.guid == 4 and p.guid[1].who == "book" and p.guid[4].who == "stranger", p and #p.guid)
check("the ids after mine", asked[2] == "Player-93-00010000" and asked[3] == "Player-93-00010001", asked[2])
check("book: race and sex", p and p.guid[1].first.race == "Orc" and p.guid[1].first.sex == 2 and p.guid[1].first.name == "text")
check("stranger: no answer yet", p and p.guid[3].first.race == "nil" and p.guid[3].first.name == "nil")
check("lines in the chat", W.said("probe faces: sheet set") == 1 and W.said("book 1 of 1, never seen 0 of 3") == 1)
late = true
W.tick(5)
check("asked again: the client has fetched them", p and p.guid[3].again and p.guid[3].again.race == "Human" and p.guid[3].again.sex == 3)
check("second line", W.said("after 4 s") == 1)
local function dump(t, out) for k, v in pairs(t) do if type(v) == "table" then dump(v, out) else out[#out + 1] = tostring(k) .. "=" .. tostring(v) end end return out end
local s = table.concat(dump(p or {}, {}), " ")
check("no name and no GUID in it", not s:find("Geheimname", 1, true) and not s:find("Olaf", 1, true) and not s:find("Player-", 1, true), s)
W.slash("probe")
check("a plain probe keeps it", _G.DeathNoteDB.probe.faces == p and type(_G.DeathNoteDB.probe.apis) == "table")
_G.GetPlayerInfoByGUID, _G.UnitGUID = nil, nil
local ok, err = pcall(ns.Probe.Faces)
check("without the client functions: no error", ok, err)
_G.GetPlayerInfoByGUID, _G.UnitGUID = real, realU
local n, first = W.errors()
check("no errors", n == 0, first)
J.done("gesicht200 sonde")
