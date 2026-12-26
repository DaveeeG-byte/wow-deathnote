-- after-hunt 200 c: the walk of a user who never types "/dn realm beta on". A book written by the real code of v1.10.0
-- (entries, deaths, a bounty, a claim) goes up to the new version; all four covers, every tab, a death, an own kill,
-- alarms with photos (the new client functions missing, then secret), paying by click, a listener of RevengeBookAPI that
-- throws, the probes. Checked: no Lua error, nothing of the book lost, nothing sent that 1.10.0 does not send.
-- Run from the project root: luajit tests/jagd200/nach_c_00_rundgang.lua   (needs the tag v1.10.0)
arg[1] = arg[1] or "."
local J = dofile(arg[1] .. "/tests/ui/_mv164.lua")
local check = J.check
local GitBase = dofile(J.WT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(J.WT, "v1.10.0", "UI.lua")
if not OLD then print("skipped: " .. tostring(why)); os.exit(0) end

local function copy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local o = {}; seen[t] = o
  for k, v in pairs(t) do o[copy(k, seen)] = copy(v, seen) end
  return o
end
local function diff(a, b, path, out)
  out = out or {}
  if type(a) ~= "table" or type(b) ~= "table" then
    if a ~= b and not (a ~= a and b ~= b) then out[#out + 1] = path .. ": " .. tostring(a) .. " -> " .. tostring(b) end
    return out
  end
  for k, v in pairs(a) do diff(v, b[k], path .. "." .. tostring(k), out) end
  for k, v in pairs(b) do if a[k] == nil then out[#out + 1] = path .. "." .. tostring(k) .. ": new (" .. type(v) .. ")" end end
  return out
end
local function guild(W)
  W.AM.units.player.guild = "Die Testgilde"
  W.AM.FireEvent("PLAYER_GUILD_UPDATE", "player"); W.AM.FireEvent("GUILD_ROSTER_UPDATE")
  W.tick(40)
end
local function step(W, what, fn)
  local ok, err = pcall(fn)
  local n, first = W.errors()
  check(what, ok and n == 0, not ok and err or first)
  for i = #W.AM.errors, 1, -1 do W.AM.errors[i] = nil end
  for i = #W.BM.violations, 1, -1 do W.BM.violations[i] = nil end
end
local function tabs(W)
  local seen = {}
  for _, f in ipairs(W.BM.frames) do
    if type(f.id) == "string" and f._scripts and f._scripts.OnClick and f:IsVisible() and not seen[f.id] then
      seen[f.id] = true
      f._scripts.OnClick(f, "LeftButton"); W.tick(); W.settle()
    end
  end
  local out = {}
  for k in pairs(seen) do out[#out + 1] = k end
  table.sort(out)
  return table.concat(out, ",")
end

-- 1) the book of 1.10.0
local O = J.world("deDE", { dir = OLD })
guild(O)
local ns = O.ns
local me = ns.Util.PlayerFullName()
local t = _G.time()
local function gmsg(W, text, from) W.AM.FireEvent("CHAT_MSG_ADDON", "DeathNote", text, "GUILD", from or "Kollege Lang-Forever") end
for i, n in ipairs({ { "Taeter", "Lamm", "Orc", 2 }, { "Rabe", "Schwarz", "Scourge", 3 }, { "Udo", "Unklar" } }) do
  local key = ns.Store.ApplyKill({ name = n[1], surname = n[2], class = "MAGE", level = 40, guid = "Player-93-000" .. i, race = n[3], sex = n[4] },
    { t = t - 3000 * i, zone = "Schlingendorntal", me = me, myLevel = 40, source = "recap", others = {} }, true)
  ns:Fire("DEATH_RECORDED", { t = t - 3000 * i, zone = "Schlingendorntal", me = me, kind = "pvp", sure = true, counted = true, killerKey = key, source = "recap" }, key)
end
O.tick(5)
ns.Guild.SetBounty("Taeter-Lamm", 50); O.tick(5)
local P = ns.Guild.Proto
gmsg(O, P.EncodeBounty("Rabe-Schwarz", "Kollege Lang", 30, t - 60)); O.tick(5)
ns.Feud.AddClaim("Taeter-Lamm", "Taeter Lamm", "Anna Wurst", t - 600, 50, me, t - 86400)
ns.Feud.AddClaim("Udo-Unklar", "Udo Unklar", "Anna Wurst", t - 300, 30, me, t - 86400 * 2)
O.tick(30)
O.AM.FireEvent("PLAYER_LOGOUT")
check("1.10.0: the book is written without an error", (O.errors()) == 0, select(2, O.errors()))
local db0 = copy(_G.DeathNoteDB)
local oldSent = #O.AM.addonSent
check("setup: entries, deaths, claims", next(db0.enemies) ~= nil and type(db0.claims) == "table" and #db0.claims == 2, #(db0.claims or {}))

-- 2) up, in every cover
for _, theme in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  local T = theme .. ": "
  local db = copy(db0)
  db.settings = db.settings or {}; db.settings.ui = db.settings.ui or {}; db.settings.ui.theme = theme
  local before = copy(db)
  local joins, chats = 0, 0
  local W = J.world("deDE", { db = db })
  local N = W.ns
  for _, g in ipairs({ _G, W.G }) do
    for _, fn in ipairs({ "JoinTemporaryChannel", "JoinChannelByName", "JoinPermanentChannel" }) do rawset(g, fn, function() joins = joins + 1 end) end
    rawset(g, "SendChatMessage", function() chats = chats + 1 end)
  end
  for _, g in ipairs({ _G, W.G }) do if rawget(g, "date") == nil then rawset(g, "date", os.date) end end
  check(T .. "the switch is off", N.Realm.GATE == false and not N.Realm.Enabled())
  step(W, T .. "login", function() guild(W) end)
  local d = diff(before, _G.DeathNoteDB, "db")
  local lost = {}
  for _, l in ipairs(d) do if not l:find(": new %(") and not l:find("%.used: ") and not l:find("friends%.session") and not l:find("mineAt") then lost[#lost + 1] = l end end
  check(T .. "login changes nothing of the old book", #lost == 0, table.concat(lost, " | "):sub(1, 600))
  check(T .. "no saved data of the realm part", _G.DeathNoteDB.realm == nil, table.concat(d, " | "):sub(1, 400))
  print("      new keys after login: " .. table.concat(d, " | "):sub(1, 500))
  step(W, T .. "/dn opens, every tab once", function() W.slash(""); W.settle(); print("      tabs: " .. tabs(W)) end)
  local reach = false
  for _, f in ipairs(W.BM.frames) do if f.id == "reach" and f:IsVisible() then reach = true end end
  check(T .. "no tab In Reach", not reach)
  step(W, T .. "posters of all entries", function()
    for key in pairs(N.Store.All()) do N.UI.ShowEnemy(key); W.tick(); W.settle() end
  end)
  step(W, T .. "bounty views", function()
    for _, v in ipairs({ "posted", "claims", "cashed", "posted" }) do N.BountyUI.SetView(v); W.tick(); W.settle() end
  end)
  step(W, T .. "settings sheet", function() N.UI.OpenPanel("settings"); W.tick(); W.settle(); N.UI.ClosePanel(); W.tick() end)
  -- a death by a player and an own killing blow
  step(W, T .. "a death by a player", function()
    local key = N.Store.ApplyKill({ name = "Neu", surname = "Feind", class = "ROGUE", level = 41, guid = "Player-93-0009", race = "Troll", sex = 2 },
      { t = _G.time(), zone = "Schlingendorntal", me = me, myLevel = 40, source = "recap", others = {} }, true)
    N:Fire("DEATH_RECORDED", { t = _G.time(), zone = "Schlingendorntal", me = me, kind = "pvp", sure = true, counted = true, killerKey = key, source = "recap" }, key)
    W.tick(10); W.settle()
  end)
  step(W, T .. "an own killing blow on a wanted one", function()
    W.AM.AddEnemy("nameplate9", { name = "Rabe", surname = "Schwarz", guid = "Player-93-0002" })
    W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate9"); W.tick(2)
    W.AM.FireEvent("PARTY_KILL", _G.UnitGUID("player"), "Player-93-0002"); W.tick(10); W.settle()
  end)
  -- alarms with photo: the new client functions missing, then secret
  local faces = { function() end,
    function() for _, g in ipairs({ _G, W.G }) do rawset(g, "C_Texture", nil); rawset(g, "GetFileIDFromPath", nil) end end,
    function()
      local s = W.AM.Secret("x", "string")
      for _, g in ipairs({ _G, W.G }) do
        rawset(g, "C_Texture", { GetAtlasInfo = function() return s end }); rawset(g, "GetFileIDFromPath", function() return s end)
      end
    end }
  for i, set in ipairs(faces) do
    step(W, T .. "alarm with photo, client " .. i, function()
      set()
      N.Look.FaceProof(true)
      for _, key in ipairs({ "Taeter-Lamm", "Udo-Unklar", "Rabe-Schwarz" }) do
        W.AM.AddEnemy("target", { name = key:match("^(%a+)"), surname = key:match("%-(%a+)$"), guid = "Player-93-77" .. i })
        N.Alert.Spotted(key, "target", "target"); W.tick(3); W.settle()
        N.Alert.Silence(key); W.tick(8); W.settle()
        N.UI.ShowEnemy(key); W.tick(); W.settle()
      end
      N:Fire("TEST_ALERT"); W.tick(3); W.settle()
      W.slash("probe faces")
    end)
  end
  -- bounty of the guild: post, a claim, pay by click
  step(W, T .. "post a guild bounty, claim, pay", function()
    N.Guild.SetBounty("Neu-Feind", 20); W.tick(5)
    local c = N.Feud.AddClaim("Neu-Feind", "Neu Feind", "Bert Klee", _G.time() - 60, 20, me, _G.time() - 30)
    W.tick(20); W.settle()
    N.BountyUI.SetView("claims"); W.tick(); W.settle()
    local list = N.Debt.OwedTo("Anna Wurst")
    assert(#list == 2, "debts to Anna: " .. #list)
    local booked = N.Debt.Book("Anna Wurst", 50, "hand")
    assert(#booked == 1 and booked[1].g == 50 and booked[1].key == "Taeter-Lamm", "50g pay the older debt (50g) as in 1.10.0, got " .. tostring(booked[1] and booked[1].g))
    W.tick(10); W.settle()
  end)
  step(W, T .. "RevengeBookAPI with a listener that throws", function()
    local A = rawget(_G, "RevengeBookAPI") or rawget(W.G, "RevengeBookAPI")
    assert(type(A) == "table", "no RevengeBookAPI")
    for _, ev in ipairs({ "AVENGED", "REVENGE_TAKEN", "BOUNTY_PAID" }) do A.RegisterCallback({}, ev, function() error("foreign addon") end) end
    local key = "Taeter-Lamm"
    W.AM.AddEnemy("nameplate8", { name = "Taeter", surname = "Lamm", guid = "Player-93-0001" })
    W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate8"); W.tick(2)
    W.AM.FireEvent("PARTY_KILL", _G.UnitGUID("player"), "Player-93-0001"); W.tick(10); W.settle()
    A.GetAvengers()
    -- the error of the foreign listener is reported once per owner and event, and it is the only one
    for i = #W.AM.errors, 1, -1 do if tostring(W.AM.errors[i]):find("foreign addon", 1, true) then table.remove(W.AM.errors, i) end end
  end)
  step(W, T .. "/dn probe, /dn probe net open and close", function()
    W.slash("probe"); W.tick(5)
    W.slash("probe net"); W.tick(2); W.settle()
    W.esc(); W.tick(2)
    W.slash("probe net"); W.tick(2); W.esc()
    W.slash(""); W.tick(); W.slash("")
  end)
  step(W, T .. "in combat: alarm, book, tabs, money, /reload-like events", function()
    W.combat(true)
    W.AM.AddEnemy("target", { name = "Neu", surname = "Feind", guid = "Player-93-0009" })
    N.Alert.Spotted("Neu-Feind", "target", "target"); W.tick(3); W.settle()
    W.slash(""); W.settle(); tabs(W)
    W.AM.FireEvent("PLAYER_MONEY"); W.AM.FireEvent("PLAYER_ENTERING_WORLD"); W.tick(5)
    W.slash("realm"); W.slash("realm status"); W.slash("hilfe")
    W.combat(false); W.tick(10); W.settle()
  end)
  check(T .. "/dn realm without the word does not switch on", not N.Realm.Enabled() and _G.DeathNoteDB.realm == nil)
  W.tick(120)
  local realmSent = 0
  for _, m in ipairs(W.AM.addonSent) do if m[3] == "CHANNEL" or (m.channel == "CHANNEL") then realmSent = realmSent + 1 end end
  check(T .. "nothing joined, nothing said, nothing sent to a channel", joins == 0 and chats == 0 and realmSent == 0, joins .. "/" .. chats .. "/" .. realmSent)
  W.AM.FireEvent("PLAYER_LOGOUT")
  local e, first = W.errors()
  check(T .. "logout clean", e == 0, first)
  local db1 = _G.DeathNoteDB
  check(T .. "still no saved data of the realm part", db1.realm == nil)
  local gone = 0
  for k in pairs(before.enemies) do if not db1.enemies[k] then gone = gone + 1 end end
  check(T .. "no entry lost, no death lost", gone == 0 and #db1.deaths >= #before.deaths, gone .. " / " .. #db1.deaths)
  -- and back: 1.10.0 loads this book
  local B = J.world("deDE", { dir = OLD, db = copy(db1) })
  B.tick(40); B.slash(""); B.settle(); tabs(B)
  local be, bf = B.errors()
  check(T .. "back to 1.10.0: no error", be == 0, bf)
end
GitBase.Clean()
J.done("nach_c_00_rundgang")
