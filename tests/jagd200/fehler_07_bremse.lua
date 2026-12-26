-- Hunt 200 "fehler" 7: one muted flooder brakes every honest client by the factor 16.
-- RealmNet.lua hear(): tickLoad(1) counts a message of the channel before the sender is looked at, so the messages of a
-- sender who is muted (flood) still drive Net.Brake(). From 240 messages a minute on (four characters at one a second,
-- or one client the server does not throttle) the distance between two own messages is 32 s instead of 2 s and a
-- round of repetitions comes every 4 hours instead of every 15 minutes, with one statement instead of four.
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok

test("the messages of a muted sender do not brake my own sending", function()
  local W, X, a = F.world(1)
  for minute = 1, 3 do
    for i = 1, 250 do
      F.forge(a, "Laut Schreier", "D", { "Grimm Zorn", "", "r", 60, "Nacht", time() - 60, 1434, 40, "", 9, "000" })
    end
    W.run(60)
  end
  ok(a.ns.Realm.Muted("Laut Schreier-Forever"), "he is muted")
  for i = 1, 250 do F.forge(a, "Laut Schreier", "D", { "Grimm Zorn", "", "r", 60, "Nacht", time() - 60, 1434, 40, "", 9, "000" }) end
  print(("  brake while only a muted sender talks: %s"):format(tostring(a.ns.RealmNet.Brake())))
  eq(a.ns.RealmNet.Brake(), 1)
end)

M.done("fehler_07_bremse")
