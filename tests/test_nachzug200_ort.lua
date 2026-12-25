-- Most Wanted: one place for the figures of the realm part (Realm.C), one clock (Realm.Now).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local ROOT = (arg[0]:match("^(.*)/") or ".") .. "/../DeathNote/"
local function source(f) local h = assert(io.open(ROOT .. f)); local s = h:read("*a"); h:close(); return s end
local FILES = {}
for _, f in ipairs(K.FILES) do FILES[#FILES + 1] = f end
for _, f in ipairs({ "RealmNet.lua", "RealmBounty.lua", "RealmHonor.lua" }) do FILES[#FILES + 1] = f end

test("the figures of the bounty and of the board stand in Realm.C", function()
  local ns, R = K.load({ files = FILES, off = true })
  ok(R.C.BOUNTY and ns.RealmBounty.C == R.C.BOUNTY, "bounty"); ok(R.C.HONOR and ns.RealmHonor.C == R.C.HONOR, "board")
  eq(R.C.BOUNTY.UNPAID_DAYS, 7); eq(R.C.BOUNTY.WORD_GAP, 86400); eq(R.C.HONOR.SAME, 120); eq(R.C.HONOR.POINTS[2], 2)
  for _, f in ipairs({ "RealmBounty.lua", "RealmHonor.lua" }) do no(source(f):find("\nlocal C = {", 1, true), f .. " has a table of its own") end
end)

M.done("test_nachzug200_ort")
