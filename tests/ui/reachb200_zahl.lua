-- 2.0.0 reach bounty: the number beside "Claims" (and the red one of the tab Bounties) says the same as the head of the
-- list: claims of guild and friends and those in reach together. The red number of the tab leaves out those that carry
-- their digit on the tab in reach (after-hunt 45: one thing, one digit); the part off: all of them.
--   luajit tests/ui/reachb200_zahl.lua .
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reachb200.lua")
local check = B.check
local W = B.world("notebook", "deDE", { me = "Berta Senf" })
local ns, L = W.ns, W.L
local t0 = _G.time()
W.B.Post(B.KEY, 50)
W.AM.epoch = W.AM.epoch + 300
local function reach(who, dt) W.net.inject(who, "C", { "Berta Senf", B.KEY, tostring(t0 + dt), tostring(t0), "1434" }, 60, "Berta Senf"); W.net.deliver() end
local function word()      -- the number beside the word, 0 without one
  local _, LP = ns.UI.Kit.Frames()
  for _, b in ipairs(LP.buViews.items) do if b.view == "claims" then return tonumber((b.text._text or ""):match("(%d+)$")) or 0, b.text._text end end
end
local function head() for _, h in ipairs(ns.UI.Kit.Data()) do if h.fdSec == "owe" then return h.n end end return 0 end
local function tab() return tonumber((W.tab("bounty").text._text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("(%d+)$")) end
local function open() ns.FeudUI.ShowClaims(); W.tick(); W.settle() end
local function same(what, n, t)      -- t: the number of the tab, when it is another one
  t = t or n
  check(what .. ": word and head say " .. n .. ", the tab " .. t, word() == n and head() == n and (n == 0 or (tab() or 0) == t),
  tostring(word()) .. " " .. head() .. " " .. tostring(W.tab("bounty").text._text))
end

ns.UI.Kit.Frames()
ns:Fire("TOGGLE_UI"); W.tick(); open()
same("nothing claimed", 0)
reach("Anton Wurst", 100); W.tick(1); W.settle()
same("a claim in reach, the page open", 1, 0)
reach("Dora Lang", 200); W.tick(1); open()
same("a later one on the same bounty only waits", 1, 0)
ns.Feud.AddClaim("Grimm-Bart", "Grimm Bart", "Cora Klee", t0, 30, ns.Util.PlayerFullName(), t0 - 60); open()
same("with one of the guild", 2, 1)
W.R.SetJoin(false); open()
same("the part off: a debt stays a debt", 2)
W.R.SetJoin(true); W.tick(2); open()
same("on again", 2, 1)
W.B.Decide(W.B.Claims()[1].state == "open" and W.B.Claims()[1] or W.B.Claims()[2], "paid", "hand"); W.settle(); open()
check("paid: word and head still agree", word() == head(), word() .. " " .. head())
check("no error", W.errors() == 0, select(2, W.errors()))
B.done("reachb200 zahl")
