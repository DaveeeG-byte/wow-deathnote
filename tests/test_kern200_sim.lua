-- Most Wanted, core: a short run of the simulation (tests/sim200, 14 days). While the store is not full, the tiers are
-- exactly those of the plainest count over all statements; the bounds of time are wide (a busy machine).
local DIR = arg[0]:match("^(.*)/") or "."
package.path = DIR .. "/sim200/?.lua;" .. DIR .. "/?.lua;" .. package.path
local S = require("sim")
local M = require("mock_wow")
local eq, ok = M.eq, M.ok

M.test("150 senders: the same tiers as a plain count without caps", function()
  local r = S.run({ senders = 150, share = 0.05, coverage = 0.5, normal = 0.3, ganker = 8, repeats = 2, check = true, strict = true })
  ok(r.killers <= 480, "the store is not full"); ok(r.truthN >= 10, r.truthN)
  for x, t in pairs(r.truth) do eq(r.tiers[x], t, "killer " .. x) end
  for x, t in pairs(r.tiers) do eq(t, r.truth[x], "killer " .. x) end
  ok(r.avg < 1, "ms per message: " .. r.avg)
end)
M.test("a full store: capped, and gankers stand in the list", function()
  local r = S.run({ senders = 300, share = 0.02, coverage = 0.1, normal = 0.5, ganker = 10, repeats = 1 })
  ok(r.killers <= 500); ok(r.kb < 5 * 1024, r.kb); ok(r.rows >= 5 and r.rightTop >= r.rows * 0.8, r.rightTop .. "/" .. r.rows)
end)
M.done("test_kern200_sim")
