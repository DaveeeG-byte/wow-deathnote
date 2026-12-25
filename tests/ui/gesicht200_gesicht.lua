-- 2.0.0 face: the photo of a player on poster and alarm (Look.Face): live, race, class, none; the proof of the client's
-- race pictures and every way back; without the proof the photo of 1.10.0, region by region (against the real 1.10.0
-- from git). In all four covers. Usage: luajit tests/ui/gesicht200_gesicht.lua <project>
local H = dofile((arg[0]:match("^(.*)/") or ".") .. "/_gesicht200.lua")
local check, J = H.check, H.J

local function coords(x, y) return { (x + 0.08) / 8, (x + 0.92) / 8, (y + 0.08) / 4, (y + 0.92) / 4 } end
local function near(a, b)
  if not a then return false end
  for i = 1, 4 do if math.abs(a[i] - b[i]) > 1e-6 then return false end end
  return true
end
-- everything visible in the photo of the poster: kind, picture, cut, tint, place
local function photo(W, E)
  local out = {}
  for _, f in ipairs(W.BM.frames) do
    local o = f
    while o and o ~= E.photo do o = o._parent end
    if o and f._kind == "Texture" and f:IsVisible() then
      local l, b, r, t = W.rect(f)
      out[#out + 1] = table.concat({ tostring(f._tex), table.concat(f._tcoord or {}, "/"), table.concat(f._vc or {}, "/"),
        table.concat(f._color or {}, "/"), tostring(f._desat), ("%.1f %.1f %.1f %.1f"):format(l or 0, b or 0, r or 0, t or 0) }, "|")
    end
  end
  table.sort(out)
  return table.concat(out, "\n")
end

local GitBase = dofile(J.WT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(J.WT, "v1.10.0", "UI.lua")
if not OLD then print("skipped: comparison with 1.10.0: " .. tostring(why)) end

for _, theme in ipairs(H.THEMES) do
  local T = theme .. ": "
  local W = H.world(theme)
  local ns, Look, BM, G = W.ns, W.ns.Look, W.BM, W.G
  local full = W.kill("Olaf", "Offen", 2, { race = "Orc", raceLoc = "Orc", sex = 2 })
  local her = W.kill("Erna", "Eben", 1, { race = "Scourge", raceLoc = "Untote", sex = 3 })
  local nosex = W.kill("Udo", "Unklar", 1, { race = "Orc", sex = 1 })
  local norace = W.kill("Karl", "Klasse", 1)
  local sky = W.kill("Sina", "Sky", 1, { race = "Skyborne", sex = 3 })
  local none = ns.Store.AddManual("Nora", "Nichts")
  local live = nil
  ns.Tracker.UnitFor = function(k) return k == live and "target" or nil end

  -- 1) without the proof: 1.10.0
  local E = W.poster(full)
  check(T .. "without proof: no sheet, no atlas", not Look.FaceProof().sheet and not Look.FacesReady())
  check(T .. "without proof: class picture", E.face.stage == "class" and E.icon._tex == Look.TEX.classes, E.face.stage)
  check(T .. "without proof: no badge, no eye", not E.face.badge:IsVisible() and not E.face.rim:IsVisible() and not E.face.eye:IsVisible())
  if OLD then
    local O = H.world(theme, "deDE", { dir = OLD })
    local ok2 = O.kill("Olaf", "Offen", 2, { race = "Orc", raceLoc = "Orc", sex = 2 })
    local lo = nil
    O.ns.Tracker.UnitFor = function(k) return k == lo and "target" or nil end
    local OE = O.poster(ok2)
    local a, b = photo(O, OE), photo(W, E)
    check(T .. "without proof: the photo of 1.10.0, region by region", a == b and #a > 100, "\n" .. a .. "\n--\n" .. b)
    lo, live = ok2, full
    OE, E = O.poster(ok2), W.poster(full)
    a, b = photo(O, OE), photo(W, E)
    check(T .. "without proof: the portrait of 1.10.0", E.face.stage == "live" and a == b, "\n" .. a .. "\n--\n" .. b)
    live = nil
  end

  -- 2) nothing known: the silhouette of the cover (our own picture), and the skull when the client lacks it
  E = W.poster(none)
  check(T .. "nothing known: silhouette", E.face.stage == "none" and E.icon._tex == Look.MEDIA .. theme .. "_face.tga", E.icon._tex)
  check(T .. "silhouette in the dark tint", H.same(E.icon._vc, Look.COLOR.skullTint))
  BM.missingMedia[theme .. "_face.tga"] = true
  E = W.poster(norace); E = W.poster(none)
  check(T .. "silhouette missing: skull as before", E.face.stage == "none" and E.icon._tex == Look.TEX.skull, E.icon._tex)
  BM.missingMedia[theme .. "_face.tga"] = nil

  -- 3) a client with the sheet
  local p = H.client(W, { sheet = true })
  check(T .. "sheet proven by SetTexture", p.sheet == "set", p.sheet)
  E = W.poster(full)
  check(T .. "race and sex: the man's tile", E.face.stage == "race" and E.icon._tex == Look.RACE_SHEET and near(E.icon._tcoord, coords(3, 1)),
    E.face.stage .. " " .. table.concat(E.icon._tcoord or {}, " "))
  check(T .. "tinted like a photo", E.icon._desat == true and H.same(E.icon._vc, Look.COLOR.mugTint))
  check(T .. "badge: class picture in the class colour", E.face.badge:IsVisible() and E.face.badge._tex == Look.TEX.classes
    and H.same(E.face.rim._color, { Look.ClassRGB("ROGUE") }))
  check(T .. "badge inside the photo", H.inside(W, E.face.rim, E.photo) and H.inside(W, E.face.badge, E.face.rim))
  check(T .. "no eye without him", not E.face.eye:IsVisible() and not E.face.eyeBg:IsVisible())
  E = W.poster(her)
  check(T .. "race and sex: the woman's tile", E.face.stage == "race" and near(E.icon._tcoord, coords(1, 3)))
  E = W.poster(nosex)
  check(T .. "sex unknown: never guessed, class picture", E.face.stage == "class" and E.icon._tex == Look.TEX.classes)
  check(T .. "class picture: no badge twice", not E.face.badge:IsVisible())
  E = W.poster(norace)
  check(T .. "race unknown: class picture", E.face.stage == "class")
  E = W.poster(sky)
  check(T .. "race not on the sheet, no atlas: class picture", E.face.stage == "class")
  -- secret values: never compared, never a key
  local S = "SECRET_NAME"     -- the UI mock's secret
  local f = E.face
  check(T .. "secret race: class", Look.Face(f, { class = "MAGE", race = S, sex = 2 }) == "class")
  check(T .. "secret sex: class", Look.Face(f, { class = "MAGE", race = "Orc", sex = S }) == "class")
  check(T .. "secret class: race without badge", Look.Face(f, { class = S, race = "Orc", sex = 2 }) == "race" and not f.badge:IsShown())
  check(T .. "everything secret: silhouette", Look.Face(f, { class = S, race = S, sex = S }) == "none")
  check(T .. "no entry: silhouette", Look.Face(f, nil) == "none")
  -- live, the eye, and back to the same picture
  live = full
  E = W.poster(full)
  check(T .. "in sight: portrait, badge and eye", E.face.stage == "live" and E.portrait:IsVisible() and not E.icon:IsVisible()
    and E.face.badge:IsVisible() and E.face.eye:IsVisible() and E.face.eye._tex == Look.MEDIA .. "sign_fresh.tga"
    and H.same(E.face.eye._vc, Look.COLOR.meanFresh))
  check(T .. "eye and badge apart, both inside", H.over(W, E.face.eyeBg, E.face.rim) == false and H.inside(W, E.face.eyeBg, E.photo))
  local tip
  G.GameTooltip.SetText = function(_, t, r, g, b) tip = { t, r, g, b } end
  G.GameTooltip.AddLine = function(_, t) tip[#tip + 1] = t end
  E.photoHit._scripts.OnEnter(E.photoHit)
  check(T .. "tooltip: his real face, name in his class colour", tip[5] == ns.L.FACE_LIVE and H.same({ tip[2], tip[3], tip[4] }, { Look.ClassRGB("ROGUE") }), tip[5])
  local old = G.SetPortraitTexture
  rawset(G, "SetPortraitTexture", function() error("no") end)
  E = W.poster(her); E = W.poster(full)
  check(T .. "portrait fails: race picture", E.face.stage == "race" and E.icon:IsVisible() and not E.portrait:IsVisible())
  rawset(G, "SetPortraitTexture", old)
  live = nil
  E = W.poster(her); E = W.poster(full)
  E.photoHit._scripts.OnEnter(E.photoHit)
  check(T .. "tooltip: a sketch", tip[5] == ns.L.FACE_RACE, tip[5])
  check(T .. "photo lets clicks through", E.photoHit._mouse == false and E.photoHit._motion == true)
  -- the sheet is refused after all: class picture
  H.client(W, { sheet = true, lostSheet = true })
  E = W.poster(her); E = W.poster(full)
  check(T .. "sheet refused later: class picture", E.face.stage == "class" and E.icon._tex == Look.TEX.classes)

  -- 4) a client with the atlas only
  p = H.client(W, { atlas = { ["raceicon128-human-male"] = true, ["raceicon128-skyborne-female-c60"] = true, ["raceicon-undead-female"] = true } })
  check(T .. "atlas: api there, no sheet", p.atlas and not p.sheet)
  E = W.poster(sky)
  check(T .. "atlas: Skyborne", E.face.stage == "race" and E.icon._atlas == "raceicon128-skyborne-female-c60", E.icon._atlas)
  E = W.poster(her)
  check(T .. "atlas: undead under its atlas name", E.face.stage == "race" and E.icon._atlas == "raceicon-undead-female", E.icon._atlas)
  E = W.poster(full)
  check(T .. "atlas unknown to the client: class picture", E.face.stage == "class" and E.icon._tex == Look.TEX.classes and E.icon._atlas == nil)
  -- the answers of a client that says the same for a path that does not exist prove nothing
  H.client(W, {})
  check(T .. "blind client: nothing proven", not Look.FacesReady())
  rawset(G, "GetFileIDFromPath", function(x) return x == Look.RACE_SHEET and 131152 or 0 end)
  check(T .. "proof by the path's file id", Look.FaceProof(true).sheet == "file", Look.FaceProof().sheet)
  rawset(G, "GetFileIDFromPath", function() return 7 end)
  check(T .. "same id for everything: no proof", not Look.FaceProof(true).sheet)
  rawset(G, "GetFileIDFromPath", nil)

  -- 5) the alarm uses the same photo
  H.client(W, { sheet = true })
  if W.shown("DeathNoteFrame") then ns:Fire("TOGGLE_UI"); W.tick() end
  live = nil
  W.slash("test"); W.tick(1)            -- the test alarm shows rank 1 of Wanted
  local pop = W.frame("DeathNoteAlert")
  check(T .. "alarm without him: race picture and badge", pop and pop:IsShown() and pop.face.stage == "race" and pop.icon:IsVisible()
    and pop.face.badge:IsVisible() and pop.icon._tex == Look.RACE_SHEET, pop and pop.face and pop.face.stage)
  check(T .. "alarm: badge inside its photo", pop and H.inside(W, pop.face.rim, pop.face.parent))
  W.settle()
  live = full
  W.slash("test"); W.tick(1)
  check(T .. "alarm with his model: no picture, no badge over it", pop and pop:IsShown() and pop.model:IsShown() and not pop.icon:IsShown()
    and not pop.face.badge:IsShown() and not pop.face.rim:IsShown())
  local n, first = W.errors()
  check(T .. "no errors", n == 0, first)
end
GitBase.Clean()
J.done("gesicht200 gesicht")
