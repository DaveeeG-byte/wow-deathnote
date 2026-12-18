-- jn01: "Empty guild book" is no end of a bounty (fix L4), but the list of the emptied pairs lives only in the session
-- (Bounty.lua `emptied`). Empty the guild book, then /reload (or log out) before the poster's next answer: the same
-- bounty, reported long ago, comes back as "fresh", the board forgets its memory and reports it a second time.
-- usage: luajit jn1100_01_aushang_leeren_dann_reload.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_an1100.lua")
local check = X.check
local KEY = "Ziel-Eins"
local W = X.world("deDE")
local T0 = _G.time() - 600
W.bounty(KEY, "Anna", 50, T0)
W.tick(W.ns.Notice.GAP + W.ns.Notice.GATHER + 2); W.settle()
check("Vorbedingung: das Kopfgeld wird einmal gemeldet", #W.boards == 1, #W.boards)
-- control: emptied and heard again in the same session: no second notice (the fix of L4 holds here)
W.ns.Guild.Clear()
W.bounty(KEY, "Anna", 50, T0)
W.tick(W.ns.Notice.GAP + W.ns.Notice.GATHER + 2); W.settle()
check("Kontrolle: leeren und in derselben Sitzung wieder gehoert: keine zweite Meldung", #W.boards == 1, #W.boards)
-- emptied, then /reload, then the poster's answer brings the same bounty back
W.ns.Guild.Clear()
local db = _G.DeathNoteDB
local W2 = X.world("deDE", { db = db })
W2.bounty(KEY, "Anna", 50, T0)
W2.tick(W2.ns.Notice.GAP + W2.ns.Notice.GATHER + 2); W2.settle()
check("leeren, /reload, dasselbe Kopfgeld wieder gehoert: keine Meldung", #W2.boards == 0, #W2.boards)
local n, e = W2.errs()
check("keine Fehler", n == 0, e)
X.done("jn01 aushang leeren dann reload")
