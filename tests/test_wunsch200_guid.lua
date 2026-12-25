-- Most Wanted: the GUID of a wanted player in the rows (Realm.List, Realm.Get): two victims name the same one, or the own
-- book knows him.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local test, eq = K.test, K.eq
local G = "Grimm-Zorn"

test("two victims name the same GUID: it stands in the row; one alone or none: no GUID", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2)
  for i = 1, 5 do
    local d = K.deed({ name = "Einer Allein", vg = "Gilde " .. K.word(i % 3), t = time() - 60 - (i % 2) * 86400 })
    d.guid = i == 1 and "Player-93-0000CCCC" or nil
    K.ok(R.Hear(K.victim(10 + i), d, { level = 60 }))
  end
  eq(R.Get(G).guid, "Player-93-0000BBBB"); eq(R.Get("Einer-Allein").guid, nil)
  local seen = {}
  for _, x in ipairs(R.List()) do seen[x.key] = x.guid or "none" end
  eq(seen[G], "Player-93-0000BBBB"); eq(seen["Einer-Allein"], "none")
end)

test("the own book's GUID goes first; one that cannot be one does not", function()
  local ns, R = K.load(); K.toNoon(); K.die({ guid = "Player-93-0000DDDD" })
  K.gank("Grimm Zorn", 5, 3, 2)
  eq(R.Get(G).guid, "Player-93-0000DDDD")
  ns.Store.Get(G).guid = "Creature-0-1"; eq(R.Get(G).guid, "Player-93-0000BBBB")
end)

K.M.done("test_wunsch200_guid")
