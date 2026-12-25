-- 1.10.0 input: a refresh of the book never takes the keyboard focus from a field the player types in. The mock has
-- the client's focus model (tests/ui/mock.lua: hiding a box or a parent takes the focus, at most one box holds it,
-- SetFocus on a hidden box does nothing). For every edit box of the book: open it, type two letters, then fire each
-- event that refreshes the book once (a sighting, GUILD_UPDATED, CLAIMS_CHANGED, EARNED_CHANGED, PAYDAY_HELP, a
-- death, a change of the book, an alarm, a sync that brings new rows): the box is still visible, holds the focus and
-- the typed text. The list on the left still refreshes. Completeness: every edit box the addon makes (in the source
-- and in the world) has its case here; a new box without one turns this test red. Names made up.
-- Usage: luajit tests/ui/in1100_fokus.lua <project>
local DIR = assert(arg and arg[1], "Aufruf: luajit <datei> <Projektpfad>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check

local EXTRA = { "SceneMap.lua", "ShareUI.lua", "GuildLogUI.lua" }
-- the world; ohne = true: without BountyUI.lua (the poster's own field, the way before the sheet)
local function world(code, ohne)
  if not ohne then return X.world(code, { extra = EXTRA }) end
  local open = io.open
  io.open = function(p, ...)
    if type(p) == "string" and p:find("BountyUI.lua", 1, true) then return nil end
    return open(p, ...)
  end
  local ok, W = pcall(X.world, code, { extra = EXTRA })
  io.open = open
  assert(ok, W)
  return W
end

local function frames(W) return W.kit().Frames() end   -- F, LP, RP, P

-- every event that refreshes the book, each once (the order of a busy evening)
local function events(W, key)
  local ns = W.ns
  return {
    { "Sichtung (RequestSeenRefresh)", function() ns:Fire("ENEMY_UPDATED", key, "seen"); W.tick(1) end },
    { "GUILD_UPDATED", function() ns:Fire("GUILD_UPDATED"); W.tick(1) end },
    { "CLAIMS_CHANGED", function() ns:Fire("CLAIMS_CHANGED", {}); W.tick(1) end },
    { "EARNED_CHANGED", function() ns:Fire("EARNED_CHANGED", {}, "sent"); W.tick(1) end },
    { "PAYDAY_HELP", function() ns:Fire("PAYDAY_HELP", key, "Anna Wurst", "Bert Wurst", _G.time()); W.tick(1) end },
    { "ein Tod (neuer Moerder)", function() W.kill("Cora", "Zorn"); W.tick(1) end },
    { "Buch geaendert (ENEMY_UPDATED)", function() ns:Fire("ENEMY_UPDATED", key, "edit"); W.tick(1) end },
    { "ein Alarm", function() if ns.Alert and ns.Alert.Test then ns.Alert.Test() end; W.tick(1) end },
    { "Abgleich bringt neue Zeilen", function() W.bounty("Taeter-Lamm", "Carl", 70); W.tick(1) end },
  }
end

-- the cases: open the box the way a player does, return it, the letters to type, copy = a copy field (typing
-- puts its block back, only the focus counts)
local CASES = {
  { id = "plakat_kopfgeld", file = "UI.lua", name = "Plakat: Kopfgeld (Klick auf den Wert)", typed = "12",
    open = function(W, key)
      W.ns.UI.ShowEnemy(key); W.tick()
      local P = select(4, frames(W))
      W.click(P.enemy.bountyHit)
      return W.BM.focus
    end },
  { id = "plakat_kopfgeld_alt", file = "UI.lua", name = "Plakat: eigenes Kopfgeld-Feld (ohne BountyUI.lua)", typed = "12",
    ohne = true,
    open = function(W, key)
      W.ns.UI.ShowEnemy(key); W.tick()
      local P = select(4, frames(W))
      W.click(P.enemy.bountyHit)
      return P.enemy.bountyEdit
    end },
  { id = "plakat_notiz", file = "UI.lua", name = "Plakat: Notiz", typed = "ab",
    open = function(W, key)
      W.ns.UI.ShowEnemy(key); W.tick()
      local P = select(4, frames(W))
      P.enemy.note:SetFocus()
      return P.enemy.note
    end },
  { id = "suche", file = "UI.lua", name = "Suchfeld", typed = "Gr",
    open = function(W)
      local _, LP = frames(W)
      LP.search:SetFocus()
      return LP.search
    end },
  { id = "abschussliste_grund", file = "UI.lua", name = "Blatt Auf die Abschussliste: Grund", typed = "ab",
    open = function(W, key)
      W.ns.UI.ShowEnemy(key); W.tick()
      W.ns.UI.OpenRelease(key); W.tick()
      local _, _, RP = frames(W)
      for _, f in ipairs(W.BM.frames) do
        if f._kind == "EditBox" and f:IsVisible() and f ~= select(2, frames(W)).search then f:SetFocus(); return f end
      end
      return nil, RP
    end },
  { id = "einlesen", file = "UI.lua", name = "Einlesen", typed = "ab",
    open = function(W) W.ns.UI.OpenIO("import"); W.tick(); return W.BM.focus end },
  { id = "sichern", file = "UI.lua", name = "Sichern (Kopierfeld)", copy = true,
    open = function(W) W.ns.UI.OpenIO("export"); W.tick(); return W.BM.focus end },
  { id = "ausloben_name", file = "BountyUI.lua", name = "Blatt Kopfgeld ausloben: Name", typed = "Gr",
    open = function(W) W.ns.BountyUI.OpenPost(); W.tick(); return W.BM.focus end },
  { id = "ausloben_gold", file = "BountyUI.lua", name = "Blatt Kopfgeld ausloben: Gold", typed = "12",
    open = function(W, key) W.ns.BountyUI.OpenPost(key); W.tick(); return W.BM.focus end },
  { id = "chronik_discord", file = "GuildLogUI.lua", name = "Gildenchronik: Discord (Kopierfeld)", copy = true,
    open = function(W)
      local GL = W.ns.GuildLogUI
      if not (GL and GL.Open and GL.ShowDiscord) then return nil end
      W.ns.UI.SetFilter("guild"); W.tick()
      GL.Open("card"); W.settle()
      GL.ShowDiscord(); W.tick()
      return W.BM.focus
    end },
  { id = "teilen_discord", file = "ShareUI.lua", name = "Teilen: Discord (Kopierfeld)", copy = true,
    open = function(W, key)
      local SU = W.ns.ShareUI
      if not (SU and SU.Open) then return nil end
      SU.Open({ item = W.ns.Store.Get(key), mode = "discord" }); W.tick()
      return W.BM.focus
    end },
}

local function caseRun(code, c)
  local W = world(code, c.ohne)
  local ns = W.ns
  local key = W.kill("Grimm", "Bart")
  W.open()
  local box = c.open(W, key)
  local label = code .. " " .. c.name
  check(label .. ": Feld offen und mit Fokus", box ~= nil and box:IsVisible() and box:HasFocus(), box and tostring(box:HasFocus()))
  if not (box and box:HasFocus()) then return W, nil end
  local want
  if c.copy then
    want = box:GetText()
  else
    W.BM.Type(box, c.typed)
    want = (box:GetText())
    check(label .. ": getippt", tostring(want):find(c.typed, 1, true) ~= nil, want)
  end
  local rowsBefore = #(W.kit().Data() or {})
  for _, ev in ipairs(events(W, key)) do
    ev[2]()
    local ok = W.BM.focus == box and box:HasFocus() and box:IsVisible() and box:GetText() == want
    check(label .. " nach " .. ev[1] .. ": sichtbar, Fokus, Text", ok,
      ("fokus=%s sichtbar=%s text=%s"):format(tostring(box:HasFocus()), tostring(box:IsVisible()), tostring(box:GetText())))
  end
  -- the rest of the page refreshed meanwhile: on the poster's cases the new killer stands in the list on the left
  if c.id == "plakat_notiz" or c.id == "plakat_kopfgeld_alt" then
    local found = false
    for _, x in ipairs(W.kit().Data() or {}) do if type(x) == "table" and x.key and tostring(x.key):find("^Cora") then found = true end end
    check(label .. ": die Liste links frischt trotzdem auf (Cora da)", found and #(W.kit().Data() or {}) >= rowsBefore, rowsBefore)
  end
  local n, er = W.errs()
  check(label .. ": keine Fehler", n == 0, er)
  return W, box
end

for _, code in ipairs({ "deDE", "enUS" }) do
  for _, c in ipairs(CASES) do caseRun(code, c) end
end

-- completeness (source): the places that make an edit box, per file, as this test knows them. A new place turns this
-- red: give the new box its case in CASES (the world check below finds it), then raise the number here.
local SITES = { ["UI.lua"] = 5, ["BountyUI.lua"] = 1, ["GuildLogUI.lua"] = 1, ["ShareUI.lua"] = 1,
  ["RealmBountyUI.lua"] = 1 }   -- (2.0.0: its case with the same events is in reachb200_aushang.lua, this world has no realm part)
local have = {}
local p = io.popen('ls "' .. DIR .. '/DeathNote/"*.lua')
for path in p:lines() do
  local h = io.open(path)
  local s = h:read("*a"); h:close()
  local n = select(2, s:gsub('CreateFrame%("EditBox"', ""))
  if n > 0 then have[path:match("([^/]+)$")] = n end
end
p:close()
for file, n in pairs(have) do
  check("Vollstaendig: die Eingabefelder in " .. file .. " sind bekannt", SITES[file] == n, ("%d Stellen, bekannt %s"):format(n, tostring(SITES[file])))
end
for file in pairs(SITES) do check("Vollstaendig: " .. file .. " hat noch Eingabefelder", have[file] ~= nil) end

-- completeness (world): after every case was opened, every edit box in the world is one of the cases
do
  local W = world("deDE")
  local key = W.kill("Grimm", "Bart")
  W.open()
  local known = {}
  for _, c in ipairs(CASES) do
    if not c.ohne then
      local ok, box = pcall(c.open, W, key)
      if ok and box then known[box] = c.id end
      if W.BM.focus then W.BM.focus:ClearFocus() end
      W.ns.UI.ClosePanel(); W.tick()
      local SU = W.ns.ShareUI
      local SW = SU and SU.Frame and SU.Frame()
      if SW then SW:Hide() end
    end
  end
  -- the poster's own field (made in BuildPoster, unused while the sheet is there) is the case plakat_kopfgeld_alt
  local P = select(4, frames(W))
  if P and P.enemy and P.enemy.bountyEdit then known[P.enemy.bountyEdit] = "plakat_kopfgeld_alt" end
  local unknown = 0
  for _, f in ipairs(W.BM.frames) do
    if f._kind == "EditBox" and not known[f] then unknown = unknown + 1 end
  end
  check("Vollstaendig: kein Eingabefeld der Welt ohne Fall", unknown == 0, unknown)
end

X.done("in1100_fokus")
