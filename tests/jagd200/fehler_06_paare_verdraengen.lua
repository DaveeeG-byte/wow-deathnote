-- Hunt 200 "fehler" 6: twelve characters freeze the list: no new killer can gather his victims any more.
-- Realm.lua evict(): the killers with the fewest independent victims go first, and only among those with ONE victim the
-- ones of a loud victim go before others. Invented killers that TWO characters name (two guilds, two victims) rank
-- above every real killer who has one victim so far. Six pairs of characters (each names 6 killers a day over the 14
-- days a statement may lie back: 84) fill the 500 places. From then on every real killer starts with one victim, is the
-- weakest in the store and goes as soon as 20 other new names were heard, before his second victim speaks.
-- bericht-kern.md says "gedaempft ... Echtes bleibt"; that holds only against single liars.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok
local function word(i) local s = "" for _ = 1, 3 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end return s end

local function deed(name, t, vg)
  return { name = name, class = "ROGUE", level = 60, guild = "Nacht", t = t, map = 1434, vl = 40, vg = vg, vk = 9, fe = 0, cr = 0, rp = 0 }
end

-- five victims of three guilds on two days name Grimm; between two of them the client hears 25 other new killers once
local function grimm(R)
  local other = 0
  for i = 1, 5 do
    local good, why = R.Hear("Opfer" .. word(i) .. " Echt", deed("Grimm Zorn", time() - 100 - (i % 2) * F.DAY, "Gilde " .. word(i % 3)), { level = 60 })
    if not good then error(tostring(why)) end
    for _ = 1, 25 do
      other = other + 1
      R.Hear("Zeuge" .. word(other) .. " Echt", deed("Fremd" .. word(other) .. " Taeter", time() - 200, "Dorf"), { level = 60 })
    end
  end
  return R.Tier("Grimm-Zorn")
end

test("control: without the liars Grimm is wanted", function()
  local W, X, a = F.world(1)
  eq(grimm(a.ns.Realm), 1)
end)

test("with 500 invented killers of six pairs of liars Grimm is wanted all the same", function()
  local W, X, a = F.world(1)
  local R = a.ns.Realm
  local n = 0
  for pair = 1, 6 do
    for day = 0, 13 do
      for i = 1, 6 do
        n = n + 1
        if n <= 500 then
          for half = 1, 2 do
            local good, why = R.Hear("Luegner" .. word(pair * 2 + half) .. " Falsch", deed("Erfunden" .. word(n) .. " Niemand",
              time() - 300 - day * F.DAY, "Bande " .. word(half)), { level = 60 })
            if not good then error(tostring(why) .. " " .. n) end
          end
        end
      end
    end
  end
  eq(F.N.M and #a.ns.Realm.List(), 0, "none of the invented ones is on the list")
  local tier = grimm(R)
  local kept = 0
  for key in pairs(a.env.DeathNoteDB.realm.killers) do if key:find("^Erfunden") then kept = kept + 1 end end
  print(("  invented killers still in the store: %d of 500, Grimm's tier: %d, his victims in the store: %s"):format(kept, tier,
    tostring(a.env.DeathNoteDB.realm.killers["Grimm-Zorn"] and F.N.M and (function() local c = 0 for _ in pairs(a.env.DeathNoteDB.realm.killers["Grimm-Zorn"].victims) do c = c + 1 end return c end)())))
  eq(tier, 1, "five victims, three guilds, two days: wanted")
end)

-- the same with four characters per invented killer (24 characters): they rank above a real WANTED player (five victims,
-- three guilds) and push him out of the store and off the list, without ever standing on the list themselves
test("a player who is wanted stays wanted when 500 invented killers of 24 liars come in", function()
  local W, X, a = F.world(1)
  local R = a.ns.Realm
  for i = 1, 5 do
    R.Hear("Opfer" .. word(i) .. " Echt", deed("Grimm Zorn", time() - 100 - (i % 2) * F.DAY, "Gilde " .. word(i % 3)), { level = 60 })
  end
  eq(R.Tier("Grimm-Zorn"), 1)
  local n = 0
  for group = 1, 6 do
    for day = 0, 13 do
      for i = 1, 6 do
        n = n + 1
        for q = 1, 4 do
          R.Hear("Luegner" .. word(group * 4 + q) .. " Falsch", deed("Erfunden" .. word(n) .. " Niemand", time() - 300 - day * F.DAY,
            "Bande " .. word(q)), { level = 60 })
        end
      end
    end
  end
  local listed = 0
  for _, r in ipairs(R.List()) do if r.key:find("^Erfunden") then listed = listed + 1 end end
  print(("  Grimm's tier after the flood: %d, invented names on the list: %d"):format(R.Tier("Grimm-Zorn"), listed))
  eq(R.Tier("Grimm-Zorn"), 1, "he is still wanted")
end)

M.done("fehler_06_paare_verdraengen")
