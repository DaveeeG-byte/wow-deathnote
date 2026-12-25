-- Most Wanted: the filter "my zone" counts the deeds in caves and parts of a zone to the zone. All map numbers but the
-- tests' own 1434 are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq = K.M, K.test, K.eq

-- 1434 the zone, 20 a cave in it, 21 a part of that cave, 30 another zone on the same continent 9
local MAPS = { [9] = { mapType = 2, parentMapID = 1 }, [1434] = { mapType = 3, parentMapID = 9 }, [30] = { mapType = 3, parentMapID = 9 },
  [20] = { mapType = 5, parentMapID = 1434 }, [21] = { mapType = 5, parentMapID = 20 }, [31] = { mapType = 5, parentMapID = 30 } }
local function world(info)
  local _, R = K.load()
  _G.C_Map.GetMapInfo = info
  K.toNoon()
  K.gank("Hohl Zorn", 5, 3, 2, 0, { map = 21 }); K.gank("Feld Zorn", 5, 3, 2, 10, { map = 1434 }); K.gank("Fern Zorn", 5, 3, 2, 20, { map = 31 })
  return R
end
local function names(R, zone)
  local t = {}
  for _, x in ipairs(R.List({ zone = zone })) do t[#t + 1] = x.name:match("^%S+") end
  table.sort(t)
  return table.concat(t, " ")
end

test("the zone, a cave in it, a part of the cave: the same zone; the neighbour is not", function()
  local R = world(function(id) return MAPS[id] end)
  for _, m in ipairs({ 1434, 20, 21 }) do eq(names(R, m), "Feld Hohl", "standing on " .. m) end
  eq(names(R, 30), "Fern"); eq(names(R, 9), "", "the continent is no zone"); eq(names(R, -1), "", "no zone known")
end)

test("without the client's word: the same map only, as before", function()
  for what, info in pairs({ missing = false, nothing = function() end, error = function() error("x") end,
    secret = function() return M.Secret("map", "table") end }) do
    local R = world(info or nil)
    eq(names(R, 1434), "Feld", what); eq(names(R, 21), "Hohl", what); eq(names(R, 20), "", what); eq(#M.errors, 0)
  end
end)

M.done("test_wunsch200_zone")
