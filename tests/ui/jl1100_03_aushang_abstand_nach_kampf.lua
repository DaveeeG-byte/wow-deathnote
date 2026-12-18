-- jl03: "at most one notice per Notice.GAP seconds" holds only where a notice is planned (plan()). flush() itself does
-- not look at the time of the last notice, and a timer of an earlier plan stays armed when a flush from elsewhere
-- (the end of a fight, the retry) empties the list first. The next arrival finds `planned` still set, plans nothing
-- and is shown by the stale timer: a second notice a few seconds after the first.
-- Way: bounty 1, fight starts (it waits), bounty 2 (new timer), fight ends (one notice for both), the player clicks it
-- away, bounty 3 arrives: second notice within seconds.
-- usage: luajit jl1100_03_aushang_abstand_nach_kampf.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local W = X.world("deDE")
local AM, N = W.AM, W.ns.Notice
local function combat(on)
  local fn = function() return on end
  _G.InCombatLockdown = fn
  rawset(W.G, "InCombatLockdown", fn)
end
W.bounty("Ziel-Eins", "Anna", 50)
combat(true)
W.tick(N.GATHER + 1)
check("Vorbedingung: im Kampf keine Meldung", #W.boards == 0, #W.boards)
W.bounty("Ziel-Zwei", "Bert", 60)
W.tick(1)
combat(false); AM.FireEvent("PLAYER_REGEN_ENABLED"); W.tick(0.5)
check("Vorbedingung: nach dem Kampf eine Meldung fuer beide", #W.boards == 1 and W.boards[1].many == true, #W.boards)
local b = W.banner(); if b then b:Hide() end      -- the player clicks it away
W.tick(0.5)
W.bounty("Ziel-Drei", "Cora", 70)
W.tick(N.GATHER + 2)
W.settle()                                           -- 15 s more: still far inside the 60 s
check("keine zweite Meldung binnen " .. N.GAP .. " s nach der ersten", #W.boards == 1, #W.boards)
W.tick(N.GAP + N.GATHER + 2); W.settle()
check("das dritte Kopfgeld kommt danach (nichts geht verloren)", #W.boards == 2, #W.boards)
local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("jl03 aushang abstand")
