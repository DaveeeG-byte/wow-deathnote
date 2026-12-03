-- 1.9.0 fix round (jk25, decision F2): a guild chat line planned but lost by a reload is never sent by itself; the
-- sheet of the own kill in Bounties > Cashed keeps the button "Announce in guild chat" while nothing went out for that
-- kill, and drops it once it did. Names made up. Usage: luajit tests/ui/kg190_fix_ansage.lua <project>
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_cu170.lua")
local check = X.check
local W = X.world("deDE")
local ns, L = W.ns, W.L
local said = {}
rawset(_G, "SendChatMessage", function(text, ch) said[#said + 1] = { text, ch } end)
local t = time() - 60
table.insert(ns.Claim.Earned(), 1, { key = "Taeter-Lamm", name = "Taeter Lamm", owner = "Berta Wurst",
  char = ns.Util.PlayerFullName(), t = t, g = 50, via = "guild", state = "sent", at = t })
W.open(); W.tab("bounty"); ns.BountyUI.SetView("cashed"); W.settle()
local S = select(4, W.frames()).bounty
check("Blatt der eigenen Zeile", S and S:IsVisible())
check("Knopf Im Gildenchat ansagen da", S.bB:IsVisible() and S.bB.text._text == L.ACT_PAYDAY_SAY, S.bB.text._text)
W.click(S.bB); W.tick(); W.settle()
check("eine Zeile in GUILD", #said == 1 and said[1][2] == "GUILD", #said)
check("danach kein Knopf mehr", not S.bB:IsVisible())
local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("kg190_fix_ansage")
