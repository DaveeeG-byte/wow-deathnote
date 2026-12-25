-- DeathNote - Probe.lua
-- Diagnose: which APIs/events exist, what is secret, what the last death delivered per stage.
-- Secrets are only ever stored as the marker "<secret>".

local ADDON, ns = ...
local Util = ns.Util
local Call, IsSecret = Util.Call, Util.IsSecret

local Probe = {}
ns.Probe = Probe

local MAX_DEPTH, MAX_ITEMS, MAX_DEATHS = 4, 25, 5

-- Copy for SavedVariables: secrets -> "<secret>", functions/userdata -> "<type>", size-limited.
function Probe.Sanitize(v, depth)
  depth = depth or 0
  if IsSecret(v) then return "<secret>" end
  if v == nil then return nil end
  local t = type(v)
  if t == "string" then return #v > 200 and v:sub(1, 200) .. "…" or v end
  if t == "number" or t == "boolean" then return v end
  if t ~= "table" then return "<" .. t .. ">" end
  if depth >= MAX_DEPTH then return "<table>" end
  local out, n = {}, 0
  for k, val in pairs(v) do
    if IsSecret(k) then
      out["<secret-key>"] = "<secret>"
    elseif type(k) == "string" or type(k) == "number" then
      n = n + 1
      if n > MAX_ITEMS then out["…"] = "gekürzt"; break end
      out[k] = Probe.Sanitize(val, depth + 1)
    end
  end
  return out
end
local S = Probe.Sanitize

local function path(p)
  local t = _G
  for part in p:gmatch("[^%.]+") do
    if type(t) ~= "table" then return nil end
    t = t[part]
  end
  return t
end

Probe.APIS = {
  "issecretvalue", "issecrettable", "canaccessvalue", "scrubsecretvalues", "C_Secrets.ShouldUnitIdentityBeSecret",
  "C_DeathRecap.GetRecapEvents", "C_DeathRecap.GetRecapLink", "C_DeathRecap.HasRecapEvents",
  "C_DeathRecap.GetRecapMaxHealth", "DeathRecap_GetEvents",
  "C_DamageMeter.GetCombatSessionFromType", "C_DamageMeter.GetCombatSessionSourceFromType",
  "C_DamageMeter.GetAvailableCombatSessions", "Enum.DamageMeterType.DamageTaken", "Enum.DamageMeterType.Deaths",
  "Enum.DamageMeterSessionType.Current",
  "CombatLogGetCurrentEventInfo", "C_RestrictedActions.GetAddOnRestrictionState", "GetPlayerInfoByGUID",
  "UnitNameUnmodified", "GetNormalizedRealmName", "C_NamePlate.GetNamePlateForUnit", "C_CVar.GetCVarBool",
  "C_Map.GetPlayerMapPosition", "SELFKILLOTHER", "UNITDIESOTHER", "COMBATLOG_HONORGAIN",
  -- guild sharing (Sync.lua)
  "C_ChatInfo.RegisterAddonMessagePrefix", "C_ChatInfo.SendAddonMessage", "C_ChatInfo.InChatMessagingLockdown",
  "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted", "Enum.SendAddonMessageResult", "IsInGuild", "GetGuildInfo",
  "Ambiguate", "GetNumGuildMembers", "GetGuildRosterInfo", "C_GuildInfo.GuildRoster",
  -- friends' book (Friends.lua, 1.2.0)
  "C_FriendList.GetNumFriends", "C_FriendList.GetFriendInfoByIndex", "C_FriendList.ShowFriends",
  "BNGetNumFriends", "BNSendGameData", "C_BattleNet.GetFriendAccountInfo", "C_BattleNet.GetGameAccountInfoByID",
  -- rap sheet (Ledger.lua, 1.3.0): group size, maximum level, the client's level colour, duel to the death
  "GetNumGroupMembers", "GetMaxLevelForPlayerExpansion", "GetMaxPlayerLevel", "MAX_PLAYER_LEVEL",
  "GetQuestDifficultyColor", "UnitIsDeadOrGhost", "GetDuelerInfo", "StartDuel",
  -- 1.4.0 grudge (Grudge.lua): who is in combat, my health, group membership
  "UnitAffectingCombat", "UnitHealth", "UnitInParty", "UnitInRaid", "IsShiftKeyDown",
  -- 1.5.0 grip: the creature cross-check (Grudge.lua), the nameplate mark (Plate.lua)
  "UnitThreatSituation", "C_NamePlate.GetNamePlates",
}

-- COMBAT_LOG_EVENT_UNFILTERED is not in this list: the client closes it to addons and an
-- attempt to register it is only made on an explicit "/dn probe combatlog".
Probe.EVENTS = {
  "PARTY_KILL", "UNIT_DIED", "PLAYER_DEAD", "CHAT_MSG_COMBAT_HOSTILE_DEATH",
  "CHAT_MSG_COMBAT_HONOR_GAIN", "PLAYER_PVP_KILLS_CHANGED", "NAME_PLATE_UNIT_ADDED", "UNIT_TARGET",
  "PLAYER_FOCUS_CHANGED", "UPDATE_MOUSEOVER_UNIT", "DUEL_REQUESTED", "DUEL_FINISHED",
  "CHAT_MSG_ADDON", "PLAYER_GUILD_UPDATE", "ADDON_RESTRICTION_STATE_CHANGED",
  "FRIENDLIST_UPDATE", "BN_CHAT_MSG_ADDON", "CVAR_UPDATE", "DUEL_TO_THE_DEATH_REQUESTED",
  -- 1.4.0 grudge: hits on me and casts (Grudge.lua)
  "UNIT_COMBAT", "UNIT_HEALTH", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED",
  "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
}

local scratch
local function eventExists(ev)
  scratch = scratch or CreateFrame("Frame")
  local ok = pcall(scratch.RegisterEvent, scratch, ev)
  if ok then pcall(scratch.UnregisterEvent, scratch, ev) end
  return ok
end

-- What the client returns for a unit: type or "<secret>" per value (names are stored only for players we see anyway).
local function describeUnit(unit)
  local function m(...)
    local n = select("#", ...)
    local out = {}
    for i = 1, n do
      local v = select(i, ...)
      out[i] = IsSecret(v) and "<secret>" or (v == nil and "nil" or (type(v) == "string" and v or tostring(v)))
    end
    return table.concat(out, ", ")
  end
  local function try(fn, ...)
    if type(fn) ~= "function" then return "fehlt" end
    local r = { pcall(fn, ...) }
    if not r[1] then return "Fehler" end
    return m(unpack(r, 2, math.max(2, table.maxn(r))))
  end
  return {
    exists = try(UnitExists, unit), isPlayer = try(UnitIsPlayer, unit), name = try(UnitName, unit),
    guid = try(UnitGUID, unit), class = try(UnitClass, unit), race = try(UnitRace, unit), level = try(UnitLevel, unit),
    enemy = try(UnitIsEnemy, "player", unit), canAttack = try(UnitCanAttack, "player", unit),
    faction = try(UnitFactionGroup, unit), targetsMe = try(UnitIsUnit, unit .. "target", "player"),
    identitySecret = try(_G.C_Secrets and _G.C_Secrets.ShouldUnitIdentityBeSecret, unit),
    key = Util.KeyOfUnit(unit) or "nil",
  }
end

-- opts (additive): { combatlog = true } also tries to register the combat log event.
function Probe.Run(verbose, opts)
  local db = ns.Store and ns.Store.DB()
  local out = { t = time(), apis = {}, events = {} }
  local missing, present = {}, 0
  for _, a in ipairs(Probe.APIS) do
    local v = path(a)
    local have = v ~= nil
    out.apis[a] = have and (type(v) == "function" and true or S(v)) or false
    if have then present = present + 1 else missing[#missing + 1] = a end
  end
  local evNo = {}
  local events = Probe.EVENTS
  if type(opts) == "table" and opts.combatlog then
    events = { "COMBAT_LOG_EVENT_UNFILTERED" }
    for i = 1, #Probe.EVENTS do events[#events + 1] = Probe.EVENTS[i] end
  end
  for _, e in ipairs(events) do
    local ok = eventExists(e)
    out.events[e] = ok
    if not ok then evNo[#evNo + 1] = e end
  end
  -- restrictions
  local CR, E = _G.C_RestrictedActions, _G.Enum
  if CR and CR.GetAddOnRestrictionState and E and E.AddOnRestrictionType then
    out.restrictions = {}
    for name, id in pairs(E.AddOnRestrictionType) do
      out.restrictions[name] = S(Call(CR.GetAddOnRestrictionState, id))
    end
  end
  out.openWorld = Util.IsOpenWorld()
  out.inCombat = S(Call(InCombatLockdown))
  out.nameplatesOn = Util.NameplatesOn()
  -- 1.2.2: which event noticed the last switch of the enemy plates, and the last CVAR_UPDATE arguments
  out.plates = { known = Util.platesOn, by = Util.platesSource, events = {} }
  for i, e in ipairs(Util.plateLog or {}) do
    out.plates.events[i] = { t = e.t, event = e.event, a1 = e.a1, a2 = e.a2, switched = e.switched }
  end
  out.player = { name = describeUnit("player").name, key = Util.KeyOfUnit("player"), realm = Util.OwnRealm() }
  if Util.True(Call(UnitExists, "target")) then out.target = describeUnit("target") end
  -- current recap / meter as seen now
  local A = ns.Attribution
  if A then
    local r = A.ReadRecap()
    out.recapNow = { ok = r.ok, why = r.why, stale = r.stale, id = r.id, n = #r.sources, raw = S(r.raw) }
    local m = A.ReadMeter()
    out.meterNow = { ok = m.ok, why = m.why, n = #m.sources, raw = S(m.raw) }
    out.combatlog = { on = A.state.clogOn and true or false, dead = A.state.clogDead, fails = A.state.clogFails }
    if A.last then
      out.lastDeath = Probe.DeathRecord(A.last.p or {}, A.last.result, A.last.journal, A.last.evidence, A.last.suspects)
    end
  end
  if ns.Tracker then out.trackerCount = ns.Tracker.Count(); out.trackerActive = ns.Tracker.active end
  -- additive: guild sharing
  local G = ns.Guild
  if G then
    local CI = _G.C_ChatInfo
    local st = G.stats or {}
    local enemies, deeds, listedOnly, foreign = G.Count()
    local h = G.Health and G.Health() or {}
    out.guild = {
      canRegister = (CI and CI.RegisterAddonMessagePrefix) and true or false,
      canSend = (CI and CI.SendAddonMessage) and true or false,
      prefixOK = G.PrefixOK(), prefixResult = st.prefixResult,
      lastSendResult = st.lastResult, lastReason = st.lastReason, holdNow = G.HoldReason(), realmRestricted = st.realmRestricted,
      sent = st.sent, received = st.received, dropped = st.dropped, lastSender = S(st.lastSender),
      -- 1.2.0: which name form the client gives a sender ("full" = with surname, "first" = first name only)
      senderForm = st.senderForm, roster = (_G.GetGuildRosterInfo and _G.GetNumGuildMembers) and true or false,
      -- name form in the guild roster ("full" = with surname, "first"), from its first entry
      rosterForm = (function()
        if not _G.GetGuildRosterInfo then return nil end
        local okr, n = pcall(_G.GetGuildRosterInfo, 1)
        n = okr and S(n) or nil
        if type(n) ~= "string" then return nil end
        return (n:match("^([^%-]+)") or n):find(" ", 1, true) and "full" or "first"
      end)(),
      queue = G.QueueSize(), inGuild = G.Name() ~= nil, enabled = G.Enabled(),
      enemies = enemies, deeds = deeds, members = #G.Members(),
      -- 1.1.0: names listed by hand (M) and taken off again (X)
      listedOnly = listedOnly, shareManual = G.Setting("shareManual") == true,
      foreign = foreign, health = h.reason, healthDetail = h.detail,
      listSent = st.listSent, listReceived = st.listReceived, listDropped = st.listDropped,
      unlistSent = st.unlistSent, unlistReceived = st.unlistReceived, unlistDropped = st.unlistDropped,
      -- 1.2.0: hunt list of this guild
      hunts = G.HuntCount and G.HuntCount("guild") or nil, huntReceived = st.huntReceived,
      -- 1.2.1: the first send attempt in an instance ({ kind, result = ok | throttle | refused, code, at }), also
      -- from an earlier session; bounties and "avenged" received on GUILD
      instanceSend = st.instanceSend or (db and type(db.probe) == "table" and type(db.probe.guild) == "table"
        and type(db.probe.guild.instanceSend) == "table" and db.probe.guild.instanceSend or nil),
      bountyReceived = st.bountyReceived, avengedReceived = st.avengedReceived,
    }
  end
  -- 1.2.0: friends' book (sent, received, lastSendResult, lastReason, health, online, withAddon, ...)
  if ns.Friends and ns.Friends.Probe then
    local okp, pf = pcall(ns.Friends.Probe)
    if okp and type(pf) == "table" then
      pf.lastSender = S(pf.lastSender)
      out.friends = pf
    end
  end
  -- 1.3.0: own kills (Ledger.lua): counters, the honour pattern, the duel to the death; the cases of /dn debug stay
  local keepKills = db and type(db.probe) == "table" and type(db.probe.kills) == "table" and db.probe.kills or nil
  if ns.Ledger and ns.Ledger.ProbeSnapshot then
    local okk, k = pcall(ns.Ledger.ProbeSnapshot)
    if okk and type(k) == "table" then
      k.cases = keepKills and type(keepKills.cases) == "table" and keepKills.cases or {}
      k.deathDuelEvent = out.events.DUEL_TO_THE_DEATH_REQUESTED
      out.kills = k
    end
  end
  -- 1.4.0 grudge: which proofs worked (a: targeted me while I was hit or cast at me, b: death recap, c: damage meter),
  -- episodes, notices shown, entered / not entered / let go, whether the meter was readable; the cases of /dn debug stay
  local keepGrudge = db and type(db.probe) == "table" and type(db.probe.grudge) == "table" and db.probe.grudge or nil
  if ns.Grudge and ns.Grudge.ProbeSnapshot then
    local okg, g = pcall(ns.Grudge.ProbeSnapshot)
    if okg and type(g) == "table" then
      g.cases = keepGrudge and type(keepGrudge.cases) == "table" and keepGrudge.cases or {}
      g.session = keepGrudge and type(keepGrudge.session) == "table" and keepGrudge.session or nil   -- 1.5.0 grip
      out.grudge = g
    end
  end
  -- 1.5.0 grip: the nameplate mark (Plate.lua): plates seen, players among them, marks set, secret, forbidden, no frame,
  -- in an instance, errors, the last error (text cut), shown now, the pool
  if ns.Plate and ns.Plate.ProbeSnapshot then
    local okp, pg = pcall(ns.Plate.ProbeSnapshot)
    if okp and type(pg) == "table" then out.grip = S(pg) end
  end
  -- 1.5.0 share: lines shown per channel, refused with reason, filter hits, clicks, guest posters, secret cases
  local keepShare = db and type(db.probe) == "table" and type(db.probe.share) == "table" and db.probe.share or nil
  -- 1.6.0 call: result codes of help calls and sightings, the net test, the guild chat echo (kept over sessions)
  local keepCall = db and type(db.probe) == "table" and type(db.probe.call) == "table" and db.probe.call or nil
  if ns.Share and ns.Share.ProbeSnapshot then
    local oks, sh = pcall(ns.Share.ProbeSnapshot, keepShare)
    if oks and type(sh) == "table" then out.share = sh end
  end
  -- 1.5.0 scene: the map (API there, pins, clicks from the book, in combat, without a spot, places sent/received)
  if ns.Scene and ns.Scene.ProbeSnapshot then
    local oks, sc = pcall(ns.Scene.ProbeSnapshot)
    if oks and type(sc) == "table" then out.scene = sc end
  end
  -- 1.6.0 guildlog: book holders heard, chronicle events per kind, whether the guild roster was readable
  if ns.GuildLog and ns.GuildLog.ProbeSnapshot then
    local okg, gl = pcall(ns.GuildLog.ProbeSnapshot)
    if okg and type(gl) == "table" then out.glog = S(gl) end
  end
  -- 1.6.0 deaths: deaths by creatures and the world (Fates.lua): per kind, name secret or empty, NPC id missing
  local keepPve = db and type(db.probe) == "table" and type(db.probe.pve) == "table" and db.probe.pve or nil
  local keepMove = db and type(db.probe) == "table" and type(db.probe.move) == "table" and db.probe.move or nil
  local keepFaces = db and type(db.probe) == "table" and type(db.probe.faces) == "table" and db.probe.faces or nil
  if ns.Fates and ns.Fates.ProbeSnapshot then
    local okf, fp = pcall(ns.Fates.ProbeSnapshot, keepPve)
    if okf and type(fp) == "table" then out.pve = fp end
  end
  -- 1.6.0 feud: guild of an enemy readable / empty / secret, expired entries, feud alarms, time of the start (Feud.lua)
  local keepFeud
  if ns.Feud and ns.Feud.Flush then
    local okf, pf = pcall(ns.Feud.Flush)
    if okf and type(pf) == "table" then keepFeud = pf end
  end
  if keepFeud then out.feud = keepFeud end
  -- 1.7.0 claim: C and Q sent and received, dropped per reason, the queue's results, records and claims (Claim.lua)
  if ns.Claim and ns.Claim.Flush then
    local okc, pc = pcall(ns.Claim.Flush)
    if okc and type(pc) == "table" then out.claim = pc end
  end
  -- 1.9.0 bounty: W sent and received, heard paydays, the guild chat line (auto and click) and its echo (Payday.lua)
  if ns.Payday and ns.Payday.Flush then
    local okp, pp = pcall(ns.Payday.Flush)
    if okp and type(pp) == "table" then out.payday = pp end
  end
  -- 1.10.0 debts: P sent and received, dropped per reason, bookings per way, the mail and trade pieces the client has
  if ns.Debt and ns.Debt.Flush then local okd, pd = pcall(ns.Debt.Flush); if okd and type(pd) == "table" then out.debt = pd end end
  if db then
    local keep = db.probe and db.probe.deaths
    db.probe = out
    out.deaths = keep or {}
    if not out.kills and keepKills then out.kills = keepKills end
    if not out.grudge and keepGrudge then out.grudge = keepGrudge end
    if not out.share and keepShare then out.share = keepShare end
    if keepCall then out.call = keepCall end
    if ns.Call and ns.Call.ProbeLive then
      local okc, live = pcall(ns.Call.ProbeLive)
      if okc and type(live) == "table" then out.call = out.call or {}; out.call.live = live end
    end
    if not out.pve and keepPve then out.pve = keepPve end
    if keepFaces then out.faces = keepFaces end   -- 2.0.0 face
    -- 1.6.4 move: the placing mode's counters (Place.lua) stay as they are
    if keepMove then out.move = keepMove end
  end
  if verbose then
    -- 1.2.0: framing words from the language table; the values (codes, numbers) stay technical
    local L, Fmt = ns.L, ns.F
    local function yn(v) return v and L.WORD_YES or L.WORD_NO end
    local function readable(x) return x and (x.ok and L.PROBE_READABLE or tostring(x.why)) or "?" end
    Util.Print(Fmt(L.PROBE_HEAD, { apis = present, apisAll = #Probe.APIS, events = #events - #evNo, eventsAll = #events }))
    if #missing > 0 then Util.Print(Fmt(L.PROBE_MISSING, { list = table.concat(missing, ", ") })) end
    if #evNo > 0 then Util.Print(Fmt(L.PROBE_NOT_REGISTERABLE, { list = table.concat(evNo, ", ") })) end
    Util.Print(Fmt(L.PROBE_SOURCES, { recap = readable(out.recapNow), meter = readable(out.meterNow),
      clog = out.combatlog and (out.combatlog.dead and L.PROBE_DEAD or (out.combatlog.on and L.WORD_ON or L.WORD_OFF)) or "?" }))
    Util.Print(Fmt(L.PROBE_PLATES, { plates = out.nameplatesOn and L.WORD_ON or L.PROBE_PLATES_OFF,
      open = yn(out.openWorld) }))
    -- technical line (event names and raw arguments, no translation): newest first, * = this one switched them
    do
      local parts = {}
      local nowT = Util.Num(Call(GetTime)) or 0
      for _, e in ipairs(out.plates.events) do
        local args = e.event == "CVAR_UPDATE" and ("(" .. e.a1 .. ", " .. e.a2 .. ")") or ""
        parts[#parts + 1] = e.event .. args .. (e.switched and "*" or "") .. " -" .. math.floor(nowT - (e.t or 0) + 0.5) .. "s"
      end
      Util.Print("nameplateShowEnemies: " .. tostring(out.plates.known) .. " (" .. tostring(out.plates.by) .. ") · "
        .. (#parts > 0 and table.concat(parts, " · ") or "CVAR_UPDATE -"))
    end
    -- technical line (no translation): own kills seen since login
    if out.kills and type(out.kills.counts) == "table" then
      local c = out.kills.counts
      Util.Print(("PARTY_KILL %d (own %d, pet %d, dup %d, booked %d, group %d) · honour %d (named %d, alone %d) · proofs %d/%d"
        .. " (loose %d) · cases %d · max level %s")
        :format(c.partyKill or 0, c.own or 0, c.pet or 0, c.dup or 0, c.booked or 0, c.groupBooked or 0, c.honor or 0,
        c.honorNamed or 0, c.honorAlone or 0, c.proofKC or 0, c.proofHonor or 0, c.proofLoose or 0,
        #(out.kills.cases or {}), tostring(out.kills.maxLevel)))
    end
    -- technical line (no translation): the grudge notice since login
    if out.grudge and type(out.grudge.counts) == "table" then
      local c = out.grudge.counts
      Util.Print(("grudge %s (%s) · episodes %d · proofs a %d (cast %d) b %d c %d · hits %d/%d · shown %d · yes %d no %d gone %d"
        .. " · meter %s (ok %d, secret %d, meter only %d) · combat unknown %d"
        .. " · UNIT_COMBAT %d · health ok %d secret %d · in combat ok %d secret %d · targets me %d secret %d · name secret %d")
        :format(out.grudge.allowed and "on" or "off", tostring(out.grudge.where), c.episodes or 0, c.a or 0, c.cast or 0,
        c.b or 0, c.c or 0, c.hitsCombat or 0, c.hitsHealth or 0, c.shown or 0, c.yes or 0, c.no or 0, c.expired or 0,
        tostring(out.grudge.meter), c.meterOk or 0, c.meterSecret or 0, c.meterOnly or 0, c.combatUnknown or 0,
        c.unitCombat or 0, c.healthOk or 0, c.healthSecret or 0, c.combatOk or 0, c.combatSecret or 0, c.targetMe or 0,
        c.targetSecret or 0, c.nameSecret or 0))
      -- 1.5.0 grip: the second signals and the creature cross-check
      Util.Print(("grudge signals s %d j %d r %d (cast alone %d) · mob %d (target secret %d, threat ok %d secret %d)"
        .. " · held %d promoted %d shown at end %d · sure %d probable %d · cases %d · pets %d p %d (owner api %d)")
        :format(c.s or 0, c.j or 0, c.r or 0, c.castAlone or 0, c.mob or 0, c.mobSecret or 0, c.threatOk or 0,
        c.threatSecret or 0, c.held or 0, c.promoted or 0, c.heldEnd or 0, c.sure or 0, c.probable or 0,
        #(out.grudge.cases or {}), c.mobPet or 0, c.p or 0, c.ownerApi or 0))
    end
    -- technical line (no translation): the nameplate mark since login (1.5.0 grip)
    if type(out.grip) == "table" and type(out.grip.counts) == "table" then
      local c = out.grip.counts
      Util.Print(("plate mark %s (%s) · api %s · plates %d (players %d) · marks %d · secret %d · forbidden %d · no frame %d"
        .. " · instance %d · errors %d · shown %d")
        :format(out.grip.enabled and "on" or "off", tostring(out.grip.size), tostring(out.grip.api), c.seen or 0,
        c.players or 0, c.marks or 0, c.secret or 0, c.forbidden or 0, c.noFrame or 0, c.instance or 0, c.errors or 0,
        tonumber(out.grip.shown) or 0))
    end
    -- technical line (no translation): the crime scene map since login (1.5.0 scene)
    if out.scene then
      local c = out.scene
      Util.Print(("scene map %s (open %s, rect %s, attached %s) · scenes %d (spot %d, zone %d) · pins %d bundles %d · clicks %d"
        .. " · combat %d · no spot %d · no map %d · deferred %d · places sent %d received %d dropped %d · errors %d")
        :format(tostring(c.mapFrame), tostring(c.openWorldMap), tostring(c.mapRect), tostring(c.attached), c.scenes or 0,
        c.withSpot or 0, c.zoneOnly or 0, c.pins or 0, c.bundles or 0, c.clicks or 0, c.combat or 0, c.noCoords or 0,
        c.noMap or 0, c.deferred or 0, c.placeSent or 0, c.placeReceived or 0, c.placeDropped or 0, c.errors or 0))
    end
    if out.target then
      Util.Print(Fmt(L.PROBE_TARGET, { name = tostring(out.target.name), guid = tostring(out.target.guid),
        class = tostring(out.target.class), enemy = tostring(out.target.enemy), me = tostring(out.target.targetsMe) }))
    end
    if out.guild then
      local g = out.guild
      Util.Print(Fmt(L.PROBE_GUILD, {
        prefix = g.prefixOK and L.PROBE_REGISTERED or Fmt(L.PROBE_NOT_REGISTERED, { result = tostring(g.prefixResult) }),
        send = g.canSend and L.PROBE_POSSIBLE or L.PROBE_ABSENT, result = tostring(g.lastSendResult),
        sent = g.sent or 0, received = g.received or 0, dropped = g.dropped or 0 })
        .. (g.holdNow and Fmt(L.PROBE_WAITS, { why = g.holdNow }) or ""))
      Util.Print(Fmt(L.PROBE_LISTED, { sent = g.listSent or 0, received = g.listReceived or 0, dropped = g.listDropped or 0,
        usent = g.unlistSent or 0, ureceived = g.unlistReceived or 0, udropped = g.unlistDropped or 0 }))
    end
    if out.guild and out.guild.health then
      local h = G and G.Health and G.Health()
      if h and h.text then Util.Print(Fmt(L.PROBE_GUILDBOOK, { text = h.text }) .. (h.detail and (" (" .. h.detail .. ")") or "")) end
    end
    Util.Print(L.PROBE_SAVED)
  end
  return out
end

---------------------------------------------------------------------------
-- 2.0.0 face: "/dn probe faces": which pictures of a race this client has (the sheet of the old character creation, the
-- race atlases) and what GetPlayerInfoByGUID says about players never seen. Asked twice (the client may have to fetch
-- them first: again after Probe.FACE_WAIT seconds). DeathNoteDB.probe.faces; no name and no GUID is stored.
---------------------------------------------------------------------------
Probe.FACE_WAIT = 4
Probe.FACE_RACES = { "Human", "Dwarf", "NightElf", "Gnome", "Draenei", "Orc", "Scourge", "Tauren", "Troll", "BloodElf", "Skyborne" }

-- kind of a value, never the value: "<secret>", "nil", "empty", "text", else its type
local function kindOf(v)
  if IsSecret(v) then return "<secret>" end
  if v == nil then return "nil" end
  if type(v) == "string" then return v == "" and "empty" or "text" end
  return type(v)
end
-- class, race and sex are no secret of a person here: plain values stay; the name only as its kind
local function guidAnswer(guid)
  local fn = rawget(_G, "GetPlayerInfoByGUID")
  if type(fn) ~= "function" then return { api = false } end
  local ok, _, class, _, race, sex, name = pcall(fn, guid)
  if not ok then return { error = true } end
  return { class = S(class) or "nil", race = S(race) or "nil", sex = S(sex) or "nil", name = kindOf(name) }
end
-- players the client never saw: the ids right after my own (the same realm, other people)
local function strangers()
  local out = {}
  local guid = Call(rawget(_G, "UnitGUID"), "player")
  if IsSecret(guid) or type(guid) ~= "string" then return out end
  local head, id = guid:match("^(Player%-%d+%-)(%x+)$")
  local n = id and #id <= 8 and tonumber(id, 16)
  if not n then return out end
  for i = 1, 3 do out[i] = head .. ("%08X"):format((n + i) % 4294967296) end
  return out
end
local function fullAnswer(a) return type(a.race) == "string" and a.race ~= "nil" and a.race ~= "<secret>" and type(a.sex) == "number" end

function Probe.Faces()
  local db = ns.Store and ns.Store.DB()
  local Look = ns.Look
  if not (db and Look and Look.FaceProof) then return nil end
  local out = { t = time(), guid = {}, races = {} }
  local p = Look.FaceProof(true)
  out.sheet, out.real, out.bogus, out.atlasApi = p.sheet or false, S(p.real), S(p.bogus), p.atlas
  local found, all, missing = 0, 0, {}
  for _, race in ipairs(Probe.FACE_RACES) do
    for sex = 2, 3 do
      all = all + 1
      local name = Look.RaceAtlas(race, sex)
      out.races[race .. sex] = name or false
      if name then found = found + 1 else missing[#missing + 1] = race .. sex end
    end
  end
  out.atlas = found
  -- players of my book by GUID (seen once), then strangers
  local asked = {}
  local n = 0
  for _, e in pairs(type(db.enemies) == "table" and db.enemies or {}) do
    if type(e) == "table" and type(e.guid) == "string" and not IsSecret(e.guid) then
      n = n + 1
      asked[#asked + 1] = { guid = e.guid, who = "book" }
      if n >= 3 then break end
    end
  end
  for _, g in ipairs(strangers()) do asked[#asked + 1] = { guid = g, who = "stranger" } end
  for i, a in ipairs(asked) do out.guid[i] = { who = a.who, first = guidAnswer(a.guid) } end
  if type(db.probe) ~= "table" then db.probe = {} end
  db.probe.faces = out
  -- technical lines, no translation (as the other probes)
  local function ans(a) return a == nil and "-" or ("%s/%s/%s"):format(tostring(a.set), tostring(a.id), tostring(a.file)) end
  Util.Print(("probe faces: sheet %s (set/id/file: real %s, bogus %s) · atlas api %s, pictures %d of %d%s"):format(
    tostring(out.sheet), ans(p.real), ans(p.bogus), tostring(out.atlasApi), found, all,
    #missing > 0 and found > 0 and (" (missing " .. table.concat(missing, ", ") .. ")") or ""))
  local function count(key)
    local book, bookAll, str, strAll = 0, 0, 0, 0
    for _, g in ipairs(out.guid) do
      local full = g[key] and fullAnswer(g[key])
      if g.who == "book" then bookAll = bookAll + 1; if full then book = book + 1 end
      else strAll = strAll + 1; if full then str = str + 1 end end
    end
    return ("race and sex by GUID: book %d of %d, never seen %d of %d"):format(book, bookAll, str, strAll)
  end
  Util.Print("probe faces: " .. count("first"))
  local T = rawget(_G, "C_Timer")
  if type(T) == "table" and T.After and #asked > 0 then
    T.After(Probe.FACE_WAIT, function()
      for i, a in ipairs(asked) do out.guid[i].again = guidAnswer(a.guid) end
      Util.Print(("probe faces, after %d s: "):format(Probe.FACE_WAIT) .. count("again") .. ". " .. ns.L.PROBE_SAVED)
    end)
  end
  return out
end

-- Compact, sanitized record of one death (all stages).
function Probe.DeathRecord(p, result, journal, evidence, suspects)
  local rec = { t = p.t or (journal and journal.t), tries = p.tries, openWorld = p.openWorld, duel = p.duel, stages = {} }
  for _, ev in ipairs(evidence or p.evidence or {}) do
    rec.stages[#rec.stages + 1] = { stage = ev.stage, ok = ev.ok, why = ev.why, stale = ev.stale, id = ev.id,
      n = ev.sources and #ev.sources or 0, raw = S(ev.raw, 1) }
  end
  local sus = suspects or p.suspects
  if sus then
    rec.targeters, rec.recent = {}, {}
    for _, s in ipairs(sus.targeters or {}) do rec.targeters[#rec.targeters + 1] = { key = s.key, ago = s.ago } end
    for _, s in ipairs(sus.recent or {}) do rec.recent[#rec.recent + 1] = { key = s.key, ago = s.ago } end
  end
  if result then
    rec.result = { kind = result.kind, killer = result.killerKey, sure = result.sure, source = result.source,
      others = S(result.others), candidates = S(result.candidates) }
  end
  return rec
end

-- Called by Attribution after each death when settings.debug is on: ring buffer of the last 5.
function Probe.RecordDeath(p, result, journal)
  local db = ns.Store and ns.Store.DB()
  if not db then return end
  if type(db.probe) ~= "table" then db.probe = {} end
  if type(db.probe.deaths) ~= "table" then db.probe.deaths = {} end
  local list = db.probe.deaths
  table.insert(list, 1, Probe.DeathRecord(p, result, journal, p.evidence, p.suspects))
  while #list > MAX_DEATHS do table.remove(list) end
end
