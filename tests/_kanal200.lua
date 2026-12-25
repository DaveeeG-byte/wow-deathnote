-- Most Wanted, channel: shared head of the tests test_kanal200_*.lua. Several clients on the channel model of
-- mock_wow.lua. All names are made up. local N = require("_kanal200")
local M = require("mock_wow")
local N = { M = M, DAY = 86400 }
N.test, N.eq, N.ok, N.no = M.test, M.eq, M.ok, M.no
N.ROOM = "RevengeBookWanted1"
N.ROOM2 = "RevengeBookWanted2"

N.FILES = {}
local have = {}
for _, f in ipairs(M.FILES) do N.FILES[#N.FILES + 1] = f; have[f] = true end
for _, f in ipairs({ "Realm.lua", "RealmNet.lua" }) do if not have[f] then N.FILES[#N.FILES + 1] = f end end

local NAMES = { { "Anton", "Wurst", "Metzger" }, { "Berta", "Senf", "Wurstbude" }, { "Curt", "Brot" }, { "Dora", "Kraut", "Kantine" },
  { "Emil", "Gurke", "Garten" } }

function N.on(c) c.ns.Realm.SetBeta(true); c.ns.Realm.SetJoin(true) end
-- n clients, logged in; opts.off: the realm part stays as shipped; opts.wait: seconds afterwards (default 20: all are in
-- the channel); opts.attach[i], opts.db[i]; opts.before(X, clients) before the login
function N.world(n, opts)
  opts = opts or {}
  math.randomseed(200)
  M.Reset()
  M.epoch = 1700000000
  local W = M.NewWorld()
  local X = M.NewChannels(W)
  local cs = {}
  for i = 1, n do
    local x = NAMES[i]
    cs[i] = W.client(x[1], x[2], x[3], { fullSender = true, files = N.FILES, db = opts.db and opts.db[i] })
    X.attach(cs[i], opts.attach and opts.attach[i])
  end
  if opts.before then opts.before(X, cs) end
  for i = 1, n do cs[i].login() end
  if not opts.off then for i = 1, n do N.on(cs[i]) end end
  W.run(opts.wait or 20)
  return W, X, cs[1], cs[2], cs[3], cs[4], cs[5]
end
function N.net(c) return c.ns.RealmNet end
function N.count(c, k) return c.ns.RealmNet.Counters()[k] or 0 end
function N.state(c) return c.ns.RealmNet.State() end

-- a test kind: strings in, strings out; c.got = what came in: { sender, tbl, meta }
function N.kind(c, kind, over)
  c.got = c.got or {}
  local spec = { encode = function(t) return t end, decode = function(f) return f end,
    handle = function(s, t, m) c.got[#c.got + 1] = { s, t, m } end }
  for k, v in pairs(over or {}) do spec[k] = v end
  return c.ns.RealmNet.Register(kind, spec)
end
-- calls of a client with our prefix (accepted ones: ok = true)
function N.calls(X, c, ok, from)
  local out = {}
  for i = (from or 0) + 1, #X.calls do
    local x = X.calls[i]
    if x.c == c and x.prefix == "RevengeBookNet" and (not ok or x.code == 0) then out[#out + 1] = x end
  end
  return out
end
-- the most messages within any `span` seconds
function N.most(list, span)
  local best = 0
  for i = 1, #list do
    local n = 0
    for j = i, #list do if list[j].at - list[i].at < span then n = n + 1 end end
    if n > best then best = n end
  end
  return best
end
-- a raw message in the event of a client, as if it came over the channel
function N.raw(c, text, sender, way, room)
  c.fire("CHAT_MSG_ADDON", "RevengeBookNet", text, way or "CHANNEL", sender, "", 0, 3, room or N.ROOM, 0)
end
function N.deed(over)
  local d = { key = "Grimm-Zorn", name = "Grimm Zorn", class = "ROGUE", level = 60, guild = "Nacht", guid = "Player-93-0000BBBB",
    t = time() - 60, map = 1434, vl = 40, vg = "Morgen", vk = 9, fe = 0, cr = 0, rp = 0 }
  for k, v in pairs(over or {}) do d[k] = v end
  return d
end
-- n own statements in the saved table of a client, one per killer, spread over the last days
function N.fill(c, n)
  local r = c.env.DeathNoteDB.realm
  for i = 1, n do
    local a, b = string.char(97 + i % 26), string.char(97 + math.floor(i / 26))
    local name = "Grimm Zorn" .. a .. b
    local key = name:gsub(" ", "-")
    r.own[key] = { N.deed({ key = key, name = name, t = time() - 3600 - math.floor((i - 1) / 6) * 43200 }) }
    r.own[key][1].me = c.name .. "-" .. c.surname
  end
end
-- c is killed by an enemy player: recap, death, evaluation (10 s pass)
local recapID = 0
function N.die(W, c, o)
  local e = { name = "Grimm", surname = "Zorn", guid = "Player-93-0000BBBB", level = 60, guild = "Nacht", faction = "Alliance" }
  for k, v in pairs(o or {}) do e[k] = v end
  M.AddEnemy("target", e)
  c.fire("PLAYER_TARGET_CHANGED")
  recapID = recapID + 1
  M.recap = { id = recapID, events = { { sourceGUID = e.guid, sourceName = e.name .. " " .. e.surname, amount = 100 + recapID,
    overkill = 5, timestamp = time() } } }
  c.fire("PLAYER_DEAD")
  W.run(10)
  M.units.target, M.recap = nil, nil
end
return N
