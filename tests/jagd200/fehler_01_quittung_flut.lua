-- Hunt 200 "fehler" 1: forged claims (C) use up four fifths of the send budget of ANY client that takes part.
-- RealmBounty.ON.C answers every claim it does not know with a receipt Q (s = 3, "no bounty"), also when this client
-- never posted a bounty at all. Each Q is booked against the client's own budget (SEND_PER_HOUR = 50; the kind Q may
-- take 40 of it). Three senders may send 20 C an hour each (LIMIT.C), nobody is muted for it: 40 forced whispers an
-- hour, 10 messages an hour are left for the own statements, bounties and repetitions (a round of repetitions alone
-- wants 16).
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok

test("claims of strangers on bounties that never were do not use up my send budget", function()
  local W, X, a = F.world(2)
  eq(#a.ns.RealmBounty.OwnList(), 0, "Anton never posted a bounty")
  -- one hour: three strangers, each within his own limits (4 a minute, 20 an hour)
  for round = 1, 20 do
    for _, s in ipairs({ "Emil Rot", "Frida Blau", "Gerd Gelb" }) do
      F.forge(a, s, "C", { "Anton Wurst", "Taeter-Lamm", time() - 30, time() - 3600, 1434 }, 60, "WHISPER")
    end
    W.run(180)
  end
  eq(N.count(a, "mutes"), 0, "nobody was over a limit")
  local q = N.count(a, "sent.Q")
  print(("  receipts sent for nothing in one hour: %d of a budget of %d, still waiting: %d"):format(q, a.ns.Realm.C.SEND_PER_HOUR,
    N.count(a, "queue")))
  ok(q <= 6, "at most a handful of answers to strangers in an hour, got " .. q)
end)

M.done("fehler_01_quittung_flut")
