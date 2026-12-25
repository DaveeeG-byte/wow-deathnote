-- Most Wanted, core: simulation of 14 play days with a fixed seed. One client hears everybody. Not part of tests/run.sh
-- (long); start: tests/sim200/run.sh. The short run is tests/test_kern200_sim.lua.
-- Assumptions (nobody has measured them): `coverage` = share of the players with the addon; for one sender there are
-- 1/coverage players of the other side; a normal player kills `normal` players a day, a ganker `ganker` on the half of the
-- days he plays; 30 % of the victims have no guild, guild sizes fall off steeply; each deed is heard again `repeats` times
-- (letters). The numbers are those of luajit without its compiler, not of the game client.
local HERE = arg[0]:match("^(.*)/") or "."
package.path = HERE .. "/?.lua;" .. HERE .. "/../?.lua;" .. package.path
_G.DN_PLAIN_TYPE = true
local K = require("_kern200")
local M = K.M
local S = {}

local function poisson(mean)
  local l, k, p = math.exp(-mean), 0, 1
  repeat k = k + 1; p = p * math.random() until p <= l
  return k - 1
end

-- bytes of a table tree in the Lua 5.1 of the client (64 bit): 56 a table, 16 an array slot, 40 a hash node, powers of 2
local function pow2(n) if n == 0 then return 0 end local p = 1; while p < n do p = p * 2 end return p end
local function weigh(t, strings)
  local n, h, sum = #t, 0, 0
  for k, v in pairs(t) do
    if not (type(k) == "number" and k >= 1 and k <= n) then h = h + 1 end
    for _, x in ipairs({ k, v }) do
      if type(x) == "string" and not strings[x] then strings[x] = true; sum = sum + 25 + #x end
    end
    if type(v) == "table" then sum = sum + weigh(v, strings) end
  end
  return sum + 56 + 16 * pow2(n) + 40 * pow2(h)
end
local function text(v)   -- length of the saved text, as the client writes it (indented, one value per line)
  if type(v) ~= "table" then return #tostring(v) + (type(v) == "string" and 2 or 0) end
  local n = 4
  for k, x in pairs(v) do n = n + (type(k) == "string" and #k + 8 or 10) + text(x) end
  return n
end
S.weigh, S.text = weigh, text

-- the start in pieces: the longest one in ms, their number
function S.start(R, db)
  local clock, top, n = os.clock, 0, 1
  local After = _G.C_Timer.After
  local nextStep
  _G.C_Timer.After = function(_, fn) nextStep = fn end
  local c0 = clock(); R.Init(db); top = clock() - c0
  while nextStep and R.Stats().starting do
    local fn = nextStep
    nextStep = nil
    c0 = clock(); fn(); top = math.max(top, clock() - c0); n = n + 1
  end
  _G.C_Timer.After = After
  return top * 1e3, n
end

function S.run(o)
  local N, days = o.senders, 14
  math.randomseed(o.seed or 200)
  local ns, R = K.load()
  local C, clock, random = R.C, os.clock, math.random
  local start = K.noon(0) - 43200
  local enemies = math.floor(N / o.coverage)
  local gankers = math.floor(enemies * o.share + 0.5)
  local guildOf, nGuilds = {}, math.max(4, math.floor(N / 15))
  for i = 1, N do guildOf[i] = random() < 0.3 and "" or "Gilde " .. K.word(math.floor(nGuilds * random() ^ 2)) end
  -- the deeds: { time heard, victim, killer, time of the deed }
  local ev = {}
  for d = 0, days - 1 do
    local function kills(e, mean)
      for _ = 1, poisson(mean) do
        local v, t = random(N), start + d * 86400 + random(0, 86399)
        ev[#ev + 1] = { t + random(5, 60), v, e, t }
        for _ = 1, o.repeats do ev[#ev + 1] = { t + random(900, 5 * 86400), v, e, t } end
      end
    end
    for e = 1, gankers do if random() < 0.5 then kills(e, o.ganker * o.coverage) end end
    -- the normal players as one sum (each of them is picked at random)
    for _ = 1, poisson(1) >= 0 and math.floor((enemies - gankers) * o.normal * o.coverage + 0.5) or 0 do
      local e, v, t = random(gankers + 1, enemies), random(N), start + d * 86400 + random(0, 86399)
      ev[#ev + 1] = { t + random(5, 60), v, e, t }
      for _ = 1, o.repeats do ev[#ev + 1] = { t + random(900, 5 * 86400), v, e, t } end
    end
  end
  table.sort(ev, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end if a[4] ~= b[4] then return a[4] < b[4] end return a[3] < b[3] end)
  local stop = start + days * 86400
  local deed = { class = "ROGUE", level = 60, guild = "Nacht", map = 1434, fe = 0, cr = 0 }
  local meta = { level = 60 }
  local truth, pair, perDay = {}, {}, {}   -- the same rules without any cap, worked out in the plainest way
  local sum, top, n, over, listTop, lists = 0, 0, 0, 0, 0, 0
  -- luajit keeps all strings in one hash table and doubles it when it is full (1 MB, then 2 MB in one go, 14 to 130 ms).
  -- The simulation's own names and notes fill it, the next string of the core pays. So it gets its full size beforehand.
  if N > 1000 then S.ballast = S.ballast or {}; for i = #S.ballast + 1, 1100000 do S.ballast[i] = "ballast" .. i end end
  -- the collector runs between the measurements only: most of what it walks through is the simulation's own data
  collectgarbage(); collectgarbage("stop")
  local slow = {}
  for i = 1, #ev do
    if i % 20000 == 0 then collectgarbage(); collectgarbage("stop") end
    local e = ev[i]
    if e[1] >= stop then break end
    M.epoch = e[1] - M.now
    local v, x = e[2], e[3]
    deed.name, deed.vg, deed.t = "T" .. K.word(x) .. " Feind", guildOf[v], e[4]
    deed.vl, deed.vk = 60 - (v % 3) * 10, v % 7
    meta.now = e[1]
    local name = K.victim(v)
    local c0 = clock()
    local heard, why = R.Hear(name, deed, meta)
    local dt = clock() - c0
    sum, n, top = sum + dt, n + 1, math.max(top, dt)
    if dt > 0.0001 then over = over + 1 end
    if dt > 0.001 then slow[#slow + 1] = dt end
    if o.check then
      local day = R.DayOf(e[4])
      local pk, dk = v .. ":" .. x .. ":" .. day, v .. ":" .. day
      if not pair[pk] and (perDay[dk] or 0) < C.KILLERS_PER_VICTIM_DAY and e[4] > e[1] - 14 * 86400 then
        pair[pk] = true; perDay[dk] = (perDay[dk] or 0) + 1
        local w = truth[x] or {}
        truth[x] = w
        w[#w + 1] = { v, guildOf[v], day }
        if not heard and o.strict then error("refused: " .. tostring(why)) end
      end
    end
    if i % 500 == 0 then
      c0 = clock(); R.List(); listTop = math.max(listTop, clock() - c0); lists = lists + 1
    end
  end
  M.epoch = stop - M.now
  table.sort(slow, function(a, b) return a > b end)
  local c0 = clock(); R.List(); listTop = math.max(listTop, clock() - c0)
  collectgarbage("restart")
  local out = { senders = N, enemies = enemies, gankers = gankers, heard = n, avg = sum / n * 1e3, top = top * 1e3, over = over, slow = slow,
    list = listTop * 1e3, killers = K.size(_G.DeathNoteDB.realm.killers), counters = R.Counters() }
  out.wanted, out.most = R.Count()
  local function id(key) local s, i = key:match("^T(%a+)%-"), 0; for c in s:gmatch(".") do i = i * 26 + c:lower():byte() - 97 end return i end
  out.right, out.rightTop, out.tiers = 0, 0, {}
  for key in pairs(_G.DeathNoteDB.realm.killers) do
    local tier = R.Tier(key)
    if tier > 0 then
      out.tiers[id(key)] = tier
      if id(key) <= gankers then out.right = out.right + 1 end
    end
  end
  local rows = R.List()
  out.rows = #rows
  for _, r in ipairs(rows) do if id(r.key) <= gankers then out.rightTop = out.rightTop + 1 end end
  if o.check then
    out.truth, out.truthN = {}, 0
    for x, w in pairs(truth) do
      local vs, gs, ds = {}, {}, {}
      for _, q in ipairs(w) do vs[q[1]] = 1; gs[q[2]] = 1; ds[q[3]] = 1 end
      local a, b, c = K.size(vs), K.size(gs), K.size(ds)
      local t = (a >= 10 and b >= 5 and c >= 3) and 2 or (a >= 5 and b >= 3 and c >= 2) and 1 or 0
      if t > 0 then out.truth[x] = t; out.truthN = out.truthN + 1 end
    end
  end
  -- start of the game with this table
  local db = _G.DeathNoteDB
  out.init, out.steps = S.start(R, db)
  c0 = clock(); R.List(); out.first = (clock() - c0) * 1e3
  truth, pair, perDay, ev, rows = nil, nil, nil, nil, nil
  out.bytes51, out.text = weigh(db.realm, {}), text(db.realm)
  collectgarbage(); collectgarbage()
  local full = collectgarbage("count")
  db.realm = nil; R.Init(db, true)
  collectgarbage(); collectgarbage()
  out.kb = full - collectgarbage("count")
  return out
end

-- the fullest table there can be: 500 killers, 20 victims each, 5 deeds each
function S.worst()
  local _, R = K.load()
  K.toNoon()
  for i = 1, 500 do
    for v = 1, 20 do for d = 0, 4 do
      K.hear(K.victim((i * 20 + v) % 9000), { name = "T" .. K.word(i) .. " Feind", vg = "Gilde " .. K.word(v), t = time() - 60 - d * 86400 })
    end end
  end
  local db, clock = _G.DeathNoteDB, os.clock
  local out = { killers = K.size(db.realm.killers), bytes51 = weigh(db.realm, {}), text = text(db.realm) }
  local c0 = clock()
  out.init, out.steps = S.start(R, db)
  c0 = clock(); R.List(); out.first = (clock() - c0) * 1e3
  -- a list again after one new deed, and a new killer in the full store
  K.hear("Neu Hier", { name = "T" .. K.word(5) .. " Feind" })
  c0 = clock(); R.List(); out.again = (clock() - c0) * 1e3
  c0 = clock(); K.hear("Neu Hier", { name = "Ganz Neuer" }); out.evict = (clock() - c0) * 1e3
  collectgarbage(); collectgarbage()
  local full = collectgarbage("count")
  db.realm = nil; R.Init(db, true)
  collectgarbage(); collectgarbage()
  out.kb = full - collectgarbage("count")
  return out
end

return S
