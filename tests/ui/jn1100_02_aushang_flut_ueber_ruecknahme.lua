-- jn02: the brake of fix L7 (raises of one poster on one target: one notice per 30 min) does not hold for taking back
-- and posting again (fix L4: fresh, "is news"). A guildmate who toggles 1g / 0g every 70 s makes every member's board
-- pop up with its sound once a minute, as long as he likes: the flood of L7 by another door.
-- usage: luajit jn1100_02_aushang_flut_ueber_ruecknahme.lua <project>   (exit 1 while it stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local W = X.world("deDE")
local N = W.ns.Notice
local KEY = "Ziel-Eins"
for i = 1, 8 do
  W.bounty(KEY, "Anna", 1, _G.time() - 2)
  W.tick(35); W.settle()
  W.gmsg(W.P.EncodeBounty(KEY, "Anna Wurst", 0, _G.time() - 1), "Anna Wurst-Forever")
  W.tick(35); W.settle()
end
check("8 mal ausloben und zuruecknehmen in rund 10 Minuten: hoechstens 2 Meldungen", #W.boards <= 2, #W.boards)
local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("jn02 aushang flut ueber ruecknahme")
