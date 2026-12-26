-- Hunt 200 "fehler" 4: ten bounties of one gold close a target for every honest poster.
-- RealmBounty.ON.B keeps at most PER_TARGET = 10 posters per target and takes them as they come ("full" for the
-- eleventh, however much he offers). Nothing is asked of a poster (no level, no gold: one gold, a fresh character).
-- Ten throwaway characters post one gold each on a most wanted player: for 7 days every client that heard them drops
-- the real bounties on him. The posters need not stay online.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok

test("a real bounty of 500 gold is shown although ten bounties of one gold came first", function()
  local W, X, a = F.world(1)
  F.wanted(a, "Taeter Lamm")
  for i = 1, 10 do
    F.forge(a, "Wegwerf" .. string.char(96 + i) .. " Rot", "B", { "Taeter-Lamm", 1, time() - i }, 1)
  end
  W.run(5)
  eq((a.ns.RealmBounty.Total("Taeter-Lamm")), 10)
  F.forge(a, "Ehrlich Zahler", "B", { "Taeter-Lamm", 500, time() }, 60)
  W.run(5)
  local sum, n = a.ns.RealmBounty.Total("Taeter-Lamm")
  print(("  gold on him: %d by %d posters, dropped as full: %s"):format(sum, n, tostring(a.ns.RealmBounty.Counters()["drop.B.full"])))
  ok(sum >= 500, "the 500 gold are on the board")
end)

M.done("fehler_04_zehn_plaetze")
