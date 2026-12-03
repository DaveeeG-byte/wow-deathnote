-- 1.9.0 fixer (E4, hunt jn05): the place words of the manual against the real place of what they name, in all 21
-- languages, as far as a machine can: "at the top right" / "at the bottom left" in the paragraphs on Guilds (Wanted),
-- Open · Filed (Unsolved), the Death Log's views and the source of the guild tab, against the quarter of the left page
-- the switch stands in. After D2 (Wanted's views at the top) and U12 (Unsolved's at the top). The sheet named for
-- "Share my rank" (D4) is checked in fix190_rang_teilen.lua.
-- Usage: luajit tests/ui/fix190_ortsangaben.lua <project>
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


-- place words of the manual per language: top right, bottom left (several forms where the grammar asks for them)
local PLACE = {
  deDE = { { "oben rechts" }, { "unten links" } }, enUS = { { "top right" }, { "bottom left" } },
  frFR = { { "en haut à droite" }, { "en bas à gauche" } }, esES = { { "arriba a la derecha" }, { "abajo a la izquierda" } },
  itIT = { { "in alto a destra" }, { "in basso a sinistra" } }, ptBR = { { "em cima à direita", "no canto superior direito" }, { "embaixo à esquerda" } },
  csCZ = { { "vpravo nahoře" }, { "vlevo dole" } }, daDK = { { "øverst til højre", "Øverst til højre" }, { "nederst til venstre" } },
  fiFI = { { "oikealla ylhäällä" }, { "vasemmalla alhaalla" } }, hrHR = { { "gore desno" }, { "dolje lijevo" } },
  huHU = { { "jobb fent", "jobb felső", "jobbra fent" }, { "bal lent", "bal alsó", "bal alul" } }, koKR = { { "오른쪽 위" }, { "왼쪽 아래" } },
  nbNO = { { "oppe til høyre", "Øverst til høyre", "øverst til høyre" }, { "nede til venstre" } }, nlNL = { { "rechtsboven" }, { "linksonder" } },
  plPL = { { "na górze po prawej", "w prawym górnym rogu" }, { "na dole po lewej" } }, ruRU = { { "вверху справа", "Вверху справа", "Справа вверху", "справа вверху" }, { "внизу слева", "Внизу слева" } },
  svSE = { { "uppe till höger" }, { "nere till vänster" } }, trTR = { { "sağ üst" }, { "sol alt" } },
  ukUA = { { "угорі праворуч", "Угорі праворуч", "Праворуч угорі", "праворуч угорі" }, { "внизу ліворуч", "Внизу ліворуч" } }, zhCN = { { "右上" }, { "左下" } },
  zhTW = { { "右上" }, { "左下" } },
}
local function says(text, list)
  local low = text:lower()
  for _, p in ipairs(list) do if low:find(p:lower(), 1, true) or text:find(p, 1, true) then return true end end
  return false
end
local unchecked = {}
for code, words in pairs(PLACE) do
  local W = world(code)
  local ns, BM, L = W.ns, W.BM, W.ns.L
  local t = _G.time()
  local S = ns.Store
  for i, p in ipairs({ { "Maximilianus", "Wunderkammer" }, { "Bartholomaeus", "Donnerschlag" } }) do
    S.AddManual(p[1], p[2])
    S.ApplyKill({ name = p[1], surname = p[2], class = "MAGE", level = 60, guid = "Player-93-" .. p[1] }, { t = t - 600 * i, zone = "Z", source = "recap" }, true)
    S.Get(p[1] .. "-" .. p[2]).guild = "Silberhain"
    S.RecordDeath({ t = t - 600 * i, zone = "Z", kind = "pvp", me = "Ich", counted = true, killerKey = p[1] .. "-" .. p[2], candidates = {} })
  end
  ns.Feud.Touched()
  S.DB().expired = { ["Konst-Abend"] = { name = "Konst", surname = "Abend", display = "Konst Abend", suspected = 2,
    status = "suspect", deaths = {}, expiredAt = t - 86400 } }
  ns:Fire("TOGGLE_UI"); W.tick(); W.settle()
  local _, LP = ns.UI.Kit.Frames()
  local pl, pb, pr, pt = BM.RectUI(LP)
  local function where(f)
    local l, b, r, tt = BM.RectUI(f)
    if not l then return "?" end
    local x, y = (l + r) / 2, (b + tt) / 2
    return ((y > (pb + pt) / 2) and "top" or "bottom") .. " " .. ((x > (pl + pr) / 2) and "right" or "left")
  end
  local UI, FD = ns.UI, ns.FeudUI
  local cases = {
    { "MANUAL_WANTED_5", function() UI.SetFilter("wanted"); FD.SetView("guilds") end, function() return LP.fdWanted end },
    -- 1.9.0 package 3: Unsolved is a view of the Death Log ("Deaths · Unsolved · Filed away" at its top right); the
    -- chapter Death Log names both places: the views at the top right, "Players · All · Causes" at the bottom left
    { "MANUAL_UNSOLVED_3", function() UI.SetFilter("open") end, function() return LP.jviews end },
    { "MANUAL_LOG_1", function() UI.SetFilter("journal") end, function() return LP.jviews end, function() return ns.FatesUI.views end },
    { "MANUAL_GUILD_4", function() UI.SetFilter("guild"); UI.SetGuildView("enemy") end, function() return LP.srcs end },
  }
  for _, c in ipairs(cases) do
    c[2](); W.tick(); W.settle()
    local f = c[3]()
    local text = L[c[1]] or ""
    local tr, bl = says(text, words[1]), says(text, words[2])
    local want = tr and "top right" or (bl and "bottom left") or nil
    if not want then
      unchecked[#unchecked + 1] = code .. " " .. c[1]
      check(code .. " " .. c[1] .. ": deDE und enUS nennen den Ort", code ~= "deDE" and code ~= "enUS", text)
    elseif c[4] then
      -- a paragraph with two places (package 3): both must be named, each where its switch stands
      local g = c[4]()
      check(code .. " " .. c[1] .. ": nennt oben rechts und unten links", tr and bl, text)
      check(code .. " " .. c[1] .. ": oben rechts ist der Ort der Ansichten", f and where(f) == "top right", f and where(f) or "nicht sichtbar")
      check(code .. " " .. c[1] .. ": unten links ist der Ort der Einschraenkung", g and where(g) == "bottom left", g and where(g) or "nicht sichtbar")
    else
      check(code .. " " .. c[1] .. ": der Ort im Text ist der Ort im Buch (" .. want .. ")", f and where(f) == want,
        f and where(f) or "nicht sichtbar")
    end
  end
  check(code .. ": keine Fehler", #W.AM.errors + #BM.violations == 0, W.AM.errors[1] or BM.violations[1])
end
table.sort(unchecked)
if #unchecked > 0 then io.write("  ohne Ortswort (nicht geprueft): ", table.concat(unchecked, ", "), "\n") end
io.write(("fix190 Ortsangaben: %d ok, %d rot\n"):format(ok, bad))
os.exit(bad == 0 and 0 or 1)
