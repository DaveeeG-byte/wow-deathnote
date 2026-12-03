-- DeathNote - Tracker.lua
-- Hostile players in sight (nameplates, target, mouseover, focus, group targets).
-- Small buffer of recent sightings for the killer search; updates listed enemies.

local ADDON, ns = ...
local Util = ns.Util
local Call, IsSecret, Str, True = Util.Call, Util.IsSecret, Util.Str, Util.True

local Tracker = {}
ns.Tracker = Tracker

Tracker.TTL = 60            -- seconds a sighting stays in the buffer
Tracker.MAX = 40            -- hard cap of the buffer
Tracker.WRITE_EVERY = 5     -- seconds between lastSeen writes per listed enemy
Tracker.ENCOUNTER_GAP = 60  -- seconds without sighting that start a new "sighting"
Tracker.INFO_REFRESH = 10   -- seconds before identity fields of a record are read again
-- 1.3.0: a record that leaves the buffer stays findable by its GUID for a while (level, class, guild of a victim
-- killed by a DoT minutes after the last sighting). The record moves over as it is, nothing is copied.
Tracker.RECALL_TTL = 900    -- seconds a record stays in the recall
Tracker.RECALL_MAX = 50     -- hard cap of the recall

local buffer, count = {}, 0   -- key -> record
local byGUID = {}             -- guid -> key (buffer only)
local plates = {}             -- active nameplate tokens
local lastWrite = {}          -- key -> GetTime of last Store write
local lastFire = {}           -- key -> GetTime of last ENEMY_SPOTTED (same-frame dedupe)
local lastPrune = 0
local recall, recallN = {}, 0  -- guid -> record that left the buffer
local seenDB                   -- 1.9.0 overview (U17): DeathNoteDB.seen = { rows = { ... } } (Tracker.SeenInit)
local noteSeen                 -- (defined with the ring further down)
local seenW = {}               -- key -> GetTime of its last look for the ring (written or skipped: instance, own faction)
Tracker.active = true

local function now() return GetTime() end

local function keep(r)
  local g = r.guid
  if type(g) ~= "string" then return end
  if not recall[g] then
    if recallN >= Tracker.RECALL_MAX then
      local t, oldG, oldT = now(), nil, nil
      for k, x in pairs(recall) do
        if t - x.t > Tracker.RECALL_TTL then recall[k] = nil; recallN = recallN - 1
        elseif not oldT or x.t < oldT then oldG, oldT = k, x.t end
      end
      if recallN >= Tracker.RECALL_MAX and oldG then recall[oldG] = nil; recallN = recallN - 1 end
    end
    recallN = recallN + 1
  end
  recall[g] = r
end

local function remove(key)
  local r = buffer[key]
  if not r then return end
  if r.guid and byGUID[r.guid] == key then byGUID[r.guid] = nil end
  keep(r)
  buffer[key] = nil
  count = count - 1
end

-- a record by GUID from the buffer's recent past (the buffer itself first: Tracker.ByGUID)
function Tracker.Recall(guid)
  if IsSecret(guid) or type(guid) ~= "string" then return nil end
  local r = recall[guid]
  if r and now() - r.t <= Tracker.RECALL_TTL then return r end
  return nil
end

function Tracker.Prune(force)
  local t = now()
  if not force and t - lastPrune < 10 and count < Tracker.MAX then return end
  lastPrune = t
  for key, r in pairs(buffer) do
    if t - r.t > Tracker.TTL then remove(key) end
  end
  while count >= Tracker.MAX do
    local oldestKey, oldest
    for key, r in pairs(buffer) do
      if not oldest or r.t < oldest then oldestKey, oldest = key, r.t end
    end
    if not oldestKey then break end
    remove(oldestKey)
  end
end

function Tracker.Reset()
  buffer, count, byGUID, plates, lastWrite, lastFire, lastPrune = {}, 0, {}, {}, {}, {}, 0
  recall, recallN = {}, 0
end

function Tracker.Count() return count end

---------------------------------------------------------------------------
-- Reading units
---------------------------------------------------------------------------
-- true = hostile, false = friendly, nil = unknown (secret).
-- `attack` = UnitCanAttack result when the caller has it already.
local function hostility(unit, attack)
  local enemy = Call(UnitIsEnemy, "player", unit)
  if True(enemy) then return true end
  if attack == nil then attack = Call(UnitCanAttack, "player", unit) end
  if True(attack) then return true end
  local mine, theirs = Str(Call(UnitFactionGroup, "player")), Str(Call(UnitFactionGroup, unit))
  if mine and theirs and theirs ~= "Neutral" then return theirs ~= mine end
  if Util.False(enemy) then return false end
  return nil
end

local function isPlayerUnit(unit)
  return True(Call(UnitExists, unit)) and True(Call(UnitIsPlayer, unit))
end

-- Name part of identity() (the unit is known to be a player).
local function nameOf(unit)
  if True(Call(UnitIsUnit, unit, "player")) then return nil end
  local name, second = Call(UnitName, unit)
  if IsSecret(name) or IsSecret(second) then return nil end
  name = Str(name)
  if not name then return nil end
  second = Str(second)
  local key = Util.KeyFor(name, second)
  if not key then return nil end
  return key, name, second
end

-- Identity of a player unit: key, name, surname or nil (secret/not a player/me).
local function identity(unit)
  if not isPlayerUnit(unit) then return nil end
  return nameOf(unit)
end
Tracker.Identity = identity

-- 1.3.0: the GUID beats the first name. A unit known by first name only is not the one listed (or buffered) under
-- "Name-Realm" when that one carries another GUID: he is a namesake. His buffer key is "Name-Realm#<GUID part>"
-- (the same form as a namesake victim in Ledger.lua), never a book key. Reads the GUID for surnameless units only.
local function namesakeKey(plain, guid)
  return plain .. "#" .. (guid:match("^Player%-(.+)$") or guid)
end
Tracker.NamesakeKey = namesakeKey

-- is the unit (identity key, surname) the player listed under key? A first name alone needs a fitting GUID.
local function fitsListed(unit, key, second)
  if second then return true end
  local e = ns.Store and ns.Store.Get(key)
  local lg = e and Str(e.guid)
  if not lg then return true end
  local g = Str(Call(UnitGUID, unit))
  return g == nil or g == lg
end

-- is this unit the player listed (or seen) under key?
function Tracker.IsUnitOf(unit, key)
  local k, _, second = identity(unit)
  return k ~= nil and k == key and fitsListed(unit, key, second)
end

-- Fills the identity fields of a record (only plain values).
local function readInfo(unit, r)
  local guid = Str(Call(UnitGUID, unit))
  if guid then r.guid = guid end
  local classLoc, class = Call(UnitClass, unit)
  r.classLoc, r.class = Str(classLoc) or r.classLoc, Str(class) or r.class
  local raceLoc, race = Call(UnitRace, unit)
  r.raceLoc, r.race = Str(raceLoc) or r.raceLoc, Str(race) or r.race
  local level = Util.Num(Call(UnitLevel, unit))
  -- 1.3.0: "??" (a level below 1) marks a skull; the last known level stays
  if level and level > 0 then r.level = level; r.skull = nil elseif level and level < 0 then r.skull = true end
  local sex = Util.Num(Call(UnitSex, unit))
  if sex then r.sex = sex end
  local rawGuild = Call(GetGuildInfo, unit)
  -- 1.6.0 feud: how often the guild of an enemy was readable, empty or secret (probe.feud)
  local Fe = ns.Feud
  -- fixer 2 1.6.0 (jb03): through pcall (Store.CallFeud), an error there never costs the look at the unit
  if Fe and Fe.GuildRead then
    if ns.Store and ns.Store.CallFeud then ns.Store.CallFeud("GuildRead", rawGuild) else pcall(Fe.GuildRead, rawGuild) end
  end
  local guild = Str(rawGuild)
  if guild then r.guild = guild end
  local faction = Str(Call(UnitFactionGroup, unit))
  if faction then r.faction = faction end
  r.infoAt = now()
end

local function targetsMe(unit)
  return True(Call(UnitIsUnit, unit .. "target", "player"))
end

---------------------------------------------------------------------------
-- Sightings
---------------------------------------------------------------------------
local function spotted(key, unit, how, r)
  local t = now()
  local Store = ns.Store
  local e = Store and Store.Get(key)
  if not e then return end
  -- lastSeen at most every WRITE_EVERY seconds
  if not lastWrite[key] or t - lastWrite[key] >= Tracker.WRITE_EVERY then
    lastWrite[key] = t
    local zone, sub, mapID, x, y = Util.Zone()
    local at = time()
    local newEncounter = not (e.lastSeen and e.lastSeen.t) or (at - e.lastSeen.t) > Tracker.ENCOUNTER_GAP
    Store.Seen(key, r, { t = at, zone = zone, subzone = sub, mapID = mapID, x = x, y = y }, newEncounter)
  end
  if lastFire[key] == t then return end
  lastFire[key] = t
  ns:Fire("ENEMY_SPOTTED", key, unit, how)
end

-- Looks at one unit token. Returns the record for hostile players (or listed ones).
function Tracker.OnUnit(unit, how)
  if not Tracker.active or IsSecret(unit) or type(unit) ~= "string" then return nil end
  if not isPlayerUnit(unit) then return nil end
  -- friendly players (cities: the common case) leave before name and key are built
  local attack = Call(UnitCanAttack, "player", unit)
  if not True(attack) and True(Call(UnitIsFriend, "player", unit)) then return nil end
  local key, name, second = nameOf(unit)
  if not key then return nil end
  local hostile = hostility(unit, attack)
  if hostile == false then return nil end
  local Store = ns.Store
  local listed = Store and Store.Get(key)
  -- the guild's, friends' and hit lists know a player by name only: they keep the plain key, never "Name-Realm#..."
  local plainKey, namesake = key, false
  if not second then
    -- first name only: the GUID decides who this is (see fitsListed)
    local g = Str(Call(UnitGUID, unit))
    if g then
      local lg = listed and Str(listed.guid)
      local r0 = buffer[key]
      if lg and lg ~= g then
        listed, key, namesake = nil, namesakeKey(key, g), true
      elseif listed then
        -- the listed one takes the plain key back: a namesake's record there is dropped (1.2.x overwrote it), his
        -- GUID stops pointing at it (he may have a fresher record under his full name); seen again, he gets his own
        if r0 and r0.guid and r0.guid ~= g then
          if byGUID[r0.guid] == key then byGUID[r0.guid] = nil end
          buffer[key] = nil
          count = count - 1
        end
      elseif r0 and r0.guid and r0.guid ~= g then
        key, namesake = namesakeKey(key, g), true
      end
    end
  end
  if not listed and second and Store and Store.HasPlaceholders and Store.HasPlaceholders() then
    -- entered by hand or known by GUID with the first name only: take the full name now
    -- (the GUID is read only while such placeholder entries exist)
    local k2 = Store.Promote(name, second, Str(Call(UnitGUID, unit)))
    if k2 then key = k2; listed = Store.Get(k2) end
  end
  -- additive: guild list (Sync.lua sets the hook only while that list has entries)
  local guildHook = Tracker.guildHook
  if guildHook and (hostile or listed) then guildHook(namesake and plainKey or key, unit, how or "other", listed) end
  if hostile == nil and not listed then return nil end
  local t = now()
  local r = buffer[key]
  if not r then
    Tracker.Prune()
    r = { key = key, name = name, surname = second }
    buffer[key] = r
    count = count + 1
  end
  r.t, r.at, r.unit = t, time(), unit
  if not r.infoAt or t - r.infoAt > Tracker.INFO_REFRESH then
    readInfo(unit, r)
    if r.guid then byGUID[r.guid] = key end
    -- 1.3.0 (Ledger.lua): a victim known by first name only takes the full name; set only while there are such
    local lh = Tracker.ledgerHook
    if lh then lh(r) end
  end
  if targetsMe(unit) then r.targetedMe = t end
  if unit == "target" then r.iTargeted = t end
  -- 1.9.0 overview (U17): the ring "Seen" (one lookup per call; writes at most once per SEEN_GAP and player, also when
  -- his record left the buffer and came back)
  local sw = hostile and seenDB and seenW[key]
  if hostile and seenDB and not (sw and t - sw < Tracker.SEEN_GAP) then
    local ok, err = pcall(noteSeen, r, t)
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
  if listed then spotted(key, unit, how or "other", r) end
  -- 1.7.0 claim (Alert.lua): a player with a bounty of others whose book alarm does not ring (fixer: also when he is in
  -- the own book, and only now, so the record with class and level is there); set only while such bounties exist and
  -- the hit list alarm is on. Never for a namesake (a bounty belongs to the full name).
  local bountyHook = Tracker.bountyHook
  if bountyHook and not namesake then
    local ok, err = pcall(bountyHook, key, unit, how or "other")
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
  -- 1.6.0 feud (Feud.lua): a member of a feud guild who is not in the book; set only while there is a feud
  local fh = Tracker.feudHook
  if fh and not listed and hostile then
    local ok, err = pcall(fh, r, unit, how or "other")
    if not ok and ns.ReportError then ns.ReportError(err) end
  end
  -- 1.3.0 (Ledger.lua): an own victim in sight; set only while the victim alarm is on and there are victims
  local vh = Tracker.victimHook
  if vh then vh(key, unit, how or "other") end
  return r
end

---------------------------------------------------------------------------
-- 1.9.0 overview (U17): "Seen", the enemy players the tracker had in sight lately, for the view of Wanted. A ring in
-- DeathNoteDB.seen (newest first, at most SEEN_MAX, none older than SEEN_TTL), kept across reloads, never sent.
-- One row per player (his latest sighting); open world only, the other faction only. Each row keeps when and where:
-- the zone and subzone and, when readable, the own position (mapID, x, y) at the sighting, never his. The hot path
-- writes only when a player is new in the buffer or his row is older than SEEN_GAP seconds.
---------------------------------------------------------------------------
Tracker.SEEN_MAX, Tracker.SEEN_TTL, Tracker.SEEN_GAP = 60, 86400, 60
local function fin(v) return type(v) == "number" and not IsSecret(v) and v == v and v > -math.huge and v < math.huge end
local function cut(v, max)
  local x = Str(v)
  if not x then return nil end
  x = x:gsub("[%c|]", "")
  if x == "" then return nil end
  return x:sub(1, max)
end
local function cleanSeen(x, at)
  if type(x) ~= "table" or type(x.key) ~= "string" or IsSecret(x.key) or not fin(x.t) then return nil end
  if at - x.t > Tracker.SEEN_TTL or x.t - at > 300 then return nil end
  local o = { key = x.key:sub(1, 120), name = cut(x.name, 40), surname = cut(x.surname, 40), t = math.floor(x.t),
    class = cut(x.class, 20), classLoc = cut(x.classLoc, 30), guild = cut(x.guild, 60), zone = cut(x.zone, 80), subzone = cut(x.subzone, 80) }
  if not o.name then return nil end
  if fin(x.level) and x.level >= 1 and x.level <= 1000 then o.level = math.floor(x.level) end
  if x.skull == true then o.skull = true end
  if fin(x.mapID) and x.mapID > 0 then o.mapID = math.floor(x.mapID) end
  if o.mapID and fin(x.x) and fin(x.y) and x.x >= 0 and x.x <= 100 and x.y >= 0 and x.y <= 100 then o.x, o.y = x.x, x.y end
  return o
end
-- at login (Store.Init): repair the ring, drop what is too old, broken or doubled
function Tracker.SeenInit(saved)
  if type(saved) ~= "table" then return end
  local d = type(saved.seen) == "table" and saved.seen or {}
  local rows, out, have = type(d.rows) == "table" and d.rows or {}, {}, {}
  local at = time()
  for i = 1, #rows do
    local o = cleanSeen(rows[i], at)
    if o and not have[o.key] and #out < Tracker.SEEN_MAX then have[o.key] = true; out[#out + 1] = o end
  end
  table.sort(out, function(a, b) return a.t > b.t end)
  saved.seen = { rows = out }
  seenDB = saved.seen
  seenW = {}
end
-- the rows, newest first (read only; nothing of them is ever sent)
function Tracker.Seen()
  if not seenDB then return {} end
  local rows, at = seenDB.rows, time()
  while #rows > 0 and at - rows[#rows].t > Tracker.SEEN_TTL do seenW[table.remove(rows).key] = nil end
  return rows
end
function Tracker.SeenClear()
  if seenDB then seenDB.rows = {} end
  seenW = {}
  ns:Fire("SEEN_UPDATED")
end
local myFaction
noteSeen = function(r, t)
  local w = seenW[r.key]
  if not seenDB or (w and t - w < Tracker.SEEN_GAP) then return end
  seenW[r.key] = t
  if not Util.IsOpenWorld() then return end
  myFaction = myFaction or Str(Call(UnitFactionGroup, "player"))
  if r.faction and myFaction and r.faction == myFaction then return end
  local zone, sub, mapID, x, y = Util.Zone()
  local row = cleanSeen({ key = r.key, name = r.name, surname = r.surname, class = r.class, classLoc = r.classLoc, level = r.level, skull = r.skull,
    guild = r.guild, t = time(), zone = zone, subzone = sub, mapID = mapID, x = x, y = y }, time())
  if not row then return end
  local rows = seenDB.rows
  for i = 1, #rows do if rows[i].key == row.key then table.remove(rows, i); break end end
  table.insert(rows, 1, row)
  while #rows > Tracker.SEEN_MAX do seenW[table.remove(rows).key] = nil end
  ns:Fire("SEEN_UPDATED")
end
Tracker.NoteSeen = noteSeen   -- (tests)

-- 1.9.0 overview: a small reader for other parts of the book (the bounty's sheet "last seen"): the latest sighting
-- of a key from the ring, as a copy { t, zone, subzone, mapID, x, y, level, class, classLoc, skull }, or nil. Exact key only (a namesake's
-- "Name-Realm#..." is another player). Read only; nothing of it is sent.
ns.Seen = ns.Seen or {}
function ns.Seen.Last(key)
  if type(key) ~= "string" or IsSecret(key) then return nil end
  for _, x in ipairs(Tracker.Seen()) do
    if x.key == key then
      -- fixer E6 (1.9.0): with level, class and skull, so a sheet need not say "unknown" what the ring knows
      return { t = x.t, zone = x.zone, subzone = x.subzone, mapID = x.mapID, x = x.x, y = x.y, level = x.level,
        class = x.class, classLoc = x.classLoc, skull = x.skull }
    end
  end
  return nil
end

-- Re-checks every visible token (called right at death: who had me targeted).
function Tracker.ScanAll()
  for unit in pairs(plates) do Tracker.OnUnit(unit, "nameplate") end
  Tracker.OnUnit("target", "target")
  Tracker.OnUnit("focus", "other")
  Tracker.OnUnit("mouseover", "mouseover")
end

---------------------------------------------------------------------------
-- Queries (used by Attribution / UI)
---------------------------------------------------------------------------
function Tracker.Get(key)
  local r = buffer[key]
  if r and now() - r.t <= Tracker.TTL then return r end
  return nil
end

function Tracker.ByGUID(guid)
  if IsSecret(guid) or type(guid) ~= "string" then return nil end
  local key = byGUID[guid]
  return key and Tracker.Get(key) or nil
end

-- Unique record by first name (optionally surname); nil when none or ambiguous.
function Tracker.ByName(name, surname)
  if IsSecret(name) or type(name) ~= "string" then return nil end
  if IsSecret(surname) then surname = nil end
  local ln, ls = name:lower(), type(surname) == "string" and surname:lower() or nil
  local found, t = nil, now()
  for _, r in pairs(buffer) do
    if t - r.t <= Tracker.TTL and r.name and r.name:lower() == ln and (not ls or (r.surname and r.surname:lower() == ls)) then
      if found then return nil end
      found = r
    end
  end
  return found
end

-- Records seen within `window` seconds (newest first).
function Tracker.Recent(window)
  local t, out = now(), {}
  for _, r in pairs(buffer) do
    if t - r.t <= (window or Tracker.TTL) then out[#out + 1] = r end
  end
  table.sort(out, function(a, b) return a.t > b.t end)
  return out
end

-- Records that had me targeted within `window` seconds of `at` (GetTime value, default now).
function Tracker.Targeters(window, at)
  at = at or now()
  local out = {}
  for _, r in pairs(buffer) do
    if r.targetedMe and at - r.targetedMe <= window and at - r.targetedMe >= -1 then out[#out + 1] = r end
  end
  table.sort(out, function(a, b) return a.targetedMe > b.targetedMe end)
  return out
end

-- Additive: a unit token showing this listed player right now, or nil.
local FIXED_UNITS = { "target", "focus", "mouseover" }
function Tracker.UnitFor(key)
  for i = 1, #FIXED_UNITS do
    local u = FIXED_UNITS[i]
    if Tracker.IsUnitOf(u, key) then return u end
  end
  for u in pairs(plates) do
    if Tracker.IsUnitOf(u, key) then return u end
  end
  return nil
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local GROUP_UNIT = { party1 = true, party2 = true, party3 = true, party4 = true }

local function updateActive()
  local was = Tracker.active
  Tracker.active = Util.IsOpenWorld()
  if was and not Tracker.active then
    -- enemy names are hidden in instances: nothing to do there
    for k in pairs(buffer) do remove(k) end
  end
end
Tracker.UpdateActive = updateActive

ns:RegisterEvent("PLAYER_ENTERING_WORLD", function()
  plates = {}
  updateActive()
end)
ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", updateActive)

ns:RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit)
  if IsSecret(unit) or type(unit) ~= "string" then return end
  plates[unit] = true
  -- 1.2.2: a plate appeared while the enemy plates count as off (or unknown): read the CVar once more.
  -- Hot path: one compare when they are on. (Friendly plates fire this too, hence no blind "on".)
  if Util.platesOn ~= true then
    local was = Util.platesOn
    Util.CheckPlates("NAME_PLATE_UNIT_ADDED")
    if was ~= nil and Util.platesOn ~= was then Util.LogPlateEvent("NAME_PLATE_UNIT_ADDED").switched = true end
  end
  if Tracker.active then Tracker.OnUnit(unit, "nameplate") end
end)
ns:RegisterEvent("NAME_PLATE_UNIT_REMOVED", function(_, unit)
  if not IsSecret(unit) and type(unit) == "string" then plates[unit] = nil end
end)
ns:RegisterEvent("PLAYER_TARGET_CHANGED", function()
  if Tracker.active then Tracker.OnUnit("target", "target") end
end)
ns:RegisterEvent("UPDATE_MOUSEOVER_UNIT", function()
  if Tracker.active then Tracker.OnUnit("mouseover", "mouseover") end
end)
ns:RegisterEvent("PLAYER_FOCUS_CHANGED", function()
  if Tracker.active then Tracker.OnUnit("focus", "other") end
end)
-- A unit changed its target: note who targets me; a group member's target is a sighting too.
ns:RegisterEvent("UNIT_TARGET", function(_, unit)
  if not Tracker.active or IsSecret(unit) or type(unit) ~= "string" then return end
  if plates[unit] or unit == "target" or unit == "focus" then
    if targetsMe(unit) then Tracker.OnUnit(unit, "combat") end
  elseif GROUP_UNIT[unit] or unit:find("^raid%d+$") then
    Tracker.OnUnit(unit .. "target", "other")
  end
end)
