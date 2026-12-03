-- Jagd Kopfgeld jk40: der Stempeltext KOPFGELD KASSIERT ist gegen seinen Rahmen gedreht. Das Rahmenbild (hunt) ist
-- 8 Grad im Uhrzeigersinn gekippt, der Text wird 8 Grad dagegen gedreht (STAMPS.payday.ang = -8): 16 Grad Unterschied,
-- die obere Zeile kreuzt den Rahmen. Der Test misst die Neigung des Rahmens am Bild selbst (TGA) und vergleicht sie mit
-- der Drehung des Textes der gezeigten Meldung, in vier Einbaenden und zwei Sprachen; dazu rechnet er mit den Breiten
-- des UI-Mocks, ob die Zeilen in die Innenflaeche des Rahmens passen.
-- Aufruf: luajit jk40_stempelwinkel.lua <projektpfad>      Exit 1 solange der Fehler besteht.
local DIR = (arg[1] or "."):gsub("/+$", "")
local K = dofile(DIR .. "/tests/ui/layout_kit.lua")(DIR, "jk40")
local UIF = { "Alert.lua", "UI.lua", "Extras.lua", "Humor.lua", "FeudUI.lua", "BountyUI.lua" }

-- Neigung (Grad, gegen den Uhrzeigersinn positiv wie SetRotation) und Innenmass eines Rahmenbilds (TGA 32 bit, roh)
local function frame(path)
  local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close()
  local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
  assert(s:byte(3) == 2 and s:byte(17) == 32, "TGA-Format unerwartet")
  local top = math.floor(s:byte(18) / 32) % 2 == 1
  local function alpha(x, y)          -- y von oben
    local row = top and y or (h - 1 - y)
    return s:byte(18 + (row * w + x) * 4 + 4)
  end
  local function span(x)              -- freie Spanne der Spalte x um die Mitte: oberes und unteres Ende
    local c = math.floor(h / 2) + math.floor((x - w / 2) * 0)
    local lo, hi
    -- die Mitte der Innenflaeche in dieser Spalte suchen (der Rahmen ist gekippt): laengste freie Strecke
    local best, bs, cur, cs = 0, 0, 0, 0
    for y = 0, h - 1 do
      if alpha(x, y) <= 40 then
        if cur == 0 then cs = y end
        cur = cur + 1
      else
        if cur > best and cs > 0 then best, bs = cur, cs end
        cur = 0
      end
    end
    return bs, bs + best
  end
  local x1, x2 = math.floor(w / 4), math.floor(3 * w / 4)
  local a1, b1 = span(x1)
  local a2, b2 = span(x2)
  local tilt = -math.deg(math.atan2(((a2 + b2) - (a1 + b1)) / 2, x2 - x1))
  local inner = ((b1 - a1) + (b2 - a2)) / 2 * math.cos(math.rad(tilt))
  return tilt, inner / h          -- Innenhoehe als Anteil der Bildhoehe
end

for _, theme in ipairs({ "notebook", "harbor", "trade", "parchment" }) do
  for _, lang in ipairs({ "deDE", "enUS", "trTR", "hrHR" }) do
    local ns = K.world(lang, { ui = UIF, before = function()
      _G.DeathNoteDB = { version = 4, settings = { firstRun = "done", lang = lang, ui = { theme = theme } },
        enemies = {}, deaths = {} }
    end })
    K.tick(30); K.settle()
    ns.Extras.ShowPayday({ sum = "50g", line = "Grimm Bart", key = "Grimm-Bart" })
    K.tick(0.5)
    local b = rawget(K.G, "DeathNoteBanner")
    local id = theme .. " " .. lang
    local fs, st = b and b.stampText, b and b.stamp
    K.check(id .. ": Meldung mit Stempeltext", fs and fs:IsShown() and st and st:IsShown())
    local path = st and (st._texture or st._tex or st._path)
    if type(path) ~= "string" then path = ns.Look.StampTex(ns.Extras.STAMPS.payday.img, true) end
    local file = tostring(path):match("\\Media\\(.+)$")
    local tilt, innerShare = frame(K.ADDON .. "/Media/" .. file)
    local rot = math.deg(fs._rot or 0)
    K.check(id .. ": Text so gedreht wie sein Rahmen (" .. file .. ")", math.abs(rot - tilt) <= 2,
      ("Text %.1f Grad, Rahmen %.1f Grad"):format(rot, tilt))
    -- passen die Zeilen in die Innenflaeche? Ecke der breitesten Zeile im Rahmen-Koordinatensystem
    local w = K.BM.Unbounded(fs) or 0
    local hh = (fs:GetStringHeight() or 0) / 2
    local rel = math.rad(math.abs(rot - tilt))
    local reach = (w / 2) * math.sin(rel) + hh * math.cos(rel)
    local inner = innerShare * st:GetHeight() / 2
    K.check(id .. ": Text bleibt innerhalb des Rahmens", reach <= inner,
      ("reicht %.1f, innen %.1f Einheiten ab Mitte"):format(reach, inner))
  end
end
K.done("jk40 Stempel KOPFGELD KASSIERT: Winkel und Innenflaeche")
