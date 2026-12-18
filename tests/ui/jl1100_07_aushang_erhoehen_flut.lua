-- jl07: a raised bounty counts as news every time. One guildmate who raises his bounty by 1g a minute (a joker, a
-- changed client) makes a notice with sound pop up at every member once a minute, as long as he likes: the only brake
-- is the general gap of Notice.GAP seconds, there is none per poster and target. Proof: five raises of 1g, each a
-- little more than GAP apart: six notices in about seven minutes. (Expected here: the first notice and at most one
-- more for the raises of this short time.)
-- usage: luajit jl1100_07_aushang_erhoehen_flut.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local W = X.world("deDE")
local N = W.ns.Notice
local KEY = "Ziel-Eins"
local t0 = _G.time()
W.bounty(KEY, "Anna", 50, _G.time() - 5)
W.tick(N.GAP + N.GATHER + 2); W.settle()
check("Vorbedingung: das Kopfgeld wird gemeldet", #W.boards == 1, #W.boards)
for i = 1, 5 do
  W.bounty(KEY, "Anna", 50 + i, _G.time() - 5)
  W.tick(N.GAP + N.GATHER + 2); W.settle()
end
local mins = math.floor((_G.time() - t0) / 60 + 0.5)
check("fuenf Erhoehungen um je 1g in " .. mins .. " min: hoechstens eine weitere Meldung", #W.boards <= 2, #W.boards)
X.done("jl07 aushang erhoehen")
