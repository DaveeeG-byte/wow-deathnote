-- Hunt 200 funktion 08 (mittel): two characters of one account on the two sides. The saved table is account-wide and
-- DeathNoteDB.realm knows no side: RealmNet.lua drops every message of the other side ("else our own people would
-- stand on the list"), but what the Horde character heard is shown to the Alliance character of the same account as
-- HIS list: most wanted players of his own side, the bounties on them, the board of those who hunt his side. He can even
-- post a bounty on a player of his own side, and it goes out. The plan (chapter 14) says: never a list of the own side.
-- luajit tests/jagd200/funktion_08_andere_seite.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, KEY, M = F.soll, F.KEY, F.M
F.lauf("der Zweitcharakter der anderen Seite", function()
  local W, X, a, b, c, d = F.runde(4)                   -- four Horde players; Taeter Lamm (Alliance) is most wanted
  soll("Vorbedingung: Berta haengt 50g aus", b.B.Post(KEY, 50) == true)
  F.toetet(c)
  M.units.party1 = { guid = W.guidOf(c), name = "Cora", surname = "Klee" }
  d.ns:Fire("GROUP_KILL", { name = "Taeter", surname = "Lamm", guid = F.K.GUID }, W.guidOf(c), "party1", time())
  M.units.party1 = nil
  W.run(120)
  soll("Vorbedingung: Anton (Horde) hat Liste, Kopfgeld und Tafel", #a.R.List() == 1 and a.B.Has(KEY) and #a.Ho.List("week") == 1)
  -- the same account, a character of the Alliance (Taeter Lamm's own side)
  local n0 = #X.sent
  local z = F.relog(a, { name = "Alwin", surname = "Licht", attach = { faction = "Alliance" } })
  W.run(60)
  soll("Vorbedingung: der Allianz-Charakter macht mit (ein Schalter fuer das Konto)", z.R.Enabled() and z.env.UnitFactionGroup("player") == "Alliance")
  soll("keine Liste der eigenen Seite", #z.R.List() == 0 and z.R.Tier(KEY) == 0, #z.R.List() .. " Zeile(n), Stufe " .. z.R.Tier(KEY))
  soll("kein Kopfgeld auf einen der eigenen Seite zu sehen", not z.B.Has(KEY))
  soll("keine Tafel derer, die die eigene Seite jagen", #z.Ho.List("week") == 0, #z.Ho.List("week"))
  local can = z.B.CanPost(KEY, 20)
  soll("kein Kopfgeld auf einen der eigenen Seite auszuhaengen", can ~= true)
  if can == true then
    z.B.Post(KEY, 20); W.run(30)
    local out = 0
    for i = n0 + 1, #X.sent do if X.sent[i].sender == z and X.sent[i].text:match("^%dB") then out = out + 1 end end
    soll("und es geht keines hinaus", out == 0, out)
  end
end)
F.fertig()
