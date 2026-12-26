-- after-hunt 200 d 01 (behind the switch): since a952391 a victim that names no guild says nothing against one. A killer
-- without a guild (all five real victims send "") gets any text as his guild from three senders who claim two guilds.
-- Before: five of three guilds and more than half of ALL victims. Run from the project root.
arg[0] = (arg[0]:match("^(.*)/") or ".") .. "/_"
local F = dofile(arg[0]:match("^(.*)/") .. "/_fehler.lua")
local M, test, eq, ok = F.M, F.test, F.eq, F.ok
local function name(R, from, to, guild, vg)
  for i = from, to do
    ok(R.Hear("V" .. string.char(96 + i) .. " Opfer", { name = "Grimm Zorn", class = "ROGUE", level = 60, guild = guild, t = time() - 60 - (i % 3) * F.DAY,
      map = 1434, vl = 40, vg = vg or ("Gilde " .. string.char(97 + i)), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 }))
  end
  return R.Get("Grimm-Zorn") and R.Get("Grimm-Zorn").guild
end
test("three senders of two claimed guilds write no text under a wanted player without a guild", function()
  local W, X, a = F.world(1)
  local R = a.ns.Realm
  name(R, 1, 5, "")
  eq(R.Tier("Grimm-Zorn"), 1, "setup: wanted by five real victims")
  name(R, 6, 7, "Any Text Here", "Erfunden A")
  eq(name(R, 8, 8, "Any Text Here", "Erfunden B"), "")
end)
M.done("nach_d_01_drei_luegner")
