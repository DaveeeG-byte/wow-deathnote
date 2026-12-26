-- After-hunt b, 3 (on the fix of hunt "fehler" 3): an honestly reported wanted player seldom shows his guild.
-- Realm.lua guildOfKiller: the guild is shown only when C.T1.victims (5) victims of C.T1.guilds (3) guilds name it AND
-- more than half of all victims do; a victim who did not see the guild ("" in his statement) counts against it. With
-- five victims (the moment somebody becomes wanted) all five must have seen it: one who was killed from stealth and
-- never had the killer as a unit is enough for an empty line. No liar is involved here.
-- (Since after-hunt d 01 five victims of three guilds must name it again, so the second case has a sixth victim: what is
-- proved here is that who did not see the guild does not count against it.)
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local KEY = "Grimm-Zorn"

local function victims(R, n, knows)
  for i = 1, n do
    local good, why = R.Hear("V" .. string.char(96 + i) .. " Opfer", { name = "Grimm Zorn", class = "ROGUE", level = 60,
      guild = i <= knows and "Nacht" or "", t = time() - 60 - (i % 3) * F.DAY, map = 1434, vl = 40,
      vg = "Gilde " .. string.char(97 + i % 5), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 })
    if not good then error(tostring(why), 2) end
  end
  local row = R.Get(KEY)
  print(("  %d victims, %d of them saw the guild: tier %s, guild shown: '%s'"):format(n, knows, tostring(row and row.tier), tostring(row and row.guild)))
  return row and row.guild
end

test("control: five victims, all saw the guild", function() local W, X, a = F.world(1); eq(victims(a.ns.Realm, 5, 5), "Nacht") end)
test("six victims, five saw the guild, nobody names another", function() local W, X, a = F.world(1); eq(victims(a.ns.Realm, 6, 5), "Nacht") end)
test("ten victims, five saw the guild, nobody names another", function() local W, X, a = F.world(1); eq(victims(a.ns.Realm, 10, 5), "Nacht") end)

M.done("nach_b_03_gilde_fehlt")
