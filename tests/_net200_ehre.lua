-- Most Wanted, board of the avengers: several clients in one Lua state with a stand-in for RealmNet.lua (the form of
-- the channel: Register(kind, spec), Send(kind, tbl, opt), State(), Mute). The stand-in carries a message as text (at
-- most 255 bytes) to every other client that is online, with the sender's name as the server gives it and meta.level.
-- All names are made up. local N = require("_net200_ehre")
local M = require("mock_wow")
local N = { M = M, DAY = 86400, G = "Grimm-Zorn" }
N.test, N.eq, N.ok, N.no = M.test, M.eq, M.ok, M.no

N.FILES = {}
for _, f in ipairs(M.FILES) do N.FILES[#N.FILES + 1] = f end
for _, f in ipairs({ "Realm.lua", "RealmHonor.lua", "API.lua" }) do N.FILES[#N.FILES + 1] = f end

local EVENTS = { "REALM_HONOR_CHANGED", "REALM_HONOR_CATCH", "REALM_THANKS", "AVENGED_HEARD" }

-- a world; W.join(name, surname, opts) -> client c with c.H (RealmHonor), c.R (Realm), c.full, c.key, c.net
-- opts: db, level, off (the realm part stays as shipped), files, nolive (the channel is not up yet)
function N.world()
  M.Reset()
  M.epoch = 1700000000
  M.units = { player = M.units.player }
  local W = M.NewWorld(EVENTS)
  W.guids = true
  W.air, W.said = {}, {}      -- on the way / everything sent: { from, kind, text, to, prio, delay }

  local function net(c, opts)
    local kinds, net = {}, { PREFIX = "RevengeBookNet", state = opts.nolive and "waiting" or "live", muted = {} }
    c.net, net.kinds = net, kinds
    function net.State() return net.state end
    function net.Register(kind, spec) assert(#kind == 1 and not kinds[kind], kind); kinds[kind] = spec end
    function net.Mute(sender, why) net.muted[sender] = why; c.ns.Realm.Mute(sender, why) end
    function net.Counters() return {} end
    function net.Send(kind, tbl, opt)
      if net.refuse then return false, net.refuse end
      local f = assert(kinds[kind], kind).encode(tbl)
      if not f then return false, "encode" end
      for _, x in ipairs(f) do assert(type(x) == "string" and not x:find("[%c|]"), "field") end
      local text = table.concat(f, "\t")
      assert(#text + 8 <= 255, "too long: " .. #text)
      local m = { from = c, kind = kind, text = text, to = opt and opt.to, prio = opt and opt.prio, delay = opt and opt.delay or 0,
        at = M.now + (opt and opt.delay or 0), done = opt and opt.done }
      W.air[#W.air + 1] = m; W.said[#W.said + 1] = m
      return true
    end
    return net
  end

  function W.join(name, surname, opts)
    opts = opts or {}
    local c = W.client(name, surname, opts.guild, { db = opts.db, files = opts.files or N.FILES })
    c.full, c.key, c.level = name .. " " .. surname, name .. "-" .. surname, opts.level or 60
    if opts.time then c.env.time = opts.time end
    c.ns.RealmNet = net(c, opts)
    c.login()
    c.H, c.R = c.ns.RealmHonor, c.ns.Realm
    if not opts.off and c.R then
      c.R.SetBeta(true); c.R.SetJoin(true)
      M.Advance(1)
    end
    return c
  end

  -- hands one message to one client, as the channel does; false when his side does not know the kind
  function W.hand(c, sender, kind, text, level)
    local spec = c.net.kinds[kind]
    if not spec or c.ns.Realm.Muted(sender) then return false end
    local f = {}
    for x in (text .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = x end
    local tbl = spec.decode(f)
    if tbl then spec.handle(sender, tbl, { level = level or 60, live = true }) end
    return true
  end
  -- the word of the channel about what is on its way: it went out, or not (the real one never says it within Send)
  function W.tell(ok, why)
    for _, m in ipairs(W.air) do if m.done then m.done(ok, why); m.done = nil end end
  end
  -- delivers what is due after sec seconds
  function W.pass(sec)
    M.Advance(sec or 200)
    local due, later = {}, {}
    for _, m in ipairs(W.air) do local l = m.at <= M.now and due or later; l[#l + 1] = m end
    W.air = later
    table.sort(due, function(a, b) return a.at < b.at end)
    for _, m in ipairs(due) do
      if m.done then m.done(true); m.done = nil end
      for _, c in ipairs(W.clients) do
        if c ~= m.from and c.online ~= false and (not m.to or m.to == c.full) then
          W.hand(c, m.from.full .. "-Forever", m.kind, m.text, m.from.level)
        end
      end
    end
    M.Advance(10)
    return #due
  end

  -- name becomes wanted (n victims of g guilds on d days; default 5, 3, 2) for all clients or the given one; first = number
  -- of the first victim. A kill counts from then on only: wanted() first, then some time, then the kill.
  function W.wanted(name, n, g, d, only, first)
    for _, c in ipairs(only and { only } or W.clients) do
      -- all in one go, days of before included: only somebody who has not listened lately takes the days as told
      c.env.DeathNoteDB.realm.listened = {}
      for i = 1, n or 5 do
        local ok, why = c.R.Hear("V" .. N.word((first or 0) + i) .. " Opfer", { name = name, class = "ROGUE", level = 60, guild = "Nacht",
          guid = nil, t = time() - 60 - ((i - 1) % (d or 2)) * 86400, map = 1434, vl = 40, vg = "Gilde " .. N.word((i - 1) % (g or 3)),
          vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 })
        if not ok then error("not heard: " .. tostring(why), 2) end
      end
    end
  end

  local plate = 0
  -- an enemy in everybody's sight; returns his GUID
  function W.enemy(name, surname, guid)
    plate = plate + 1
    guid = guid or ("Player-93-" .. ("%08X"):format(plate))
    M.AddEnemy("nameplate" .. plate, { name = name, surname = surname, level = 60, guid = guid })
    for _, c in ipairs(W.clients) do c.fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate) end
    return guid
  end
  -- shooter kills him; the mates in his group see it (their proof comes 0.4 s later)
  function W.kill(shooter, guid, ...)
    local att = shooter.env.UnitGUID("player")
    M.units.party1 = { exists = true, isPlayer = true, name = shooter.name, surname = shooter.surname, guid = att, faction = "Horde", level = 60 }
    for _, c in ipairs({ ... }) do c.fire("GROUP_ROSTER_UPDATE"); c.fire("PARTY_KILL", att, guid) end
    shooter.fire("PARTY_KILL", att, guid)
    M.Advance(0.4)
    for _, c in ipairs({ ... }) do c.fire("PLAYER_PVP_KILLS_CHANGED") end
    M.Advance(5)
    M.units.party1 = nil
  end
  return W
end

-- one statement straight into a client's ear; over: fields
function N.A(c, who, over, meta)
  local d = { name = "Grimm Zorn", t = time() - 60, map = 1434, class = "MAGE", rank = 3, path = "j" }
  for k, v in pairs(over or {}) do d[k] = v end
  return c.H.Hear("A", who, d, meta or { level = 60 })
end
function N.W(c, who, by, over, meta)
  local d = { name = "Grimm Zorn", by = by, t = time() - 60, map = 1434 }
  for k, v in pairs(over or {}) do d[k] = v end
  return c.H.Hear("W", who, d, meta or { level = 60 })
end
function N.word(i)
  local s = ""
  for _ = 1, 4 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end
-- 12 hours into the list's day
function N.toNoon(c)
  local C = c.R
  M.Advance((C.DayOf(time()) + 1) * 86400 + C.C.DAY_SHIFT + 43200 - time())
end
function N.events(c, name) local out = {}; for _, e in ipairs(c.events) do if e[1] == name then out[#out + 1] = e end end return out end
return N
