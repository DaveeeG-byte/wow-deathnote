-- 1.9.0 fixer (D2): one rule in every tab: the words that switch the view stand at the top of the left page, the words
-- that narrow the list (filter, sorting, source) at its foot. Wanted had its views "Players · Guilds · Seen" at the
-- bottom left (the least visible place of the book) and its filter and sorting at the top right. Every tab with its
-- views and narrowing words; nothing overlaps the search field; "Clear list" stays under the view Seen. 1.9.0 package 3:
-- Unsolved and Filed away are views of the Death Log, its "Players · All · Causes" stand at the foot.
-- Usage: luajit tests/ui/fix190_ansichten.lua <project>. Names made up.
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1
  else bad = bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local function world(code)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code
  local files = {}
  for _, f in ipairs(AM.Files()) do files[#files + 1] = f end
  files[#files + 1] = "Share.lua"
  local ns = AM.Load({ noLogin = true, files = files, before = function()
    AM.units.player.guild = "Die Testgilde"
    _G.C_FriendList = {
      GetNumFriends = function() return 1 end,
      GetFriendInfoByIndex = function(i) if i == 1 then return { name = "Fritz Frei", connected = true } end end,
      ShowFriends = function() end,
    }
  end })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua", "FeudUI.lua", "BountyUI.lua" }) do
    BM.Load(ADDON .. "/" .. f, ns)
  end
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  local W = { AM = AM, BM = BM, ns = ns }
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  W.tick(30); W.settle()
  return W
end

for _, code in ipairs({ "deDE", "enUS", "ruRU", "frFR", "koKR" }) do
  local W = world(code)
  local ns, BM = W.ns, W.BM
  local t = _G.time()
  local S = ns.Store
  for i, p in ipairs({ { "Maximilianus", "Wunderkammer" }, { "Bartholomaeus", "Donnerschlag" } }) do
    S.AddManual(p[1], p[2])
    S.ApplyKill({ name = p[1], surname = p[2], class = "MAGE", level = 60, guid = "Player-93-" .. p[1] }, { t = t - 600 * i, zone = "Z", source = "recap" }, true)
    S.Get(p[1] .. "-" .. p[2]).guild = "Silberhain"
    S.RecordDeath({ t = t - 600 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = p[1] .. "-" .. p[2], candidates = {} })
  end
  ns.Feud.Touched()
  ns.Tracker.NoteSeen({ key = "Feinda-Ast", name = "Feinda", surname = "Ast", class = "ROGUE", level = 60 }, t - 5)
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  local K = ns.UI.Kit
  local _, LP = K.Frames()
  local _, lb, _, lt = BM.RectUI(LP)
  local function top(f) local _, b, _, tt = BM.RectUI(f); return tt and (lt - tt) < 40, tt and (lt - tt) end
  local function foot(f) local _, b = BM.RectUI(f); return b and (b - lb) < 60, b and (b - lb) end
  local function views(where, f)
    check(code .. " " .. where .. ": Ansichten sichtbar", f and f:IsVisible())
    if f and f:IsVisible() then
      local y, d = top(f)
      check(code .. " " .. where .. ": Ansichten oben", y, d)
      if LP.search:IsVisible() then
        local _, _, sr = BM.RectUI(LP.search)
        local vl = math.huge
        for _, b in ipairs(f.items or {}) do if b:IsVisible() then vl = math.min(vl, (BM.RectUI(b))) end end
        check(code .. " " .. where .. ": Ansichten rechts vom Suchfeld, ohne Ueberlappung", sr <= vl + 0.5, ("%.1f > %.1f"):format(sr, vl))
      end
    end
  end
  local function narrow(where, f, name)
    if f and f:IsVisible() then
      local y, d = foot(f)
      check(code .. " " .. where .. ": " .. name .. " unten", y, d)
    end
  end
  local function go(where, fn, v, extra)
    fn(); W.tick(); W.settle()
    views(where, v())
    narrow(where, LP.filter, "Filter"); narrow(where, LP.sort, "Sortierung")
    narrow(where, LP.srcs, "Quelle"); narrow(where, LP.rsrcs, "Quelle Rangliste")
    if extra then extra() end
  end
  local FD, UI = ns.FeudUI, ns.UI
  go("Gesucht Spieler", function() UI.SetFilter("wanted"); FD.SetView("players") end, function() return LP.fdWanted end, function()
    check(code .. " Gesucht: Filter und Sortierung da", LP.filter:IsVisible() and LP.sort:IsVisible())
  end)
  go("Gesucht Gilden", function() FD.SetView("guilds") end, function() return LP.fdWanted end)
  go("Gesucht Gesehen", function() FD.SetView("seen") end, function() return LP.fdWanted end, function()
    check(code .. " Gesehen: Liste leeren erreichbar, unten", LP.fdSeenClear:IsVisible() and (foot(LP.fdSeenClear)))
  end)
  S.DB().expired = { ["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2,
    status = "suspect", deaths = {}, expiredAt = t - 86400 } }
  S.RecordDeath({ t = t - 20, zone = "Z", kind = "pvp", me = "Ich", counted = true, candidates = { "Maximilianus-Wunderkammer" } })
  -- 1.9.0 package 3: Zu klären is a view of the Death Log: "Deaths · Unsolved · Filed away" at its top; "Players · All
  -- · Causes" narrow the deaths at the foot
  go("Todesjournal > Zu klaeren", function() FD.SetView("players"); UI.SetFilter("open") end, function() return LP.jviews end)
  go("Todesjournal > Abgelegt", function() FD.SetOpenView("filed") end, function() return LP.jviews end)
  go("Todesjournal > Tode", function() UI.SetFilter("journal") end, function() return LP.jviews end, function()
    check(code .. " Tode: Spieler · Alles · Ursachen da", ns.FatesUI.views and ns.FatesUI.views:IsVisible())
    narrow("Todesjournal > Tode", ns.FatesUI.views, "Spieler · Alles · Ursachen")
  end)
  go("Kopfgeld", function() UI.SetFilter("bounty") end, function() return LP.buViews end)
  go("Gilde", function() UI.SetFilter("guild"); UI.SetGuildView("enemy") end, function() return LP.views end)
  go("Strafregister", function() UI.ShowRecord() end, function() return LP.rviews end)
  check(code .. ": keine Fehler", #W.AM.errors + #BM.violations == 0, W.AM.errors[1] or BM.violations[1])
end
io.write(("fix190 Ansichten: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad == 0 and 0 or 1)
