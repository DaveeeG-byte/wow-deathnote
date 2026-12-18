-- 1.10.0 announce (L11 of the hunt): the rules of the notice board that had no test of their own: a muted friend as the
-- poster, an own char as the poster and as the target, a guildmate as the target, the cap of the memory when marking
-- and the cap of the waiting list. Through Notice.OnBounty / OnHunt directly (the logic in front drops most of these
-- earlier; the board must hold on its own). All names are made up.
local X = dofile((arg[0]:match("^(.*)/") or ".") .. "/_an1100.lua")
local check = X.check

local W = X.world("deDE")
local ns, N = W.ns, W.ns.Notice
local function row(key, by, g) return { key = key, by = by, g = g or 50, src = "guild", fresh = true } end
local function count() return N.Pending() end
N.Reset()

-- a muted friend as the poster
local F = ns.Friends
local muted, any = F.Muted, F.AnyMuted
F.Muted = function(c) return c == "Stumm Freund" end
F.AnyMuted = function() return true end
N.OnBounty(row("Ziel-Eins", "Stumm Freund"))
N.OnHunt({ key = "Ziel-Eins", by = "Stumm Freund", src = "friends" })
check("stummer Freund: nichts", count() == 0, count())
F.Muted, F.AnyMuted = muted, any

-- an own char as the poster, an own char and a guildmate as the target
local db = ns.Store.DB()
db.friends = db.friends or {}
db.friends.mine = db.friends.mine or {}
db.friends.mine["Zweit Wurst"] = true
N.OnBounty(row("Ziel-Zwei", "Zweit Wurst"))
check("eigener Char als Auslober: nichts", count() == 0, count())
N.OnBounty(row("Zweit-Wurst", "Anna Wurst"))
check("eigener Char als Ziel: nichts", count() == 0, count())
local gm = ns.Guild.IsGuildmate
ns.Guild.IsGuildmate = function(k) return k == "Kollege-Gilde" or k == "Kollege Gilde" end
N.OnBounty(row("Kollege-Gilde", "Anna Wurst"))
check("Gildie als Ziel: nichts", count() == 0, count())
ns.Guild.IsGuildmate = gm

-- the cap of the waiting list
for i = 1, N.PENDING_MAX + 10 do N.OnBounty(row("Warte-" .. i, "Anna Wurst")) end
check("Deckel der Warteliste", count() == N.PENDING_MAX, count())
N.Reset()

-- the cap of the memory when marking
local seen = db.announce and db.announce.seen or {}
for k in pairs(seen) do seen[k] = nil end
for i = 1, N.SEEN_MAX + 20 do N.Mark("B", "Merk-" .. i, "Anna Wurst", 10) end
local c = 0
for _ in pairs(db.announce.seen) do c = c + 1 end
check("Deckel des Gedaechtnisses beim Merken", c <= N.SEEN_MAX and c > 0, c)

local n, e = W.errs()
check("keine Fehler", n == 0, e)
X.done("an1100 regeln")
