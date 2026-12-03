-- 1.9.0 fixer (D9): the sheet of a sighting. Its head says "Seen" once: the date stands alone at the right (it said
-- "SEEN" and "Seen 10.11. 22:29"). Someone who stands in the own book gets "Open in book" (ACT_OPEN_OWN, the word of
-- Wanted and the guild) in the place of "Add to book", and it opens his poster; before, the place stayed empty.
-- Usage: luajit tests/ui/fix190_gesehen_blatt.lua [project folder]. Names made up.
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
package.path = DIR .. "/tests/ui/?.lua;" .. DIR .. "/tests/?.lua;" .. package.path
local ADDON = DIR .. "/DeathNote"
local ok, bad = 0, 0
local function check(name, cond, info)
  if cond then ok = ok + 1
  else bad = bad + 1; io.write("ROT   ", name, info ~= nil and ("  -> " .. tostring(info)) or "", "\n") end
end

local function world(code, db)
  package.loaded.mock_wow, package.loaded.mock = nil, nil
  local AM = require("mock_wow")
  local BM = require("mock")
  BM.mediaDir = ADDON .. "/Media"
  BM.measure = true
  AM.locale = code or "deDE"
  local files = {}
  for _, f in ipairs(AM.Files()) do files[#files + 1] = f end
  files[#files + 1] = "Share.lua"
  local ns = AM.Load({ noLogin = true, files = files, db = db or { version = 5, settings = { welcomed = true, firstRun = "done" }, enemies = {}, deaths = {} } })
  for _, f in ipairs({ "Alert.lua", "UI.lua", "Extras.lua", "ShareUI.lua", "SceneMap.lua", "GuildLogUI.lua", "FatesUI.lua", "FeudUI.lua", "BountyUI.lua" }) do
    BM.Load(ADDON .. "/" .. f, ns)
  end
  local W = { AM = AM, BM = BM, G = BM.G, ns = ns }
  AM.FireEvent("PLAYER_LOGIN")
  AM.FireEvent("PLAYER_ENTERING_WORLD")
  function W.tick(s) AM.Advance(s or 0.1); BM.Advance(s or 0.1) end
  function W.settle() BM.Advance(13); BM.FinishAnims(); BM.Advance(1); BM.FinishAnims(); BM.Advance(1) end
  function W.find(pred) for _, f in ipairs(BM.frames) do if pred(f) then return f end end end
  function W.text(s) return W.find(function(f) return f._text == s and f:IsVisible() end) end
  local plate = 0
  function W.see(name, surname, o)
    plate = plate + 1
    o = o or {}
    o.name, o.surname, o.level = name, surname, o.level or 60
    o.guid = o.guid or ("Player-93-" .. name .. surname)
    AM.AddEnemy("nameplate" .. plate, o)
    AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate" .. plate)
    W.tick(0.1)
    return "nameplate" .. plate
  end
  W.tick(1)
  return W
end

for _, code in ipairs({ "deDE", "enUS" }) do
  local W = world(code)
  local ns, L = W.ns, W.ns.L
  ns.Store.AddManual("Feindb", "Ast")
  W.see("Feinda", "Ast")
  W.see("Feindb", "Ast")          -- newest first: the in-book row is the first one, its sheet shows by itself
  ns:Fire("TOGGLE_UI"); W.tick(1); W.settle()
  ns.FeudUI.SetView("seen"); W.tick(); W.settle()
  local S = ns.FeudUI.Sheet()
  check(code .. ": Blatt da", S and S:IsVisible())
  local t = ns.Tracker.Seen()[1].t
  check(code .. ": rechts oben nur Datum und Uhrzeit", S.when._text == ns.Util.When(t), S.when._text)
  check(code .. ": das Wort Gesehen nur einmal im Kopf", S.head._text ~= nil and not tostring(S.when._text):find(L.VIEW_SEEN, 1, true))
  check(code .. ": im Buch: Knopf Im Buch aufschlagen", S.fdA:IsVisible() and S.fdA.text._text == L.ACT_OPEN_OWN, S.fdA.text._text)
  if S.fdA.fn then S.fdA.fn(); W.tick(); W.settle() end
  local K = ns.UI.Kit
  check(code .. ": Klick schlaegt sein Plakat auf", K.state.filter == "wanted" and ns.FeudUI.view == "players" and K.state.selected == "Feindb-Ast",
    tostring(K.state.selected))
  -- a stranger keeps "Add to book"
  ns.FeudUI.SetView("seen"); W.tick(); W.settle()
  local rowA = W.find(function(f) return f.item and f.item.fdItem == "seen" and f.item.key == "Feinda-Ast" and f:IsVisible() end)
  if rowA then rowA._scripts.OnClick(rowA, "LeftButton"); W.tick(); W.settle() end
  check(code .. ": Fremder: Eintragen", S.fdA:IsVisible() and S.fdA.text._text == L.ACT_SEEN_ADD, S.fdA.text._text)
  check(code .. ": keine Fehler", #W.AM.errors + #W.BM.violations == 0, W.AM.errors[1] or W.BM.violations[1])
end
io.write(("fix190 Gesehen-Blatt: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad == 0 and 0 or 1)
