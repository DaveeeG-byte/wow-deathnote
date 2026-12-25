-- Hunt 200 tempo, find 8: on a client that has the race pictures only as atlases (no proof of the sheet), every photo asks
-- C_Texture.GetAtlasInfo again: Look.RacePicture -> Look.RaceAtlas (up to 3 names) and Look.FacesReady -> Look.RaceAtlas
-- once more, for every photo on every refresh (6 calls per photo here; the list of the tab "in reach" has a photo per row). The answer never changes in a session; nothing keeps it.
--   luajit tests/jagd200/tempo_08_gesicht_atlas.lua
local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
jit.off()
arg = { [0] = T.ROOT .. "/tests/ui/x.lua", T.ROOT }
local H = dofile(T.ROOT .. "/tests/ui/_gesicht200.lua")
local W = H.world("notebook", "deDE")
local ns = W.ns
-- the client knows only the last of the three atlas names (the worst order), and no sheet
local atlas = { ["raceicon128-human-male-c60"] = true, ["raceicon128-orc-female-c60"] = true }
H.client(W, { atlas = atlas })
local asked = 0
local CT = rawget(W.G, "C_Texture")
local info = CT.GetAtlasInfo
CT.GetAtlasInfo = function(name) asked = asked + 1; return info(name) end
for i = 1, 12 do W.kill("F" .. T.word(i), "Feind", 1, { race = i % 2 == 0 and "Human" or "Orc", sex = i % 2 == 0 and 2 or 3 }) end
local E = W.poster(ns.Util.KeyFor("F" .. T.word(2), "Feind"))
local stage = E.face and E.face.stage
asked = 0
ns.UI.Refresh()
local once = asked
asked = 0
for _ = 1, 10 do ns.UI.Refresh() end
print(("  the book open with one poster (its photo: %s): one refresh asks GetAtlasInfo %d times, ten more refreshes %d times")
  :format(tostring(stage), once, asked))
T.check("the poster shows the race picture from the atlas", stage == "race", stage)
T.check("a refresh of the list that changes nothing asks the client for no atlas again", asked == 0, asked .. " calls in 10 refreshes")
T.done()
