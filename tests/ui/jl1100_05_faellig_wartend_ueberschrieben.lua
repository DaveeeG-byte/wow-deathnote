-- jl05: a notice "Bounty due" that has to wait (fight, instance, battleground) lies in one place per kind, "the newer
-- one takes it" (Extras.Debt). Two kills on own bounties during one raid evening (more than DUE_DELAY apart): the
-- second notice replaces the first; after the raid the poster is told about the last debt only, the sum on the notice
-- is too small and the first shooter is never named.
-- usage: luajit jl1100_05_faellig_wartend_ueberschrieben.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
local W = X.world("deDE")
local ns, BM, AM = W.ns, W.BM, W.AM
for _, f in ipairs({ "Debt.lua", "DebtUI.lua" }) do BM.Load(X.DIR .. "/DeathNote/" .. f, ns) end
local DU = ns.DebtUI
local Gold = function(g) return ns.UI.Kit.GF.Gold(g) end
local me = ns.Util.PlayerFullName()
local banner = function() return rawget(BM.G, "DeathNoteBanner") end
local function shown() local b = banner(); return b and b:IsShown() and b.debt or nil end
local nb = 0
local function claim(by, g, ago, key)
  nb = nb + 1
  return ns.Feud.AddClaim(key, key:gsub("%-", " "), by, time() - (ago or 60), g, me, time() - 30 * 86400 + nb)
end
local function combat(on)
  local fn = function() return on end
  _G.InCombatLockdown = fn
  rawset(W.G, "InCombatLockdown", fn)
end
do local b = banner(); if b then b:Hide() end; W.tick(1) end
combat(true)
claim("Anna Wurst", 50, 60, "Taeter-Lamm")
W.tick(DU.DUE_DELAY + 0.5)
check("Vorbedingung: die erste Meldung wartet", shown() == nil and ns.Extras.DebtWaiting("due") ~= nil)
W.tick(300)
claim("Bert Klee", 80, 30, "Rabe-Schwarz")
W.tick(DU.DUE_DELAY + 0.5)
combat(false); AM.FireEvent("PLAYER_REGEN_ENABLED"); W.tick(3)
local b = banner()
check("Vorbedingung: nach dem Kampf steht 'Kopfgeld faellig'", shown() == "due", shown())
check("die Meldung nennt beide Schulden (130g)", b and b.name._text == Gold(130), b and b.name._text)
W.settle(); W.tick(30); W.settle()
local _, sum = ns.Debt.Owed()
check("Vorbedingung: offen sind 130g", sum == 130, sum)
X.done("jl05 faellig wartend")
