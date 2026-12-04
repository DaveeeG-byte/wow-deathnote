-- 1.9.0 package 3: "Unsolved" is no tab of its own any more but a view of the Death Log. The band carries what really
-- stands there (five tabs with BountyUI.lua, four without; one rule: GF.InBand, the row of 1.8.0 again); the Death Log
-- shows "Deaths · Unsolved · Filed away" at its top right (Filed away only while something is filed) and "Players · All
-- · Causes" at its foot; the open cases count in red on the tab Death Log (its tooltip says both numbers) and on the
-- word Unsolved; a death with an open case leads to its case; the empty view says in two sentences what lands there and
-- what you do then; every old way in (UI.SetFilter("open"), the death's notice, the claims before the restart, "?")
-- leads into the view. With and without the new files of 1.9.0 (BountyUI.lua, Payday.lua, Ranking.lua: an update while
-- the game ran, /reload only), in 21 languages without overlap. Names made up.
-- Usage: luajit tests/ui/zk190_ansicht.lua <project>
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1
  else bad = bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local NEW190 = { ["BountyUI.lua"] = true, ["Payday.lua"] = true, ["Ranking.lua"] = true }
local function world(code, without)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code
  local files = {}
  for _, f in ipairs(AM.Files()) do if not (without and NEW190[f]) then files[#files + 1] = f end end
  files[#files + 1] = "Share.lua"
  local ns = AM.Load({ noLogin = true, files = files, before = function()
    AM.units.player.guild = "Die Testgilde"
  end })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua",
                       "FeudUI.lua", "BountyUI.lua" }) do
    if not (without and NEW190[f]) then BM.Load(ADDON .. "/" .. f, ns) end
  end
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  local W = { AM = AM, BM = BM, ns = ns }
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  W.tick(30); W.settle()
  return W
end

-- a book: two killers with a death each, one death with an unclear killer (two candidates), one suspect (a death of his
-- that is not sure), one old suspicion filed away
local function fill(W, opts)
  opts = opts or {}
  local ns, t = W.ns, _G.time()
  local S = ns.Store
  for i, p in ipairs({ { "Maximilianus", "Wunderkammer" }, { "Bartholomaeus", "Donnerschlag" } }) do
    S.AddManual(p[1], p[2])
    S.ApplyKill({ name = p[1], surname = p[2], class = "MAGE", level = 60, guid = "Player-93-" .. p[1] },
      { t = t - 600 * i, zone = "Z", source = "recap" }, true)
    S.RecordDeath({ t = t - 600 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = p[1] .. "-" .. p[2],
      candidates = {} })
  end
  if opts.cases ~= false then
    S.RecordDeath({ t = t - 20, zone = "Z", kind = "pvp", me = "Ich", counted = true,
      candidates = { "Maximilianus-Wunderkammer", "Bartholomaeus-Donnerschlag" } })
    S.ApplyKill({ name = "Verd", surname = "Acht", class = "ROGUE", level = 60 }, { t = t - 40, zone = "Z" }, false)
    S.RecordDeath({ t = t - 40, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = "Verd-Acht", sure = false,
      candidates = {} })
  end
  if opts.filed then
    S.DB().expired = { ["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2,
      status = "suspect", deaths = {}, expiredAt = t - 86400 } }
  end
  ns.Feud.Touched()
end

local function rows(W)
  local out = {}
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "Button" and f.item and f.under and f:IsVisible() then out[#out + 1] = f end
  end
  table.sort(out, function(a, b) return (a.index or 0) < (b.index or 0) end)
  return out
end
local function tabOf(F, id) for _, t in ipairs(F.tabs) do if t.id == id then return t end end end
local function shownIds(F)
  local list = {}
  for _, t in ipairs(F.tabs) do if t:IsShown() then list[#list + 1] = t end end
  table.sort(list, function(a, b) return select(4, a:GetPoint(1)) < select(4, b:GetPoint(1)) end)
  local ids = {}
  for _, t in ipairs(list) do ids[#ids + 1] = t.id end
  return table.concat(ids, ",")
end

------------------------------------------------------------------------
-- 1) deDE with every file: band, views, numbers, ways in
------------------------------------------------------------------------
local function each(fn, ...)
  local okc, err = pcall(fn, ...)
  check("Lauf ohne Abbruch", okc, err)
end
for _, without in ipairs({ false, true }) do each(function()
  local tag = without and "ohne neue Dateien" or "mit allen Dateien"
  local W = world("deDE", without)
  local ns, L = W.ns, W.ns.L
  fill(W, { filed = true })
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  local F = W.BM.G.DeathNoteFrame
  local K, UI, FD = ns.UI.Kit, ns.UI, ns.FeudUI
  local GF = ns.UI.JK.GF
  local st = ns.UI.JK.state
  local _, LP, RP = K.Frames()
  -- band
  check(tag .. ": Band ohne Reiter Zu klären", shownIds(F) == (without and "wanted,journal,guild,record" or "wanted,journal,bounty,guild,record"),
    shownIds(F))
  check(tag .. ": eine Regel zaehlt die Reiter des Bands", GF.BandN and GF.BandN() == (without and 4 or 5) and GF.Six() == false, GF.BandN and GF.BandN())
  local x0, gap, tmax = GF.Row()
  check(tag .. ": Reihe wie 1.8.0 (184, 4, 150)", x0 == 184 and gap == 4 and tmax == 150, x0 .. " " .. gap .. " " .. tmax)
  -- red number on the tab Death Log
  local jt = tabOf(F, "journal")
  check(tag .. ": rote Zahl am Todesjournal (2 offene Faelle)", jt.text._text:find(L.TAB_DEATHLOG .. "  |cff", 1, true) == 1
    and jt.text._text:find("2|r$") ~= nil, jt.text._text)
  local TT = W.BM.G.GameTooltip
  TT._lines = {}
  jt._scripts.OnEnter(jt)
  local lines = table.concat(TT._lines or {}, " / ")
  check(tag .. ": Tooltip am Reiter nennt beide Zahlen", lines:find(ns.F(L.MM_UNSOLVED, { count = 2 }), 1, true) ~= nil
    and lines:find(ns.F(L.MEMBER_DEATHS, { count = 4 }), 1, true) ~= nil, lines)
  -- the tab's tooltip leaves with the mouse (it stayed until another tooltip took its place)
  check(tag .. ": Tooltip am Reiter steht beim Hovern", TT:IsShown())
  jt._scripts.OnLeave(jt)
  check(tag .. ": Tooltip am Reiter geht mit der Maus", not TT:IsShown())
  -- views at the top of the Death Log
  UI.SetFilter("journal"); W.tick(); W.settle()
  local v = LP.jviews
  check(tag .. ": Tode: Ansichten oben sichtbar", v and v:IsVisible() and v.items[1]:IsVisible() and v.items[2]:IsVisible())
  check(tag .. ": Tode ist gewaehlt", v.items[1].mark:IsShown() and not v.items[2].mark:IsShown())
  check(tag .. ": Zu klären traegt die rote Zahl", v.items[2].full == L.TAB_UNSOLVED .. "  " .. ns.Look.HEX.accentSmall .. "2|r",
    v.items[2].full)
  check(tag .. ": Abgelegt mit Zahl, weil es Abgelegtes gibt", v.items[3]:IsVisible() and v.items[3].full == L.VIEW_FILED .. "  1",
    v.items[3].full)
  local fl, fb = W.BM.RectUI(ns.FatesUI.views)
  local pl, pb, pr, pt = W.BM.RectUI(LP)
  check(tag .. ": Spieler · Alles · Ursachen unten links", ns.FatesUI.views and ns.FatesUI.views:IsVisible()
    and fb and fb - pb < 60 and fl < (pl + pr) / 2, fb and (fb - pb))
  check(tag .. ": Todesjournal-Reiter aktiv", jt.mark:IsShown())
  -- a death with an open case leads to its case
  local unclear, suspect
  for _, r in ipairs(rows(W)) do
    if r.item.kind == "pvp" and r.item.killerKey == nil then unclear = r end
    if r.item.killerKey == "Verd-Acht" then suspect = r end
  end
  check(tag .. ": Tod mit unklarem Taeter erkennbar (rot, Kandidaten)", unclear and unclear.name._text == L.ROW_KILLER_UNCLEAR)
  check(tag .. ": Tod durch Verdaechtigen erkennbar (Verdacht)", suspect and suspect.mark and suspect.mark._text == L.MARK_SUSPECT,
    suspect and suspect.mark and suspect.mark._text)
  local d = unclear and unclear.item
  if unclear then unclear._scripts.OnClick(unclear, "LeftButton"); W.tick(); W.settle() end
  check(tag .. ": Klick auf den Tod fuehrt zu seinem Fall unter Zu klären", st.filter == "open" and st.osel == d
    and v.items[2].mark:IsShown() and jt.mark:IsShown(), st.filter)
  UI.SetFilter("journal"); W.tick(); W.settle()
  for _, r in ipairs(rows(W)) do if r.item.killerKey == "Verd-Acht" then suspect = r end end
  if suspect then suspect._scripts.OnClick(suspect, "LeftButton"); W.tick(); W.settle() end
  -- final fix G8 (hunt ja02): a death by a suspect opens its own sheet; the suspect's name there leads to his case
  check(tag .. ": Klick auf den Verdachts-Tod zeigt sein Todesblatt", st.filter == "journal" and suspect and st.deathRef == suspect.item,
    st.filter)
  local DS
  for _, f in ipairs(W.BM.frames) do if f.cands and f.killLabel and f:IsVisible() then DS = f end end
  if DS then DS.killer._scripts.OnClick(DS.killer, "LeftButton"); W.tick(); W.settle() end
  check(tag .. ": der Name im Todesblatt fuehrt zum Verdacht", st.filter == "open" and st.osel == "Verd-Acht", tostring(st.osel))
  check(tag .. ": Spieler · Alles · Ursachen nur in Tode", not ns.FatesUI.views:IsVisible())
  -- Filed away, then an outside way in (the death's notice) leads to the view Unsolved
  v.items[3]._scripts.OnClick(v.items[3], "LeftButton"); W.tick(); W.settle()
  check(tag .. ": Abgelegt gewaehlt", FD.oview == "filed" and v.items[3].mark:IsShown() and #rows(W) == 1, #rows(W))
  UI.ShowCase(d); W.tick(); W.settle()
  check(tag .. ": die Meldung nach dem Tod oeffnet Todesjournal > Zu klären", st.filter == "open" and FD.oview == "open"
    and st.osel == d and v.items[2].mark:IsShown())
  -- "?" opens the chapter of the view
  local id = ns.UI.MANUAL_DATA.chapters
  local function chapter() local c = GF.ManualContext(); return c and id[c] and id[c].id end
  check(tag .. ": ? in Zu klären -> Kapitel Zu klären", chapter() == "unsolved", chapter())
  UI.SetFilter("journal"); W.tick(); W.settle()
  check(tag .. ": ? in Tode -> Kapitel Todesjournal", chapter() == "log", chapter())
  -- every old way in: the filter "open" from another tab
  UI.SetFilter("wanted"); W.tick(); W.settle()
  UI.SetFilter("open"); W.tick(); W.settle()
  check(tag .. ": SetFilter(open) oeffnet Todesjournal > Zu klären", jt.mark:IsShown() and v.items[2].mark:IsShown()
    and not tabOf(F, "open"):IsShown())
  -- the claims: with BountyUI.lua in Bounties, without it under Death Log > Unsolved, "Cases · Claims" at the bottom left
  local c = ns.Feud.AddClaim("Taeter-Lamm", "Taeter Lamm", "Anna Alt", _G.time(), 50, "Ich Selbst")
  W.tick(); W.settle()
  FD.ShowClaims(); W.tick(); W.settle()
  if without then
    check(tag .. ": Ansprueche im Todesjournal > Zu klären", st.filter == "open" and FD.oview == "claims" and jt.mark:IsShown()
      and v.items[2].mark:IsShown())
    check(tag .. ": Offen · Ansprueche unten links", LP.fdOpen:IsVisible() and select(1, LP.fdOpen:GetPoint(1)) == "BOTTOMLEFT")
    check(tag .. ": Abgelegt nicht doppelt unten", not LP.fdOpen.items[3]:IsShown())
    check(tag .. ": Ortsangabe der Ansprueche", FD.Where() == L.TAB_DEATHLOG .. " > " .. L.TAB_UNSOLVED .. " > " .. L.VIEW_CLAIMS,
      FD.Where())
    local rowsC = rows(W)
    check(tag .. ": der Anspruch steht in der Liste", #rowsC >= 1 and c ~= nil, #rowsC)
    check(tag .. ": ? bei den Anspruechen -> Kapitel Kopfgeld", chapter() == "bounty", chapter())
  else
    check(tag .. ": Ansprueche im Reiter Kopfgeld", st.filter == "bounty" and FD.Where() == L.TAB_BOUNTY .. " > " .. L.VIEW_CLAIMS)
    UI.SetFilter("open"); W.tick(); W.settle()
    check(tag .. ": kein Schalter Offen · Ansprueche", not LP.fdOpen:IsVisible())
  end
  check(tag .. ": keine Fehler", #W.AM.errors + #W.BM.violations == 0, W.AM.errors[1] or W.BM.violations[1])
end) end

------------------------------------------------------------------------
-- 2) without open cases: the tab shows its deaths in ink, the view Unsolved its empty page in two sentences
------------------------------------------------------------------------
each(function()
  local W = world("deDE")
  local ns, L = W.ns, W.ns.L
  fill(W, { cases = false })
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  local F = W.BM.G.DeathNoteFrame
  local _, LP, RP = ns.UI.Kit.Frames()
  local jt = tabOf(F, "journal")
  check("ohne Faelle: Reiter zeigt die Tode ohne Rot", jt.text._text == L.TAB_DEATHLOG .. "  2", jt.text._text)
  ns.UI.SetFilter("journal"); W.tick(); W.settle()
  check("ohne Faelle: Zu klären steht trotzdem (der Ort ist auffindbar), ohne Zahl, kein Abgelegt",
    LP.jviews.items[2]:IsVisible() and LP.jviews.items[2].full == L.TAB_UNSOLVED and not LP.jviews.items[3]:IsVisible())
  LP.jviews.items[2]._scripts.OnClick(LP.jviews.items[2], "LeftButton"); W.tick(); W.settle()
  check("leer: Kopfzeile", RP.empty:IsVisible() and RP.empty.big._text == L.EMPTY_OPEN_HEAD, RP.empty.big._text)
  check("leer: zwei Saetze, was hier landet und was man tut", RP.empty.small:IsVisible() and RP.empty.small._text == L.EMPTY_OPEN_SUB
    and select(2, L.EMPTY_OPEN_SUB:gsub("%. ", "")) >= 1, RP.empty.small._text)
  local _, _, er = W.BM.RectUI(RP.empty.small)
  local _, _, pr = W.BM.RectUI(RP)
  check("leer: der Satz bleibt auf der Seite", er and pr and er <= pr, er)
  check("ohne Faelle: keine Fehler", #W.AM.errors + #W.BM.violations == 0, W.AM.errors[1] or W.BM.violations[1])
end)

------------------------------------------------------------------------
-- 3) 21 languages: the view words beside the search field, inside the page, cut only with a tooltip; the band of five
--    (Wanted, Death Log, Bounties, Guild, Rap Sheet) with three-digit numbers
------------------------------------------------------------------------
local CODES = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
for _, code in ipairs(CODES) do each(function()
  local W = world(code)
  local ns = W.ns
  fill(W, { filed = true })
  for i = 1, 140 do   -- three-digit numbers: 142 deaths, 101 open cases
    ns.Store.RecordDeath({ t = _G.time() - 5000 - i, zone = "Z", kind = "pvp", me = "Ich", counted = true,
      candidates = i <= 99 and { "Maximilianus-Wunderkammer", "Bartholomaeus-Donnerschlag" } or nil, killerKey = i > 99 and "Maximilianus-Wunderkammer" or nil })
  end
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  local F = W.BM.G.DeathNoteFrame
  local _, LP = ns.UI.Kit.Frames()
  local Look = ns.Look
  for _, view in ipairs({ "deaths", "open", "filed" }) do
    if view == "deaths" then ns.UI.SetFilter("journal") else ns.UI.SetFilter("open"); ns.FeudUI.SetOpenView(view) end
    W.tick(); W.settle()
    local _, _, sr = W.BM.RectUI(LP.search)
    local _, _, pr = W.BM.RectUI(LP)
    local fine, info = true, nil
    local prevR
    for _, b in ipairs(LP.jviews.items) do
      if b:IsVisible() then
        local l, _, r = W.BM.RectUI(b)
        if l < sr - 0.5 or r > pr + 0.5 then fine, info = false, ("%s %.1f..%.1f, Suche bis %.1f, Seite bis %.1f"):format(b.view, l, r, sr, pr) end
        if prevR and l < prevR then fine, info = false, "Woerter ueberlappen" end
        prevR = r
        if Look.IsCut(b.text) and b.cutFs ~= b.text then fine, info = false, b.view .. " abgeschnitten ohne Tooltip" end
      end
    end
    check(code .. " " .. view .. ": Ansichten neben dem Suchfeld, auf der Seite", fine, info)
  end
  -- the band: five tabs with three-digit numbers, none overlapping, all before the "?", nothing cut without its tooltip
  local list = {}
  for _, t in ipairs(F.tabs) do if t:IsShown() then list[#list + 1] = t end end
  table.sort(list, function(a, b) return select(4, a:GetPoint(1)) < select(4, b:GetPoint(1)) end)
  local fine, info, prevR = #list == 5, #list, nil
  for _, t in ipairs(list) do
    local l, _, r = W.BM.RectUI(t)
    if prevR and l < prevR then fine, info = false, t.id .. " ueberlappt" end
    prevR = r
  end
  local hl = W.BM.RectUI(F.help)
  check(code .. ": Band mit dreistelligen Zahlen ohne Ueberlappung, vor dem ?", fine and prevR <= hl - 4, info)
  check(code .. ": keine Fehler", #W.AM.errors + #W.BM.violations == 0, W.AM.errors[1] or W.BM.violations[1])
end) end

io.write(("zk190 Ansicht: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad == 0 and 0 or 1)
