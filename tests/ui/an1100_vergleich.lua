-- 1.10.0 announce (A2.3): the wanted version changes only how the alarm looks. Over one fixed random run of sightings
-- (own book, guild book, hit list, bounties of others coming and going, the own bounty, a muted case, cooldowns) the
-- alarm of this version rings for exactly the same keys as often as the real code of v1.9.0 (git archive of the tag,
-- not rebuilt). Exit 1 when a count differs. Usage: luajit tests/ui/an1100_vergleich.lua <project copy>. Names made up.
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektkopie>"):gsub("/+$", "")

-- the run itself: written to a file, started once per addon copy (old and new), prints "key count" lines
local RUN = [=[
local DIR = arg[1]
arg[0] = DIR .. "/tests/ui/cu170.lua"
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local W = X.world("deDE")
local ns = W.ns
local seed = 1100
local function rnd(n) seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n + 1 end
local names = { { "Grimm", "Bart" }, { "Kalt", "Herz" }, { "Rot", "Zahn" }, { "Blau", "Stein" }, { "Wild", "Fang" }, { "Ohne", "Buch" } }
local posters = { "Anna", "Bert", "Cora" }
local count, was = {}, {}
local function key(i) return names[i][1] .. "-" .. names[i][2] end
local function look()
  for i = 1, #names do
    local k = key(i)
    local s = ns.Alert.Shows(k)
    if s and not was[k] then count[k] = (count[k] or 0) + 1 end
    was[k] = s
  end
end
for step = 1, 400 do
  local a = rnd(10)
  local i = rnd(#names)
  local n = names[i]
  if a == 1 then W.kill(n[1], n[2])
  elseif a == 2 then W.bounty(key(i), posters[rnd(3)], rnd(5) * 10)
  elseif a == 3 then W.gmsg(W.P.EncodeBounty(key(i), posters[rnd(3)] .. " Wurst", 0, _G.time()), posters[rnd(3)] .. " Wurst-Forever"); W.tick(0.2)
  elseif a == 4 then pcall(ns.Guild.SetBounty, key(i), rnd(2) == 1 and 0 or 30)
  elseif a == 5 then
    W.gmsg(W.P.EncodeHunt({ key = key(i), display = n[1] .. " " .. n[2], class = "ROGUE", level = 40, t = _G.time() - 5,
      by = posters[rnd(3)] .. " Wurst", why = "Grund" }), posters[rnd(3)] .. " Wurst-Forever")
    W.tick(0.2)
  else
    W.AM.units.target = nil
    W.AM.FireEvent("PLAYER_TARGET_CHANGED")
    W.AM.AddEnemy("target", { name = n[1], surname = n[2], guid = "Player-93-" .. n[1] .. n[2], level = 40, class = "ROGUE" })
    W.AM.FireEvent("PLAYER_TARGET_CHANGED")
    W.tick(0.1)
  end
  look()
  W.tick(rnd(3) == 1 and 100 or 15); W.settle()
  look()
end
local ks = {}
for k in pairs(count) do ks[#ks + 1] = k end
table.sort(ks)
for _, k in ipairs(ks) do print(k .. " " .. count[k]) end
print("errors " .. (#W.AM.errors + #W.BM.violations))
]=]

local tmp = os.tmpname()
os.remove(tmp)
assert(os.execute("mkdir -p '" .. tmp .. "/old'") == 0 or true)
local ok = os.execute("git -C '" .. DIR .. "' archive v1.9.0 DeathNote tests | tar -x -C '" .. tmp .. "/old'")
local script = tmp .. "/run.lua"
local f = assert(io.open(script, "w")); f:write(RUN); f:close()
local function run(dir)
  local p = assert(io.popen("cd '" .. dir .. "' && luajit '" .. script .. "' '" .. dir .. "' 2>&1"))
  local out = p:read("*a"); p:close()
  return out
end
local old, new = run(tmp .. "/old"), run(DIR)
os.execute("rm -rf '" .. tmp .. "'")
local function parse(s)
  local t, n = {}, 0
  for k, c in s:gmatch("([%w%-]+) (%d+)\n") do if k ~= "errors" then t[k] = tonumber(c); n = n + 1 end end
  return t, n, tonumber(s:match("errors (%d+)"))
end
local to, no, eo = parse(old)
local tn, nn, en = parse(new)
local bad = 0
local function check(name, cond, info)
  if cond then io.write("  ok   ", name, "\n") else bad = bad + 1; io.write("ROT ", name, info and ("  -> " .. info) or "", "\n") end
end
check("alter Lauf lief (v1.9.0)", no > 0 and eo == 0, old:sub(1, 300))
check("neuer Lauf lief", nn > 0 and en == 0, new:sub(1, 300))
local total = 0
for k, c in pairs(to) do total = total + c; check("Alarme je Schluessel gleich: " .. k, tn[k] == c, ("alt %d, neu %s"):format(c, tostring(tn[k]))) end
for k, c in pairs(tn) do if to[k] == nil then check("kein neuer Alarm: " .. k, false, "neu " .. c) end end
io.write(("an1100 vergleich: %d Alarme alt, %d Schluessel, %d rot\n"):format(total, no, bad))
os.exit(bad == 0 and 0 or 1)
