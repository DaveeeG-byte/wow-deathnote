-- after-hunt 200 c 01 (behind the switch): the poster's book and the shooter's book followed two different rules for the
-- same letter. Debt.Book asks Debt.Mixed of the poster's OPEN debts to the shooter; RB.Incoming asked it of its lists,
-- and those also hold records of guild and friends the poster has ALREADY named as paid whose gold this book never saw
-- (guildEarned: state "paid", not got). Two debts in reach, 30g (older) and 50g, a letter with 50g: the poster books the
-- 30g (oldest), the shooter confirmed the 50g (exact sum).
-- (The first version of this proof built the lists by hand as RB.Incoming built them; here two real clients do it, so
-- that the function itself is asked.)
-- Run from the project root: luajit tests/jagd200/nach_c_01_zwei_regeln.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, D, G, KEY, KEY2 = F.soll, F.D, F.G, F.KEY, F.KEY2
-- the guild debt of `old` gold is marked as paid by a click, way = how it is said to have gone out
local function brief(old, way)
  F.lauf("guild debt of " .. old .. "g said paid (" .. way .. ")", function()
    local W, _, a, b = F.runde(2, { { guild = G }, { guild = G }, wait = 90 })
    F.wanted(a, KEY2); F.wanted(b, KEY2); W.run(6)
    b.ns.Guild.SetBounty(KEY, old); W.run(20)
    F.toetet(a); W.run(70)
    soll("setup: the guild debt is said to be paid", b.De.Pay(D.claims(b)[1], way) == true); W.run(30)
    soll("setup: the shooter knows, and never saw the gold", D.earned(a)[1].state == "paid" and not D.earned(a)[1].got)
    soll("setup: two bounties in reach", b.B.Post(KEY, 30) == true and b.B.Post(KEY2, 50) == true); W.run(90)
    F.toetet(a); W.run(70); F.toetet(a, F.K.GUID2); W.run(70)
    local list, sum = b.De.Owed()
    soll("setup: 30g (older) and 50g open", #list == 2 and sum == 80 and #a.B.Earned() == 2, #list .. " / " .. sum .. " / " .. #a.B.Earned())
    b.env.C_ChatInfo.SendAddonMessage = function() return 0 end   -- (the letter is there before the poster's word)
    F.brief(b, a, 50); F.nimmt(a)
    local p, s
    for _, c in ipairs(b.B.Claims()) do if c.state == "paid" then p = (p or 0) + c.g end end
    for _, x in ipairs(a.B.Earned()) do if x.state == "paid" then s = (s or 0) + x.g end end
    soll("the poster books the oldest debt in reach (30g)", p == 30, p)
    soll("the shooter lays the same 50g on the same debt", s == p, "poster " .. tostring(p) .. "g, shooter " .. tostring(s) .. "g")
    soll("the guild record waits on for its gold", not D.earned(a)[1].got)
  end)
end
brief(100, "mail")
brief(100, "hand")
brief(40, "hand")
F.fertig()
