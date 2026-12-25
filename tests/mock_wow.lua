-- Minimal WoW API mock for running the DeathNote logic under luajit.
-- Secret values are userdata proxies that raise on index, arithmetic, concat, compare (<,<=),
-- length, call and tostring. Like in the client, type(secret) reports the type of the hidden
-- value ("string", "boolean", "number", "table"), so a guard that relies on type() alone lets
-- the secret through and the next string method / # / index raises here as in the game.
-- Limits (Lua 5.1): `==`/`~=` against a plain value and plain boolean tests (`if v then`)
-- cannot be trapped at runtime; test_secrets.lua checks the guard ORDER statically instead.
-- Set the global DN_PLAIN_TYPE = true before loading to keep the builtin type() (benchmarks).

local M = {}
local ADDON_DIR = (arg and arg[0] and arg[0]:match("^(.*)/tests/") or ".") .. "/DeathNote/"

-- "## Version:" of DeathNote.toc (what the game's GetAddOnMetadata returns), read once
local tocVersion
function M.TocVersion()
  if tocVersion == nil then
    local h = io.open(ADDON_DIR .. "DeathNote.toc", "rb")
    local src = h and h:read("*a") or ""
    if h then h:close() end
    tocVersion = src:match("\n##%s*Version:%s*([%w%.%-]+)") or src:match("^##%s*Version:%s*([%w%.%-]+)") or false
  end
  return tocVersion or nil
end
M.ADDON_DIR = ADDON_DIR
-- 1.2.0: the language scaffold loads first (Locale.lua, English, German). Without a choice the addon
-- runs in the client's language (English when DeathNote lacks it); the tests choose explicitly: M.locale
-- (env DN_LANG, default deDE, the existing tests read German texts) is activated and stored as settings.lang.
-- opts.lang = false (M.Load / W.client) leaves the language unchosen like a fresh install.
-- GetLocale() returns M.client or M.locale (the client's language: the default without an own choice).
M.FILES = { "Locale.lua", "Locales/enUS.lua", "Locales/deDE.lua", "Locales/Themes/harbor.lua", "Locales/Themes/trade.lua",
  "Locales/Themes/parchment.lua", "Theme.lua", "Themes/notebook.lua", "Themes/harbor.lua", "Themes/trade.lua", "Themes/parchment.lua",
  "Core.lua", "Store.lua", "Tracker.lua", "Attribution.lua", "Ranks.lua", "Ledger.lua", "Probe.lua", "Sync.lua",
  "Friends.lua", "Bounty.lua", "Feud.lua", "Claim.lua", "Payday.lua", "Ranking.lua", "Grudge.lua", "Scene.lua", "Chronicle.lua",
  "GuildLog.lua",   -- 1.6.0 guildlog: the guild chronicle's data (Sync.lua's hook feeds it on every guild message)
  -- 1.6.0 call: the help call and the sighting T (logic only; CallUI.lua is UI)
  "Call.lua", "NetProbe.lua", "Fates.lua",
  -- 2.0.0: Most Wanted (data, rules, channel; off as shipped). The TOC loads API.lua last of all, after the drawing files
  "Realm.lua", "RealmNet.lua", "RealmBounty.lua", "RealmHonor.lua", "API.lua" }
M.locale = os.getenv("DN_LANG") or "deDE"

-- the file list for the active M.locale (its file is added after deDE when it is another one)
function M.Files(list)
  list = list or M.FILES
  local code = M.locale
  if code == "enUS" or code == "deDE" then return list end
  local out = {}
  for _, f in ipairs(list) do
    out[#out + 1] = f
    if f == "Locales/deDE.lua" then out[#out + 1] = "Locales/" .. code .. ".lua" end
  end
  return out
end

-- every file once, at its first place: a test may name a file more that M.FILES has by now
local function once(list)
  local out, have = {}, {}
  for _, f in ipairs(list) do if not have[f] then have[f] = true; out[#out + 1] = f end end
  return out
end
-- the files 1.11.0 and 2.0.0 brought: the folder of an older version (opts.dir) goes without them, every other file must be there
local NEW = { ["Locales/Themes/parchment.lua"] = true, ["NetProbe.lua"] = true, ["Realm.lua"] = true, ["RealmNet.lua"] = true,
  ["RealmBounty.lua"] = true, ["RealmHonor.lua"] = true, ["API.lua"] = true }

---------------------------------------------------------------------------
-- Secrets
---------------------------------------------------------------------------
local secrets = setmetatable({}, { __mode = "k" })
local secretTables = setmetatable({}, { __mode = "k" })
local secretKind = setmetatable({}, { __mode = "k" })   -- proxy -> type the client would report

local rawtype = type
M.rawtype = rawtype
local function mockType(v)
  local k = secretKind[v]
  if k then return k end
  return rawtype(v)
end
if not rawget(_G, "DN_PLAIN_TYPE") then _G.type = mockType end
local type = rawtype   -- the mock itself sees the real types

-- labels of older tests that stand for booleans / numbers (default: string)
local KIND_OF_LABEL = { bool = "boolean", b = "boolean", ["true"] = "boolean", h = "boolean", UnitIsUnit = "boolean",
  num = "number", o = "number", t = "number", amount = "number" }

local function boom(what) return function() error("secret value: " .. what, 2) end end

-- M.Secret(label[, kind]): kind = "string"|"boolean"|"number"|"table" (what type() reports).
function M.Secret(label, kind)
  local p = newproxy(true)
  local mt = getmetatable(p)
  mt.__index = boom("indexed")
  mt.__newindex = boom("indexed")
  mt.__call = boom("called")
  mt.__concat = boom("concatenated")
  mt.__len = boom("length")
  mt.__lt = boom("compared")
  mt.__le = boom("compared")
  mt.__add, mt.__sub, mt.__mul, mt.__div, mt.__mod, mt.__pow, mt.__unm =
    boom("arithmetic"), boom("arithmetic"), boom("arithmetic"), boom("arithmetic"),
    boom("arithmetic"), boom("arithmetic"), boom("arithmetic")
  mt.__tostring = boom("tostring")
  secrets[p] = label or true
  secretKind[p] = kind or KIND_OF_LABEL[label] or "string"
  return p
end

function M.SecretTable()
  local p = M.Secret("table", "table")
  secretTables[p] = true
  return p
end

function M.IsSecretObj(v) return secrets[v] ~= nil end

-- Deep scan: true if a secret object sits anywhere in t (keys or values).
function M.ContainsSecret(t, seen)
  seen = seen or {}
  if secrets[t] then return true end
  if type(t) ~= "table" or seen[t] then return false end
  seen[t] = true
  for k, v in pairs(t) do
    if secrets[k] or secrets[v] then return true end
    if type(v) == "table" and M.ContainsSecret(v, seen) then return true end
  end
  return false
end

---------------------------------------------------------------------------
-- World state
---------------------------------------------------------------------------
function M.Reset()
  M.now = 1000
  M.epoch = 1700000000
  M.timers = {}
  M.frames = {}
  M.errors = {}
  M.chat = {}
  M.closedEvents = { COMBAT_LOG_EVENT_UNFILTERED = true }  -- Forever: closed to addons
  -- 1.3.0: CHAT_MSG_COMBAT_HONOR_GAIN registers on Forever (probe in the real SavedVariables); nothing is unknown
  M.unknownEvents = {}
  M.instance = { false, "none" }
  M.units = {}
  M.recap = nil          -- { id = n, events = {...} }  or a secret table via M.SecretTable()
  M.meter = nil
  M.cvars = { nameplateShowEnemies = true }
  M.units.player = { exists = true, isPlayer = true, name = "Varorak", surname = "Narenmar",
    guid = "Player-93-0000AAAA", class = "WARRIOR", classLoc = "Krieger", level = 40, faction = "Horde" }
  M.fired = {}
  -- additive: addon messages (guild sharing)
  M.addonSent = {}        -- { prefix, text, channel, at }
  M.prefixes = {}
  M.sendResult = nil      -- nil = old style (no return), number = Enum result, function(text) -> result
  M.inCombat = false
  M.chatLockdown = false
  M.InstallGlobals()
end

function M.AddEnemy(token, o)
  o = o or {}
  local u = {
    exists = true, isPlayer = true, name = o.name or "Feind", surname = o.surname,
    guid = o.guid or ("Player-93-" .. (type(o.name) == "string" and o.name or "Feind")), class = o.class or "ROGUE", classLoc = o.classLoc or "Schurke",
    race = o.race or "Human", raceLoc = o.raceLoc or "Mensch", level = o.level or 40, guild = o.guild,
    faction = o.faction or "Alliance", enemy = (o.enemy == nil) and true or o.enemy,
    canAttack = (o.canAttack == nil) and true or o.canAttack, target = o.target,
  }
  for k, v in pairs(o) do u[k] = v end
  M.units[token] = u
  return u
end

local function resolve(token)
  if type(token) ~= "string" then return nil end
  local base = token:match("^(.-)target$")
  if base and base ~= "" then
    local u = M.units[base]
    if u and u.target then return M.units[u.target] end
    return nil
  end
  return M.units[token]
end

function M.Advance(sec)
  local target = M.now + sec
  while true do
    table.sort(M.timers, function(a, b) return a.at < b.at end)
    local t = M.timers[1]
    if not t or t.at > target then break end
    table.remove(M.timers, 1)
    M.now = t.at
    local ok, err = pcall(t.fn)
    if not ok then M.errors[#M.errors + 1] = err end
  end
  M.now = target
end

function M.FireEvent(event, ...)
  for _, f in ipairs(M.frames) do
    if f.events[event] and f.scripts.OnEvent then
      local ok, err = pcall(f.scripts.OnEvent, f, event, ...)
      if not ok then M.errors[#M.errors + 1] = err end
    end
  end
end

---------------------------------------------------------------------------
-- Globals
---------------------------------------------------------------------------
function M.InstallGlobals()
  local G = _G
  G.DeathNoteDB = nil
  G.DeathNote = nil
  G.issecretvalue = function(v) return secrets[v] ~= nil end
  G.issecrettable = function(v) return secretTables[v] ~= nil end
  G.GetTime = function() return M.now end
  G.time = function() return math.floor(M.epoch + M.now) end
  G.geterrorhandler = function() return function(err) M.errors[#M.errors + 1] = err end end
  G.SlashCmdList = {}
  G.GetLocale = function() return M.client or M.locale or "deDE" end
  G.UNKNOWNOBJECT = "Unbekannt"
  G.SELFKILLOTHER = "Ihr habt %s getötet!"
  G.UNITDIESOTHER = "%s stirbt."
  -- 1.3.0: the text of the German Forever client (probe), not the Classic one
  G.COMBATLOG_HONORGAIN = "%s stirbt (Ehrenhafter Sieg: %s). Ihr erhaltet %d Ehre."
  G.RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, ROGUE = { r = 1, g = 0.96, b = 0.41 } }
  G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) M.chat[#M.chat + 1] = msg end }
  G.Enum = { DamageMeterType = { DamageTaken = 7, Deaths = 9 }, DamageMeterSessionType = { Overall = 0, Current = 1 } }
  G.C_Timer = { After = function(d, fn) M.timers[#M.timers + 1] = { at = M.now + d, fn = fn } end }
  G.CreateFrame = function()
    local f = { events = {}, scripts = {} }
    function f:RegisterEvent(ev)
      if M.closedEvents[ev] then error("Attempt to register protected event " .. ev) end
      if M.unknownEvents[ev] then error("Attempt to register unknown event " .. ev) end
      self.events[ev] = true
    end
    function f:UnregisterEvent(ev) self.events[ev] = nil end
    function f:SetScript(k, fn) self.scripts[k] = fn end
    M.frames[#M.frames + 1] = f
    return f
  end
  G.GetNormalizedRealmName = function() return "Forever" end
  G.GetRealmName = function() return "Forever" end
  G.GetRealZoneText = function() return M.zone or "Schlingendorntal" end
  G.GetSubZoneText = function() return M.subzone or "Grom'gol" end
  G.C_Map = {
    GetBestMapForUnit = function() return 1434 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.4123, 0.5678 end } end,
  }
  G.IsInInstance = function() return M.instance[1], M.instance[2] end
  G.InCombatLockdown = function() return M.inCombat == true end
  G.IsInGuild = function() return M.units.player and M.units.player.guild ~= nil or false end
  G.Ambiguate = function(name, how)
    if type(name) ~= "string" then return name end
    return (name:gsub("%-Forever$", ""))
  end
  -- 1.6.0 wiring: the version comes from the TOC like in the game (only for the addon's own folder name)
  G.C_AddOns = { GetAddOnMetadata = function(addon, field)
    if addon == "DeathNote" and field == "Version" then return M.TocVersion() end
  end }
  G.C_ChatInfo = {
    RegisterAddonMessagePrefix = function(p)
      if type(p) ~= "string" or #p > 16 then return 2 end
      M.prefixes[p] = true
      return 0
    end,
    SendAddonMessage = function(prefix, text, channel)
      if type(text) ~= "string" or #text > 255 then error("message too long") end
      local r = M.sendResult
      if type(r) == "function" then r = r(text) end
      if r == nil or r == 0 then
        M.addonSent[#M.addonSent + 1] = { prefix = prefix, text = text, channel = channel, at = M.now }
      end
      return r
    end,
    InChatMessagingLockdown = function() return M.chatLockdown == true end,
  }
  G.C_CVar = { GetCVarBool = function(n) return M.cvars[n] end }
  local function u(t) return resolve(t) end
  G.UnitExists = function(t) local x = u(t); return x and x.exists or false end
  G.UnitIsPlayer = function(t) local x = u(t); return x and x.isPlayer or false end
  G.UnitName = function(t) local x = u(t); if not x then return nil end return x.name, x.surname end
  G.UnitGUID = function(t) local x = u(t); return x and x.guid end
  G.UnitClass = function(t) local x = u(t); if x then return x.classLoc, x.class end end
  G.UnitRace = function(t) local x = u(t); if x then return x.raceLoc, x.race end end
  G.UnitLevel = function(t) local x = u(t); return x and x.level end
  G.UnitSex = function(t) local x = u(t); return x and 2 end
  G.GetGuildInfo = function(t) local x = u(t); return x and x.guild end
  G.UnitFactionGroup = function(t) local x = u(t); return x and x.faction end
  G.UnitIsEnemy = function(_, t) local x = u(t); return x and x.enemy or false end
  G.UnitCanAttack = function(_, t) local x = u(t); return x and x.canAttack or false end
  G.UnitIsFriend = function(_, t)
    local x = u(t)
    if not x then return false end
    if x.friend ~= nil then return x.friend end
    if x == M.units.player then return true end
    return rawequal(x.enemy, false) and rawequal(x.canAttack, false)
  end
  G.UnitIsUnit = function(a, b)
    local x, y = u(a), u(b)
    if x and x.isUnitOverride ~= nil and b == "player" then return x.isUnitOverride end
    if not x or not y then return false end
    if a:find("target$") and M.units[a:match("^(.-)target$")] and M.units[a:match("^(.-)target$")].targetsMeSecret then
      return M.Secret("UnitIsUnit")
    end
    return x == y
  end
  G.GetPlayerInfoByGUID = function(guid)
    for _, x in pairs(M.units) do
      if x.guid == guid then return x.classLoc, x.class, x.raceLoc, x.race, 2, x.name, "" end
    end
  end
  G.C_DeathRecap = {
    GetRecapEvents = function(id)
      if not M.recap then return nil end
      if secretTables[M.recap] then return M.recap end
      if id and id ~= M.recap.id then return nil end
      return M.recap.events
    end,
    GetRecapLink = function()
      if not M.recap or secretTables[M.recap] or not M.recap.id then return nil end
      return "|Hdeath:" .. M.recap.id .. "|h[Todesübersicht]|h"
    end,
  }
  G.C_DamageMeter = {
    GetCombatSessionSourceFromType = function(sessionType, dmType, guid)
      if not M.meter then return nil end
      return M.meter
    end,
    GetCombatSessionFromType = function() return nil end,
  }
end

---------------------------------------------------------------------------
-- Loading the addon
---------------------------------------------------------------------------
function M.Load(opts)
  opts = opts or {}
  if not opts.keepWorld then M.Reset() else M.frames, M.timers = {}, {} end
  if opts.db then _G.DeathNoteDB = opts.db end
  if opts.before then opts.before() end
  local ns = {}
  -- opts.dir / opts.files (1.3.0): another addon folder in this Lua state (the differential run against 1.2.2)
  for _, f in ipairs(once(opts.files or M.Files())) do
    local path = (opts.dir or ADDON_DIR) .. f
    local h = opts.dir and NEW[f] and io.open(path) or nil
    if h then h:close() end
    local chunk = assert((opts.dir and NEW[f] and not h) and function() end or loadfile(path))
    chunk("DeathNote", ns)
  end
  M.ns = ns
  M.ChooseLanguage(ns, opts.lang)
  -- like the client: ADDON_LOADED (SavedVariables are there) before PLAYER_LOGIN
  M.FireEvent("ADDON_LOADED", "DeathNote")
  for _, ev in ipairs({ "READY", "ENEMY_UPDATED", "DEATH_RECORDED", "ENEMY_SPOTTED", "REVENGE", "SETTINGS_CHANGED",
    "TOGGLE_UI", "TEST_ALERT", "ENEMY_REKEYED", "GUILD_UPDATED", "GUILD_KILL", "GUILD_ENEMY_SPOTTED", "GUILD_SIGHTING" }) do
    ns:On(ev, function(...) M.fired[#M.fired + 1] = { ev, ... } end)
  end
  if not opts.noLogin then
    M.FireEvent("PLAYER_LOGIN")
    M.FireEvent("PLAYER_ENTERING_WORLD")
  end
  return ns
end

-- the explicit language of a test client: activate it now and store it as the player's choice
-- once the Store is up (READY), so no first-start dialog comes. lang == false: nothing chosen.
function M.ChooseLanguage(ns, lang)
  if lang == false or not ns.Locale then return end
  lang = lang or M.locale
  ns.Locale.Activate(lang)
  ns:On("READY", function()
    local db = ns.Store and ns.Store.DB and ns.Store.DB()
    if db and db.settings and db.settings.lang == nil then db.settings.lang = lang end
  end)
end

function M.Fired(ev)
  local out = {}
  for _, f in ipairs(M.fired) do if f[1] == ev then out[#out + 1] = f end end
  return out
end

function M.ClearFired() M.fired = {} end

---------------------------------------------------------------------------
-- Several isolated clients in one Lua state (additive, 1.1.0): own globals, frames and
-- SavedVariables, shared clock and timers, one guild channel per guild name.
-- M.NewWorld() -> W; W.client(name, surname, guild) -> c (c.ns, c.env, c.events, c.fire(ev, ...));
-- W.deliver() hands everything on the wire to every client of the same guild (sender too: echo);
-- W.run(sec) advances the clock in 0.1 s steps and delivers.
---------------------------------------------------------------------------
function M.NewWorld(watch)
  local W = { clients = {}, wire = {}, sent = {} }
  -- opts: { dir = other addon folder (e.g. an installed 1.0.0), patch = function(file, src) -> src }
  function W.client(name, surname, guild, opts)
    opts = opts or {}
    local c = { name = name, surname = surname, guild = guild, frames = {}, sendResult = nil, combat = false,
      fullSender = opts.fullSender,
      version = opts.version, friendNames = opts.friends or {}, online = true, bnNames = opts.bn or {} }
    W.nextBn = (W.nextBn or 100) + 1
    c.bnId = W.nextBn
    local env = setmetatable({}, { __index = _G })
    env._G = env
    env.DeathNoteDB = opts.db
    env.CreateFrame = function()
      local f = _G.CreateFrame()
      table.remove(M.frames)
      c.frames[#c.frames + 1] = f
      return f
    end
    env.UnitName = function(t) if t == "player" then return c.name, c.surname end return _G.UnitName(t) end
    env.UnitGUID = function(t) if t == "player" then return W.guidOf(c) end return _G.UnitGUID(t) end
    env.GetGuildInfo = function(t) if t == "player" then return c.guild end return _G.GetGuildInfo(t) end
    env.IsInGuild = function() return c.guild ~= nil end
    env.InCombatLockdown = function() return c.combat end
    env.C_AddOns = { GetAddOnMetadata = function(_, f) if f == "Version" then return c.version or "1.1.0" end end }
    env.C_ChatInfo = {
      RegisterAddonMessagePrefix = function() return 0 end,
      SendAddonMessage = function(prefix, text, channel, target)
        assert(#text <= 255)
        if c.sendResult and c.sendResult ~= 0 then return c.sendResult end
        if channel == "WHISPER" then
          c.whispers = (c.whispers or 0) + 1
          if c.whisperResult and c.whisperResult ~= 0 then return c.whisperResult end
        end
        -- opts.fullSender (fix-1): the client names this sender with surname ("Name Surname-Realm")
        local from = (c.fullSender and c.surname) and (c.name .. " " .. c.surname .. "-Forever") or (c.name .. "-Forever")
        local m = { prefix = prefix, text = text, channel = channel, from = from, guild = c.guild,
          to = target, sender = c }
        W.wire[#W.wire + 1] = m
        W.sent[#W.sent + 1] = m
        return 0
      end,
    }
    -- 1.2.0: the friend list of this client (names as the game lists them), online state from the world
    env.C_FriendList = {
      GetNumFriends = function() return #c.friendNames end,
      GetFriendInfoByIndex = function(i)
        local n = c.friendNames[i]
        if not n then return nil end
        -- fix-2: W.guids = true: the list gives the friend's GUID (as FriendGroups/ElvUI read info.guid)
        local x = W.guids and W.find(n)
        return { name = n, connected = W.online(n), className = "Krieger", level = 40, guid = x and W.guidOf(x) or nil }
      end,
      ShowFriends = function() end,
    }
    -- 1.2.0 (fix-1): the guild roster as OpenMap/Map/Friends.lua reads it (GetNumGuildMembers,
    -- GetGuildRosterInfo: name "Name-Realm", ..., online as 9th value). Every client of the same guild,
    -- online or not; opts.noRoster = true: a client without this API.
    if not opts.noRoster then
      local function mates()
        local out = {}
        if c.guild then for _, x in ipairs(W.clients) do if x.guild == c.guild then out[#out + 1] = x end end end
        return out
      end
      env.GetNumGuildMembers = function() return #mates() end
      env.GetGuildRosterInfo = function(i)
        local x = mates()[i]
        if not x then return nil end
        -- 1.2.1: W.guids = true: the GUID as 17th value (OpenMap/ElvUI read it there)
        -- 1.2.1: with W.guids a client that is named with surname (fullSender) stands so in the roster too
        local rn = (W.guids and x.fullSender and x.surname) and (x.name .. " " .. x.surname) or x.name
        return rn .. "-Forever", "Mitglied", 1, 40, "Krieger", "Zone", "", "", x.online ~= false and x.loggedIn == true,
          nil, "WARRIOR", 0, 0, false, false, 0, W.guids and W.guidOf(x) or nil
      end
      env.C_GuildInfo = { GuildRoster = function() end }
    end
    -- Battle.net friends in the same game (as OpenMap reads them), game data by game account
    env.BNGetNumFriends = function() return #c.bnNames end
    env.C_BattleNet = {
      GetFriendAccountInfo = function(i)
        local n = c.bnNames[i]
        local x = n and W.find(n)
        if not x then return nil end
        -- fix-2: the BattleTag (an offline friend stays on the Battle.net list); W.noTags = true: no tags
        return { battleTag = not W.noTags and (x.name .. "#" .. x.bnId) or nil,
          gameAccountInfo = { isOnline = W.online(n), clientProgram = "WoW", characterName = x.name,
          gameAccountID = x.bnId } }
      end,
      GetGameAccountInfoByID = function(id)
        for _, x in ipairs(W.clients) do
          if x.bnId == id then return { characterName = x.name, clientProgram = "WoW", isOnline = x.online } end
        end
      end,
    }
    env.BNSendGameData = function(id, prefix, text)
      assert(#text <= 255)
      c.bnSends = (c.bnSends or 0) + 1
      if c.bnResult then error("BN refused") end
      local m = { prefix = prefix, text = text, channel = "BN", toId = id, fromId = c.bnId, sender = c }
      W.wire[#W.wire + 1] = m
      W.sent[#W.sent + 1] = m
    end
    c.env = env
    local ns = {}
    for _, f in ipairs(once(opts.files or M.Files())) do
      local h = io.open((opts.dir or M.ADDON_DIR) .. f, "rb")
      -- an older folder (opts.dir: 1.0.0/1.1.0) has no Locale.lua and no Locales/
      if not h and opts.dir and (NEW[f] or f:find("Locale", 1, true)) then goto continue end
      assert(h, f)
      local src = h:read("*a"); h:close()
      if opts.patch then src = opts.patch(f, src) end
      local chunk = assert(loadstring(src, "@" .. f))
      setfenv(chunk, env)
      chunk("DeathNote", ns)
      ::continue::
    end
    c.ns = ns
    M.ChooseLanguage(ns, opts.lang)
    c.events = {}
    for _, ev in ipairs(watch or { "GUILD_KILL", "GUILD_UPDATED", "GUILD_ENEMY_SPOTTED" }) do
      ns:On(ev, function(...) c.events[#c.events + 1] = { ev, ... } end)
    end
    function c.fire(event, ...)
      for _, f in ipairs(c.frames) do
        if f.events[event] and f.scripts.OnEvent then
          local okc, err = pcall(f.scripts.OnEvent, f, event, ...)
          if not okc then M.errors[#M.errors + 1] = err end
        end
      end
    end
    function c.login()
      c.loggedIn = true
      c.fire("ADDON_LOADED", "DeathNote")
      c.fire("PLAYER_LOGIN"); c.fire("PLAYER_ENTERING_WORLD")
      W.setOnline(c, true)
    end
    W.clients[#W.clients + 1] = c
    return c
  end
  -- GUID of a client: hexadecimal like the game's ("Player-1-" plus the name bytes) when W.guids is set,
  -- else the old form of the tests ("Player-1-Name", not a valid hex GUID: never sent with a hello)
  function W.guidOf(c)
    if not W.guids then return "Player-1-" .. c.name end
    local full = c.name .. (c.surname or "")
    return "Player-1-" .. (full:gsub(".", function(ch) return ("%02X"):format(ch:byte()) end)):sub(1, 16)
  end
  -- client behind a name of the friend list ("Name", "Name Surname", "Name-Realm")
  function W.find(n)
    local short = n:match("^([^%-]+)") or n
    local first, sur = short:match("^(%S+)%s+(.+)$")
    first = first or short
    for _, c in ipairs(W.clients) do
      if c.name == first and (not sur or sur == c.surname) then return c end
    end
  end
  function W.online(n)
    local c = W.find(n)
    return c ~= nil and c.online ~= false and c.loggedIn == true
  end
  -- a client comes online or goes offline: everybody who has him on the friend list hears of it
  function W.setOnline(x, v)
    x.online = v
    for _, c in ipairs(W.clients) do
      for _, n in ipairs(c.friendNames) do
        if c ~= x and W.find(n) == x and c.loggedIn then c.fire("FRIENDLIST_UPDATE"); break end
      end
    end
  end
  function W.deliver()
    local n = 0
    while #W.wire > 0 do
      local m = table.remove(W.wire, 1)
      n = n + 1
      if m.channel == "BN" then
        for _, c in ipairs(W.clients) do
          if c.bnId == m.toId and c.online ~= false and c.loggedIn then
            c.fire("BN_CHAT_MSG_ADDON", m.prefix, m.text, "WHISPER", m.fromId)
          end
        end
      elseif m.channel == "WHISPER" then
        local c = W.find(m.to or "")
        if c and c.online ~= false and c.loggedIn then c.fire("CHAT_MSG_ADDON", m.prefix, m.text, m.channel, m.from) end
      else
        for _, c in ipairs(W.clients) do
          if c.guild == m.guild then c.fire("CHAT_MSG_ADDON", m.prefix, m.text, m.channel, m.from) end
        end
      end
    end
    return n
  end
  function W.run(sec)
    for _ = 1, math.ceil(sec / 0.1) do M.Advance(0.1); W.deliver() end
  end
  return W
end

---------------------------------------------------------------------------
-- 1.11.0 net: chat channels of our own between the clients of a world (additive; nothing changes for a test that does
-- not call M.NewChannels). Used by the net probe (NetProbe.lua) and by whatever sends on a channel of its own:
--   C_ChatInfo.SendAddonMessage(prefix, text, "CHANNEL", tostring(number)) -> 0, heard by every member of the channel
--   (the sender too: echo) as CHAT_MSG_ADDON(prefix, text, "CHANNEL", sender, target, 0, number, channel name, 0).
-- X = M.NewChannels(W) on a world of M.NewWorld; X.attach(c, { faction, realm }) gives a client the channel functions
-- (JoinTemporaryChannel, JoinChannelByName, LeaveChannelByName, GetChannelName, GetChatWindowChannels,
-- SetChannelPassword, DisplayChannelOwner) and routes CHANNEL and YELL through X. Everything runs on M.Advance (W.run too).
-- Assumptions, not measured in the game: one channel per faction for one name, a channel name as target is refused
-- (code 7), the first member owns the channel, a kicked member may come back, a banned one may not.
-- Faults, each off until a test switches it on:
--   X.deaf(from, to, on)            to no longer hears from (one direction; on = false ends it)
--   X.lateRefusal(c, notice, after) c gets 0 back, nothing arrives, the notice comes after seconds; notice = false ends it
--   X.lose(c, on)                   c gets 0 back, nothing arrives, no notice
--   X.limit(n)                      a channel is full at n members (nil: no limit)
--   X.kick(c, name) X.ban(c, name)  c is thrown out (by the owner); a ban keeps him out
--   X.password(name, pw, faction)   somebody else sets a password (nil or "" takes it off again); X.takeOver(name,
--                                   faction): all thrown out and a password set
--   X.emptyRealm(on)                GetRealmName and GetNormalizedRealmName give "", senders come without "-Realm"
--   X.throttle(c, n, code, per)     from the n-th message on the code (default 8), within per seconds (nil: for good);
--                                   n = nil ends it
--   X.refuse(c, code)               every send of c gives this code (nil ends it)
--   X.secretSender(on)              the sender in the event is a secret value
-- Settings: X.latency (0.1 s), X.joinDelay (0.3 s), X.crossFaction, X.nameTarget (both false), X.shown (the channel
-- stands in a chat window), X.shift (a join takes number 1 and moves the others up). X.sent lists every accepted message
-- { prefix, text, channel, name, from, sender, at }, X.calls every send { c, prefix, text, channel, target, code, at }.
---------------------------------------------------------------------------
function M.NewChannels(W)
  local X = { latency = 0.1, joinDelay = 0.3, crossFaction = false, nameTarget = false, shown = false, shift = false,
    clients = {}, rooms = {}, sent = {}, calls = {} }
  local deaf, max, noRealm, hidden = {}, nil, false, false

  local function after(sec, fn) M.timers[#M.timers + 1] = { at = M.now + sec, fn = fn } end
  local function live(c) return c.loggedIn == true and c.online ~= false and X.clients[c] ~= nil end
  local function roomKey(name, faction)
    return name:lower() .. (X.crossFaction and "" or ("/" .. tostring(faction)))
  end
  local function room(name, faction)
    local k = roomKey(name, faction)
    local r = X.rooms[k]
    if not r then r = { name = name, members = {}, banned = {} }; X.rooms[k] = r end
    return r
  end
  -- the name the server gives a client: with surname for opts.fullSender, without "-Realm" while the realm is empty
  function X.senderName(c)
    local n = (c.fullSender and c.surname) and (c.name .. " " .. c.surname) or c.name
    return noRealm and n or (n .. "-Forever")
  end
  local function slotOf(c, name)
    for id, n in pairs(X.clients[c].slots) do if n:lower() == name:lower() then return id end end
  end
  -- CHAT_MSG_CHANNEL_NOTICE (type, "", "", "5. Name", "", "", 0, number, name)
  local function notice(c, typ, name, id)
    if live(c) then
      c.fire("CHAT_MSG_CHANNEL_NOTICE", typ, "", "", (id and (id .. ". ") or "") .. name, "", "", 0, id or 0, name)
    end
  end
  -- CHAT_MSG_CHANNEL_NOTICE_USER (type, who, "", "5. Name", by whom, "", 0, number, name)
  local function noticeUser(r, typ, who, by, only)
    for _, c in ipairs(W.clients) do
      if live(c) and (only and only == c or not only and r.members[c]) then
        local id = slotOf(c, r.name) or 0
        c.fire("CHAT_MSG_CHANNEL_NOTICE_USER", typ, who or "", "", id .. ". " .. r.name, by or "", "", 0, id, r.name)
      end
    end
  end
  local function count(r) local n = 0; for _ in pairs(r.members) do n = n + 1 end; return n end
  local function out(c, r)
    r.members[c] = nil
    local id = slotOf(c, r.name)
    if id then X.clients[c].slots[id] = nil end
    if r.owner == c then
      r.owner = nil
      for _, x in ipairs(W.clients) do if r.members[x] then r.owner = x; break end end
      if r.owner then noticeUser(r, "OWNER_CHANGED", X.senderName(r.owner)) end
    end
    return id
  end
  local function join(c, name, pw)
    if not live(c) then return end
    local r = room(name, X.clients[c].faction)
    if r.members[c] then return end
    if r.banned[c.name] then return notice(c, "BANNED", name) end
    if r.pw and r.pw ~= pw then return notice(c, "WRONG_PASSWORD", name) end
    if max and count(r) >= max then return notice(c, "CHANNEL_FULL", name) end
    local slots = X.clients[c].slots
    local id = 1
    if X.shift then
      local top = 0
      for i in pairs(slots) do if i > top then top = i end end
      for i = top, 1, -1 do slots[i + 1] = slots[i] end
    else
      while slots[id] do id = id + 1 end
    end
    slots[id] = r.name
    r.members[c] = true
    r.owner = r.owner or c
    notice(c, "YOU_CHANGED", r.name, id)
  end
  -- like on a server the requests keep their order: a leave ends a join that is still on its way
  function X.join(c, name, pw)
    local s, req = X.clients[c], {}
    s.asked[name:lower()] = req
    after(X.joinDelay, function() if s.asked[name:lower()] == req then join(c, name, pw) end end)
  end
  function X.leave(c, name)
    local r = room(name, X.clients[c].faction)
    X.clients[c].asked[name:lower()] = nil
    if r.members[c] then notice(c, "YOU_LEFT", r.name, out(c, r)) end
  end
  function X.members(name, faction) return count(room(name, faction)) end
  function X.isMember(c, name) return room(name, X.clients[c].faction).members[c] == true end

  local function hand(m, c)
    if not live(c) or (deaf[m.sender] and deaf[m.sender][c]) then return end
    if m.room and not m.room.members[c] then return end
    local id = m.room and slotOf(c, m.room.name) or 0
    c.fire("CHAT_MSG_ADDON", m.prefix, m.text, m.channel, hidden and M.Secret("sender") or m.from, "", 0, id,
      m.room and m.room.name or "", 0)
  end
  local function send(c, prefix, text, channel, target)
    assert(type(text) == "string" and #text <= 255 and not text:find("%z"), "bad addon message")
    local s = X.clients[c]
    if s.code then return s.code end
    local r
    if channel == "CHANNEL" then
      local id = tonumber(target)
      local name = id and s.slots[id] or (not id and X.nameTarget and target) or nil
      r = name and room(name, s.faction)
      if not r or not r.members[c] then return 7 end
    end
    local th = s.throttle
    if th then
      local n = 1
      for _, at in ipairs(th.times) do if not th.per or M.now - at < th.per then n = n + 1 end end
      if n >= th.n then return th.code end
      th.times[#th.times + 1] = M.now
    end
    if s.late then
      local l = s.late
      after(l.after, function() notice(c, l.notice, r and r.name or "", r and slotOf(c, r.name)) end)
      return 0
    end
    if s.lose then return 0 end
    local m = { prefix = prefix, text = text, channel = channel, room = r, name = r and r.name, from = X.senderName(c),
      sender = c, at = M.now }
    X.sent[#X.sent + 1] = m
    after(X.latency, function()
      local list = {}
      for i, x in ipairs(W.clients) do list[i] = x end
      for _, x in ipairs(list) do if X.clients[x] then hand(m, x) end end
    end)
    return 0
  end

  -- opts = { faction = "Horde" | "Alliance", realm = "..." }; opts.general = false: without the game's own /1 and /2
  function X.attach(c, opts)
    opts = opts or {}
    local s = { faction = opts.faction or "Horde", realm = opts.realm or "Forever", slots = {}, asked = {} }
    if opts.general ~= false then s.slots[1], s.slots[2] = "General", "Trade" end
    X.clients[c] = s
    local env = c.env
    local old = env.C_ChatInfo.SendAddonMessage
    env.C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
      if channel ~= "CHANNEL" and channel ~= "YELL" then return old(prefix, text, channel, target) end
      local code = send(c, prefix, text, channel, target)
      X.calls[#X.calls + 1] = { c = c, prefix = prefix, text = text, channel = channel, target = target, code = code, at = M.now }
      return code
    end
    env.date = rawget(_G, "date") or os.date
    env.UnitFactionGroup = function(t) if t == "player" then return s.faction end return _G.UnitFactionGroup(t) end
    env.GetRealmName = function() return noRealm and "" or s.realm end
    env.GetNormalizedRealmName = function() return noRealm and "" or "Forever" end
    env.JoinTemporaryChannel = function(name, pw) X.join(c, name, pw); return 0, name end
    env.JoinChannelByName = env.JoinTemporaryChannel
    env.LeaveChannelByName = function(name) X.leave(c, name) end
    env.GetChannelName = function(q)
      local id = tonumber(q)
      if not id then id = slotOf(c, q) end
      if id and s.slots[id] then return id, s.slots[id], 0 end
      return 0, nil, 0
    end
    env.GetChatWindowChannels = function(i)
      if i ~= 1 then return end
      local o = {}
      for id = 1, 20 do
        local n = s.slots[id]
        if n and (id <= 2 or X.shown) then o[#o + 1] = n; o[#o + 1] = 0 end
      end
      return unpack(o)
    end
    env.SetChannelPassword = function(name, pw)
      local r = room(name, s.faction)
      if not r.members[c] then return notice(c, "NOT_MEMBER", name) end
      if r.owner ~= c then return notice(c, "NOT_MODERATOR", name, slotOf(c, name)) end
      r.pw = pw ~= "" and pw or nil
      after(X.latency, function() noticeUser(r, "PASSWORD_CHANGED", X.senderName(c)) end)
    end
    env.DisplayChannelOwner = function(name)
      local r = room(name, s.faction)
      after(X.latency, function() noticeUser(r, "CHANNEL_OWNER", r.owner and X.senderName(r.owner) or "", nil, c) end)
    end
    return c
  end

  -- a client came back (reload, relog): a new client object of the same character, in no channel any more
  function X.replace(c, new)
    local s = X.clients[c]
    for _, r in pairs(X.rooms) do if r.members[c] then out(c, r) end end
    X.clients[c] = nil
    return X.attach(new, { faction = s.faction, realm = s.realm })
  end

  -- the faults
  function X.deaf(from, to, on)
    deaf[from] = deaf[from] or {}
    deaf[from][to] = on ~= false or nil
  end
  function X.lateRefusal(c, typ, sec)
    X.clients[c].late = typ ~= false and { notice = typ or "NOT_ALLOWED_IN_CHANNEL", after = sec or 1 } or nil
  end
  function X.lose(c, on) X.clients[c].lose = on ~= false or nil end
  function X.limit(n) max = n end
  local function throwOut(c, name, typ)
    local r = room(name, X.clients[c].faction)
    if not r.members[c] then return false end
    noticeUser(r, typ, X.senderName(c), r.owner and X.senderName(r.owner) or "")
    if typ == "PLAYER_BANNED" then r.banned[c.name] = true end
    notice(c, "YOU_LEFT", r.name, out(c, r))
    return true
  end
  function X.kick(c, name) return throwOut(c, name, "PLAYER_KICKED") end
  function X.ban(c, name) return throwOut(c, name, "PLAYER_BANNED") end
  function X.password(name, pw, faction)
    local r = room(name, faction or "Horde")
    r.pw = pw ~= "" and pw or nil
    noticeUser(r, "PASSWORD_CHANGED", "Fremder Besitzer")
  end
  function X.takeOver(name, faction)
    X.password(name, "besetzt", faction)
    for _, c in ipairs(W.clients) do
      local s = X.clients[c]
      if s and (X.crossFaction or s.faction == (faction or "Horde")) then X.kick(c, name) end
    end
  end
  function X.emptyRealm(on) noRealm = on ~= false end
  function X.throttle(c, n, code, per)
    X.clients[c].throttle = n and { n = n, code = code or 8, per = per, times = {} } or nil
  end
  function X.refuse(c, code) X.clients[c].code = code end
  function X.secretSender(on) hidden = on ~= false end
  return X
end

---------------------------------------------------------------------------
-- Tiny test harness
---------------------------------------------------------------------------
local results = { pass = 0, fail = 0, failures = {} }

local function fmt(v)
  if secrets[v] then return "<secret>" end
  if type(v) == "string" then return ("%q"):format(v) end
  return tostring(v)
end

function M.test(name, fn)
  local ok, err = pcall(fn)
  if ok and M.errors and #M.errors > 0 then ok, err = false, "addon error: " .. tostring(M.errors[1]) end
  if ok then
    results.pass = results.pass + 1
  else
    results.fail = results.fail + 1
    results.failures[#results.failures + 1] = name .. ": " .. tostring(err)
  end
end

function M.eq(a, b, msg)
  if a ~= b then error((msg or "eq") .. ": expected " .. fmt(b) .. ", got " .. fmt(a), 2) end
end

function M.ok(v, msg)
  if not v then error((msg or "ok") .. ": expected truthy, got " .. fmt(v), 2) end
end

function M.no(v, msg)
  if v then error((msg or "no") .. ": expected falsy, got " .. fmt(v), 2) end
end

function M.done(suite)
  io.write(("%-18s %3d ok, %d rot\n"):format(suite, results.pass, results.fail))
  for _, f in ipairs(results.failures) do io.write("  ROT: " .. f .. "\n") end
  os.exit(results.fail == 0 and 0 or 1)
end

return M
