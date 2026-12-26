-- Hunt 200 (feature), finding 2: "stop at any time" (plan 9, button "Nicht mehr mitmachen", House Rules) with an own
-- bounty for all still running. The poster's book leaves the channel at once and sends no taking back: everybody else
-- goes on showing the bounty with its gold for up to 7 days, a shooter's claim is never answered, and after 7 days he
-- can only say "not received". The promise stands on every list while its poster hears nothing any more.
-- Red while the bounty of somebody who stopped still stands for the others.
package.path = "tests/?.lua;" .. package.path
local T = require("_kopf200")
local KEY = T.KEY
local bad = 0
local function check(what, ok, more) if not ok then bad = bad + 1; print("FAIL: " .. what .. (more and (" [" .. tostring(more) .. "]") or "")) else print("ok:   " .. what) end end

local b, a, c, net = T.drei(50)          -- Berta posts 50 gold, Anton and Cora see it
assert(c.B.Has(KEY) and (c.B.Total(KEY)) == 50)
local n0 = #net.sent
b.R.SetJoin(false)                       -- what the button "Nicht mehr mitmachen" and the switch in the House Rules do
T.lauf(5)
local took = 0
for i = n0 + 1, #net.sent do if net.sent[i].kind == "b" and net.sent[i].from == "Berta Senf" then took = took + 1 end end
check("leaving takes the own bounty back (a message b goes out before the channel is left)", took == 1, took)
check("the onlooker no longer sees the bounty of somebody who stopped", not c.B.Has(KEY), (c.B.Total(KEY)))
T.toetet(a); T.lauf()
local x = a.B.Earned()[1]
check("the shooter earns no record on a bounty whose poster cannot hear his claim", x == nil, x and x.state)
os.exit(bad == 0 and 0 or 1)
