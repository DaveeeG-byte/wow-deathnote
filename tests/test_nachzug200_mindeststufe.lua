-- Most Wanted: a victim below C.MIN_VICTIM_LEVEL says nothing, on receipt and for the own deaths.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

test("on receipt: level 9 is dropped with its own reason and no strike, level 10 counts", function()
  local _, R = K.load(); K.toNoon()
  eq(R.C.MIN_VICTIM_LEVEL, 10)
  for i = 1, 8 do local h, why = K.hear("Aa Bb", { vl = 9, t = time() - i * 60 }, { level = 9 }); no(h); eq(why, "young") end
  eq(R.Counters().young, 8); eq(R.Muted("Aa Bb"), nil); eq(_G.DeathNoteDB.realm.killers[G], nil)
  ok((K.hear("Aa Bb", { vl = 10 }, { level = 10 })), "the same player a level later")
  local h, why = K.hear("Ab Bb", { vl = 9 }, { level = 40 }); no(h); eq(why, "young", "the level at the deed decides")
end)

test("five fresh characters with five guilds put nobody on the list", function()
  local _, R = K.load(); K.toNoon()
  for d = 0, 13 do for i = 1, 5 do K.hear(K.victim(i), { vl = 1 + i, vg = "Gilde " .. K.word(i), t = time() - 60 - d * 86400 }, { level = 1 + i }) end end
  eq(R.Tier(G), 0); eq(next(_G.DeathNoteDB.realm.killers), nil)
end)

test("the own death: nothing is said below the level, nor by a letter", function()
  local _, R = K.load({ before = function() M.units.player.level = 9 end })
  K.die(); eq(#M.Fired("REALM_OWN_DEED"), 0); eq(R.Counters()["own-young"], 1); eq(#R.OwnDeeds(), 0)
  M.units.player.level = 10
  K.die({ name = "Zweiter", guid = "Player-93-0000CCCC" }); eq(#M.Fired("REALM_OWN_DEED"), 1); eq(#R.OwnDeeds(), 1)
  -- a table of before this rule: its statements stay, but are not sent
  _G.DeathNoteDB.realm.own["Zweiter-Zorn"][1].vl = 9
  R.Init(_G.DeathNoteDB, true); eq(#R.OwnDeeds(), 0); ok(_G.DeathNoteDB.realm.own["Zweiter-Zorn"])
end)

M.done("test_nachzug200_mindeststufe")
