-- Most Wanted, core: shared head of the tests test_kern200_*.lua and of the simulation (tests/sim200). All names are
-- made up. local K = require("_kern200")
local M = require("mock_wow")
local K = { M = M, DAY = 86400 }
K.test, K.eq, K.ok, K.no = M.test, M.eq, M.ok, M.no

K.FILES = {}
for _, f in ipairs(M.FILES) do K.FILES[#K.FILES + 1] = f end
K.FILES[#K.FILES + 1] = "Realm.lua"

-- a client; opts.off = true: the realm part stays as shipped; opts.db: saved data
function K.load(opts)
  opts = opts or {}
  local ns = M.Load({ files = opts.files or K.FILES, dir = opts.dir, db = opts.db, before = function()
    M.epoch = 1700000000
    if opts.before then opts.before() end
  end })
  K.ns, K.R = ns, ns.Realm
  if ns.Realm then
    for _, ev in ipairs({ "REALM_STATE", "REALM_LIST_CHANGED", "REALM_TIER", "REALM_OWN_DEED" }) do
      ns:On(ev, function(...) M.fired[#M.fired + 1] = { ev, ... } end)
    end
    if not opts.off then ns.Realm.SetBeta(true); ns.Realm.SetJoin(true) end
  end
  return ns, ns.Realm
end

function K.now() return time() end
-- a time today that is far from the change of the day (12 hours into the list's day)
function K.noon(back) return (K.R.DayOf(time()) - (back or 0)) * 86400 + K.R.C.DAY_SHIFT + 43200 end
function K.toNoon() M.Advance(K.noon(-1) - time()) end

-- "Aaa", "Aab", ...: names of letters only
function K.word(i)
  local s = ""
  for _ = 1, 4 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end
function K.victim(i) return "V" .. K.word(i) .. " Opfer" end

function K.deed(over)
  local d = { name = "Grimm Zorn", class = "ROGUE", level = 60, guild = "Nacht", guid = "Player-93-0000BBBB", t = time() - 60,
    map = 1434, vl = 40, vg = "Morgen", vk = 9, fe = 0, cr = 0, rp = 0 }
  for k, v in pairs(over or {}) do d[k] = v end
  return d
end
-- one statement by a sender; over: fields of the deed, meta: of meta
function K.hear(sender, over, meta)
  local m = { level = 60 }
  for k, v in pairs(meta or {}) do m[k] = v end
  return K.R.Hear(sender, K.deed(over), m)
end
-- n victims from g guilds on d days against `name`; first = number of the first victim
function K.gank(name, n, g, d, first, over)
  for i = 1, n do
    local o = { name = name, vg = "Gilde " .. K.word((i - 1) % g), t = time() - 60 - ((i - 1) % d) * 86400 }
    for k, v in pairs(over or {}) do o[k] = v end
    local ok, why = K.hear(K.victim((first or 0) + i), o)
    if not ok then error("not heard: " .. tostring(why), 2) end
  end
end
function K.key(name) return (name:gsub(" ", "-")) end
function K.size(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end

-- the killing blow of an enemy player on me: recap, death, the evaluation of the death
local recapID = 0
function K.die(o)
  o = o or {}
  local e = { name = "Grimm", surname = "Zorn", guid = "Player-93-0000BBBB", level = 60, guild = "Nacht", faction = "Alliance" }
  for k, v in pairs(o) do if v == "none" then e[k] = nil else e[k] = v end end
  M.AddEnemy("target", e)
  M.FireEvent("PLAYER_TARGET_CHANGED")
  recapID = recapID + 1
  local ev = o.events or { { sourceGUID = e.guid, sourceName = e.name .. (e.surname and " " .. e.surname or ""), amount = 100 + recapID,
    overkill = 5, timestamp = time() } }
  M.recap = not o.norecap and { id = recapID, events = ev } or nil
  M.FireEvent("PLAYER_DEAD")
  M.Advance(10)
end
return K
