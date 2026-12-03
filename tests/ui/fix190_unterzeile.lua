-- 1.9.0 fixer (D1): in every list of the book the sub line (and the mark or row word at its right) belongs to its own
-- name: it stands nearer to the name above it than to the next row's name, inside its row, and off the ruled lines of
-- the page (row top +21.25 and +43.25, the same in all four covers). Before, the sub line stood 1 below the row's
-- bottom edge: 10 below its own name and 2 above the next one (in the client 15.2 and 2.0).
-- Every kind of list: Wanted (players, guilds, seen), Unsolved (open, filed), Death Log, Bounties (posted, claims,
-- cashed), Guild & Friends (hit list, by killer, by guildmate), Rap Sheet (victims, ranking); in all four covers and
-- in clients whose fonts differ (Latin, Cyrillic, Korean, Chinese), with names in Cyrillic, Chinese and Korean.
-- Boxes from the UI mock (line height 1.10 x size); the image tool measures the real fonts (report fixer-durchsicht2).
-- Usage: luajit tests/ui/fix190_unterzeile.lua <project> [code ...]. All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local CODES = {}
for i = 2, #arg do CODES[#CODES + 1] = arg[i] end
if #CODES == 0 then CODES = { "deDE", "enUS", "ruRU", "koKR", "zhCN", "zhTW", "plPL" } end
local THEMES = { "notebook", "harbor", "parchment", "trade" }
local LINES = { 21.25, 43.25 }

local function measure(W, where, rows)
  local BM = W.BM
  local seen = 0
  for i, r in ipairs(rows) do
    local l, b, rr, t = BM.RectUI(r)
    local s = (t - b) / 42
    local _, nb, _, nt = BM.RectUI(r.name)
    local parts = {}
    if r.sub:IsVisible() and (r.sub._text or "") ~= "" then parts[#parts + 1] = r.sub end
    if r.mark:IsVisible() and (r.mark._text or "") ~= "" then parts[#parts + 1] = r.mark end
    if r.take:IsVisible() then parts[#parts + 1] = r.take.text end
    if #parts > 0 and nb then
      seen = seen + 1
      local top, bot = -math.huge, math.huge
      for _, p in ipairs(parts) do
        local _, pb, _, pt = BM.RectUI(p)
        top, bot = math.max(top, pt), math.min(bot, pb)
        check(where .. ": Unterzeile in der Zeile, nicht abgeschnitten (" .. tostring(r.name._text) .. ")",
          pb >= b - 0.5 and pt <= t + 0.5, ("%.1f..%.1f in %.1f..%.1f"):format(pb, pt, b, t))
        for _, ly in ipairs(LINES) do
          local y = t - ly * s
          check(where .. ": nichts kreuzt die Linie +" .. ly .. " (" .. tostring(p._text) .. ")", not (pb < y and y < pt),
            ("%.1f..%.1f, Linie %.1f"):format(pb - t, pt - t, y - t))
        end
      end
      -- the next row's name: the real one below, else where it would stand
      local nextTop = nt - 44 * s
      local nx = rows[i + 1]
      if nx and nx.name then
        local _, _, _, t2 = BM.RectUI(nx.name)
        local _, _, _, rt2 = BM.RectUI(nx)
        if t2 and math.abs((t - rt2) - 44 * s) < 0.5 then nextTop = t2 end
      end
      local own, nextGap = nb - top, bot - nextTop
      check(where .. ": Unterzeile naeher am eigenen Namen als am naechsten (" .. tostring(r.name._text) .. ")",
        own < nextGap and own > -0.5, ("eigen %.1f, naechster %.1f"):format(own, nextGap))
    end
  end
  check(where .. ": Liste mit Unterzeilen gezeigt", seen > 0, seen)
end

local function data(W)
  local ns, AM, t = W.ns, W.AM, _G.time()
  local S = ns.Store
  local people = { { "Maximilianus", "Wunderkammer" }, { "Дмитрий", "Волков" }, { "王小明", "李" }, { "김철수", "박" },
    { "Bartholomaeus", "Donnerschlag" }, { "Grimwald", "Ashbrand" } }
  for i, p in ipairs(people) do
    S.AddManual(p[1], p[2])
    W.kill(p[1], p[2], t - 600 * i)
    local e = S.Get(p[1] .. "-" .. p[2])
    if e then e.guild = i % 2 == 0 and "Die Schlaechter von Sturmwind" or "Silberhain" end
  end
  if ns.Feud and ns.Feud.Touched then ns.Feud.Touched() end
  S.AddAttack({ name = "Verdacht", surname = "Ling", guid = "Player-93-VL", class = "MAGE", level = 40 }, { t = t - 30, zone = "Z" })
  S.AddAttack({ name = "Сергей", surname = "Ling", guid = "Player-93-SL", class = "MAGE", level = 40 }, { t = t - 40, zone = "Z" })
  local db = S.DB()
  -- the journal: an open case (two candidates) and two deaths by a known killer
  for i, k in ipairs({ "Maximilianus-Wunderkammer", "Дмитрий-Волков" }) do
    S.RecordDeath({ t = t - 300 * i, zone = "Schlingendorntal", kind = "pvp", me = "Ich Selbst", counted = true, killerKey = k,
      candidates = {} })
  end
  S.RecordDeath({ t = t - 20, zone = "Ödland", kind = "pvp", me = "Ich Selbst", counted = true,
    candidates = { "Verdacht-Ling", "Сергей-Ling" } })
  db.expired = db.expired or {}
  db.expired["Konstantinos-Abendroete"] = { name = "Konstantinos", surname = "Abendroete", display = "Konstantinos Abendroete",
    suspected = 2, status = "suspect", deaths = {}, expiredAt = t - 86400 }
  -- seen
  for i, p in ipairs({ { "Feinda", "Ast" }, { "Ёжик", "Туманов" }, { "李四", "王" }, { "이영희", "최" } }) do
    ns.Tracker.NoteSeen({ key = p[1] .. "-" .. p[2], name = p[1], surname = p[2], class = "ROGUE", level = 60 }, t - i)
  end
  -- guild and friends
  local P = W.P
  W.gmsg(P.EncodeKill({ key = "Maximilianus-Wunderkammer", display = "Maximilianus Wunderkammer", class = "MAGE", level = 60,
    zone = "Schlingendorntal", t = t - 30, victim = "Kollege Langername" }, "K"))
  W.gmsg(P.EncodeKill({ key = "Ольга-Петрова", display = "Ольга Петрова", class = "MAGE", level = 60, zone = "Z", t = t - 40,
    victim = "Kollege Langername" }, "K"))
  for i = 1, 3 do
    W.gmsg(P.EncodeHunt({ key = "Ziel" .. string.char(64 + i) .. "-Wunderkammer", display = "Ziel" .. string.char(64 + i) .. " Wunderkammer",
      class = "ROGUE", level = 55 + i, t = t - 86400 * i, by = "Kollege Langername", why = "Camps the road" }))
  end
  -- bounties: posted, a claim of mine, cashed (heard)
  W.bounty("Grimwald-Ashbrand", "Berta", 50)
  W.bounty("Дмитрий-Волков", "Carla", 120)
  local list = ns.Claim.Earned()
  table.insert(list, 1, { key = "Grimwald-Ashbrand", name = "Grimwald Ashbrand", owner = "Berta Wurst", char = ns.Util.PlayerFullName(),
    t = t - 100, g = 50, via = "guild", state = "sent", at = t - 100 })
  local d = ns.Payday.DB()
  table.insert(d.heard, { key = "王小明-李", name = "王小明 李", by = "Dora Wurst", t = t - 50, g = 70, owner = "Berta Wurst", n = 1,
    via = "guild", at = t - 50 })
  -- rap sheet: victims, ranking
  local me = AM.units.player.guid
  for i, p in ipairs({ { "Wilmwardwulf", "Mummelwammer" }, { "Борис", "Годунов" }, { "박지성", "김" } }) do
    local g = "Player-93-R" .. i
    AM.AddEnemy("nameplate1", { name = p[1], surname = p[2], level = 50, guid = g, class = "WARLOCK" })
    AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
    AM.FireEvent("PARTY_KILL", me, g); AM.Advance(700)
  end
  db.ranking = db.ranking or {}
  db.ranking.rows = {
    ["anna ast"] = { name = "Anna Ast", tier = 10, path = "j", total = 1600, notch = 1, t = t - 60, src = "guild" },
    ["вера"] = { name = "Вера Белова", tier = 4, path = "e", total = 60, notch = 0, t = t - 60, src = "friends" },
  }
  W.tick(1); W.settle()
end

for _, theme in ipairs(THEMES) do
  for _, code in ipairs(CODES) do
    local W = X.world(code, { db = { settings = { ui = { theme = theme } } } })
    W.BM.measure = true
    local ns = W.ns
    check(code .. " " .. theme .. ": Einband aktiv", ns.Theme.id == theme, ns.Theme.id)
    data(W)
    W.open()
    local UI, FD, BU = ns.UI, ns.FeudUI, ns.BountyUI
    local function go(name, f)
      f(); W.tick(); W.settle(); ns.UI.Refresh(); W.tick()
      measure(W, code .. " " .. theme .. " " .. name, W.rows())
    end
    go("Gesucht Spieler", function() UI.SetFilter("wanted"); FD.SetView("players") end)
    go("Gesucht Gilden", function() FD.SetView("guilds") end)
    go("Gesucht Gilden offen", function() FD.opened["Silberhain"] = true end)
    go("Gesucht Gesehen", function() FD.SetView("seen") end)
    go("Zu klaeren offen", function() FD.SetView("players"); UI.SetFilter("open"); FD.SetOpenView("open") end)
    go("Zu klaeren abgelegt", function() FD.SetOpenView("filed") end)
    go("Todesjournal", function() FD.SetOpenView("open"); UI.SetFilter("journal") end)
    go("Kopfgeld Ausgelobt", function() UI.SetFilter("bounty"); BU.SetView("posted") end)
    go("Kopfgeld Ansprueche", function() BU.SetView("claims") end)
    go("Kopfgeld Kassiert", function() BU.SetView("cashed") end)
    go("Gilde Abschussliste", function() UI.SetFilter("guild"); UI.SetGuildView("hunt") end)
    go("Gilde nach Taeter", function() UI.SetGuildView("enemy") end)
    go("Gilde nach Kollege", function() UI.SetGuildView("member") end)
    go("Strafregister Opfer", function() UI.ShowRecord(); UI.SetRecordList("victims") end)
    go("Strafregister Rangliste", function() UI.SetRecordList("ranking") end)
    local n, first = W.errs()
    check(code .. " " .. theme .. ": keine Fehler", n == 0, first)
  end
end
X.done("fix190 Unterzeile")
