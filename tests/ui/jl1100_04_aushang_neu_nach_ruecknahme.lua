-- jl04: the memory of the notice board (announce.seen) is never told that a bounty ended. Anna puts 50g on a target,
-- the book reports it; she takes it back (or it is cashed and taken back by "paid"); later she posts 50g on the same
-- target again: a new promise before the guild, but the board stays silent for SEEN_DAYS days (only more gold than
-- last time would count as news).
-- usage: luajit jl1100_04_aushang_neu_nach_ruecknahme.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local W = X.world("deDE")
local ns, N = W.ns, W.ns.Notice
local KEY = "Ziel-Eins"
local function stands()
  local ok, sum = pcall(ns.Bounty.Others, KEY)
  return ok and tonumber(sum) or 0
end
W.bounty(KEY, "Anna", 50, _G.time() - 60)
W.tick(N.GAP + N.GATHER + 2); W.settle()
check("Vorbedingung: das erste Kopfgeld wird gemeldet", #W.boards == 1, #W.boards)
check("Vorbedingung: es steht (50g)", stands() == 50, stands())
local off = W.P.EncodeBounty(KEY, "Anna Wurst", 0, _G.time() - 5)
check("Vorbedingung: Ruecknahme baubar", type(off) == "string")
if off then W.gmsg(off, "Anna Wurst-Forever") end
W.tick(5)
check("Vorbedingung: zurueckgenommen", stands() == 0, stands())
W.tick(3600); W.settle()
W.bounty(KEY, "Anna", 50, _G.time() - 10)
W.tick(N.GAP + N.GATHER + 2); W.settle()
check("Vorbedingung: das neue Kopfgeld steht (50g)", stands() == 50, stands())
check("ein neu ausgelobtes Kopfgeld nach der Ruecknahme wird wieder gemeldet", #W.boards == 2, #W.boards)
local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("jl04 aushang nach ruecknahme")
