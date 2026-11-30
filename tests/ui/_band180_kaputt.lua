-- 1.8.0 band fixer (B-7): a test cover "kaputt" (only in the tests, never in the addon folder) with the data of
-- _G.DN_KAPUTT, loaded like an addon file after the covers (tests/ui/band180_kaputt.lua sets the data per case).
local _, ns = ...
if type(ns) == "table" and ns.Theme and ns.Theme.Register and type(_G.DN_KAPUTT) == "table" then ns.Theme.Register("kaputt", _G.DN_KAPUTT) end
