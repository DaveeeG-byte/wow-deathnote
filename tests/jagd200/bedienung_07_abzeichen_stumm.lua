-- hunt 200 bedienung 07: the badges on the sheet of an avenger are a sign and two or three words; only "First of the
-- week" explains itself in a tooltip. "Three different ones" (of what?), "Bounty cashed", "Most Wanted killed" say
-- nothing when the mouse is on them. And my own line says "no catch yet" right above "1 still without a witness".
-- Run from the project root: luajit tests/jagd200/bedienung_07_abzeichen_stumm.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local A = D.A
local W = A.world("notebook", "deDE")
local L, G = W.L, W.G
W.most(1); W.wanted(3); W.pass()
local function T(i) return "W" .. D.Q.word(i) .. " Gesucht" end
W.catch("Anna Berg", T(1), { w = 2 }); W.catch("Anna Berg", T(2), { w = 1 }); W.catch("Anna Berg", T(3), { w = 1 })
W.catch("Anna Berg", "M" .. D.Q.word(1) .. " Meist", { w = 0, paid = true })
W.catch(W.ME, T(1), { w = 0 })
local left, S = W.board()
local shown
G.GameTooltip.SetText = function() shown = true end
G.GameTooltip.AddLine = function() shown = true end
local n, mute = 0, {}
for _, b in ipairs(S.badges) do
  if b:IsVisible() then
    n = n + 1
    shown = false
    b._scripts.OnEnter(b)
    if not shown then mute[#mute + 1] = b.word end
  end
end
check("setup: four badges", n == 4, n)
check("every badge says in a tooltip what it stands for", #mute == 0, #mute .. " without: " .. table.concat(mute, ", "))
local me = left.me
local line = (me.text and me.text._text or "") .. " / " .. (me.sub and me.sub._text or "")
check("my line does not say 'no catch yet' while one of mine waits for a witness",
  not (line:find(L.AV_YOU_NONE, 1, true) and line:find("1", 1, true)), line)
D.done("bedienung 07 abzeichen stumm")
