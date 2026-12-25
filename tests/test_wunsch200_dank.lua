-- Most Wanted, board of the avengers: thanks that never went out are not kept as said. Stand-in channel and the real one.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_net200_ehre")
local M, test, eq, ok, no, G = N.M, N.test, N.eq, N.ok, N.no, N.G
local A = "Anton Wurst"

local W, c, t
local function world()
  W = N.world(); c = W.join("Cora", "Klee"); N.toNoon(c); W.wanted("Grimm Zorn"); M.Advance(3600)
  t = time() - 60; ok((N.A(c, A, { t = t }))); ok((N.W(c, "Berta Senf", A, { t = t })))
end
local function thanked() return c.H.Catches(A)[1].thanked end

test("given up later: taken back, told once, and the click works again", function()
  world(); local n = 0
  ok(c.H.Thank(A, G, t, function() n = n + 1 end)); ok(thanked()); M.Advance(10)
  local before = #N.events(c, "REALM_HONOR_CHANGED"); W.tell(false, "stale"); M.Advance(10)
  no(thanked()); eq(#c.H.Thanks("said"), 0); eq(n, 1); eq(#N.events(c, "REALM_HONOR_CHANGED"), before + 1)
  ok(c.H.CanThank(A, G, t)); ok(c.H.Thank(A, G, t)); W.tell(true); ok(thanked()); no((c.H.CanThank(A, G, t)))
end)

test("only what went out is kept over a /reload", function()
  world(); ok(c.H.Thank(A, G, t)); no((c.H.CanThank(A, G, t)), "on its way: no second one")
  c.H.Init(c.env.DeathNoteDB, true); no(thanked()); eq(#c.H.Thanks("said"), 0)
  W.tell(true); no(thanked(), "a word that comes too late changes nothing")
  ok(c.H.Thank(A, G, t)); W.tell(true); c.H.Init(c.env.DeathNoteDB, true); ok(thanked()); eq(#c.H.Thanks("said"), 1)
  for _, x in ipairs(c.env.DeathNoteDB.realm.honor.said) do eq(x.wait, nil) end
end)

test("the real channel: too long held back by a fight, given up, taken back; then it goes out", function()
  local R = require("_kanal200")
  R.FILES[#R.FILES + 1] = "RealmHonor.lua"
  local w, _, a = R.world(1)
  local H, C = a.ns.RealmHonor, a.ns.Realm
  for i = 1, 5 do
    ok((C.Hear("V" .. N.word(i) .. " Opfer", R.deed({ vg = "Gilde " .. N.word(i % 3), t = time() - 60 - (i % 2) * 86400 }), { level = 60 })))
  end
  w.run(3600)
  local at = time() - 60
  ok((H.Hear("A", "Berta Senf", { name = "Grimm Zorn", t = at, map = 1434, class = "MAGE", rank = 0 }, { level = 60 })))
  ok((H.Hear("W", "Dora Kraut", { name = "Grimm Zorn", by = "Berta Senf", t = at, map = 1434 }, { level = 60 })))
  M.inCombat = true; a.combat = true
  ok(H.Thank("Berta Senf", G, at)); w.run(3700); ok(H.Catches("Berta Senf")[1].thanked)
  M.inCombat = false; a.combat = false; a.fire("PLAYER_REGEN_ENABLED"); w.run(10)
  no(H.Catches("Berta Senf")[1].thanked); eq(R.count(a, "sent.T"), 0)
  ok(H.Thank("Berta Senf", G, at)); w.run(60); ok(H.Catches("Berta Senf")[1].thanked); eq(R.count(a, "sent.T"), 1)
  eq(a.env.DeathNoteDB.realm.honor.said[1].wait, nil)
end)

M.done("test_wunsch200_dank")
