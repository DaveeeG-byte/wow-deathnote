-- after-hunt 200 a 45, 46: the same open claim stood as a red digit on two tabs ("in reach" and Bounties), and gold only
-- granted to me counted although no click of mine settles it. One thing, one digit; only what I can settle counts.
-- Run from the project root: luajit tests/jagd200/nach_a_45_eine_ziffer.lua
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check, B = D.check, D.B
local W = B.world("notebook", "deDE", { me = "Berta Senf" })
local L, ns = W.L, W.ns
local function digit(id) return tonumber((W.tab(id).text._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):match("(%d+)$")) or 0 end
local function both() return digit("reach") .. " " .. digit("bounty") end
W.open()
local t0 = _G.time()
W.B.Post(B.KEY, 50)
W.AM.epoch = W.AM.epoch + 300
W.hear({ W.msg("Anton Wurst", "C", { "Berta Senf", B.KEY, t0 + 100, t0, 1434 }, "Berta Senf") }); W.settle()
check("one claim in reach: one digit, on the tab in reach", both() == "1 0", both())
ns.Feud.AddClaim("Grimm-Bart", "Grimm Bart", "Cora Klee", t0, 30, ns.Util.PlayerFullName(), t0 - 60)
ns:Fire("CLAIMS_CHANGED"); ns.UI.SetFilter("wanted"); W.settle()
check("a claim of the guild besides: each on its own tab", both() == "1 1", both())
W.R.SetJoin(false); W.settle(); ns.UI.SetFilter("wanted"); W.settle()
check("stopped: the debt in reach is settled in Bounties, its digit stands there", both() == "0 2", both())
W.R.SetJoin(true); W.settle(); ns.UI.SetFilter("wanted"); W.settle()
check("in again: back on its tab", both() == "1 1", both())
W.B.Decide(W.B.Claims()[1], "paid", "hand"); W.settle(); ns.UI.SetFilter("wanted"); W.settle()
check("paid: only the one of the guild is left", both() == "0 1", both())
-- gold that is mine
local x = { key = B.KEY, name = "Taeter Lamm", owner = "Dora Lang", char = "Berta Senf", g = 40, t = t0, b = t0 - 9, state = "sent", at = t0, via = "realm" }
table.insert(W.B.Earned(), x)
local function state(s) x.state = s; ns:Fire("REALM_EARNED_CHANGED", x, "sent"); W.settle(); ns.UI.SetFilter("wanted"); W.settle(); return digit("reach") end
check("granted, not paid: nothing I could do, no digit", state("open") == 0, digit("reach"))
check("reported as paid: my word is asked, the digit", state("reported") == 1, digit("reach"))
W.B.ConfirmReceived(x, "hand"); W.settle(); ns.UI.SetFilter("wanted"); W.settle()
check("one click settles it: the digit goes", digit("reach") == 0, digit("reach"))
check("no error", W.errors() == 0, select(2, W.errors()))
D.done("nach a 45 eine ziffer")
