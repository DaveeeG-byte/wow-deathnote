-- Hunt 200 "fehler" 3: two senders write a free text under the name of a wanted player.
-- Realm.lua agree(): the killer's guild is shown once two different victims name the same one, and the NEWEST statement
-- wins. A statement may lie up to CLOCK_SLACK in the future, so two throwaway characters are always the newest: they
-- replace the guild ten honest victims named by any text of letters and spaces (96 bytes). Rule "no free text".
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_fehler.lua")
local M, N, test, eq, ok = F.M, F.N, F.test, F.eq, F.ok

test("the guild shown under a wanted name stays the one his ten victims named", function()
  local W, X, a = F.world(1)
  F.wanted(a, "Taeter Lamm")
  eq(a.ns.Realm.Get("Taeter-Lamm").guild, "Nacht")
  local text = "Betrueger und Dieb kauft nicht bei ihm"
  for _, s in ipairs({ "Emil Rot", "Frida Blau" }) do
    F.forge(a, s, "D", { "Taeter Lamm", "", "r", 60, text, time() + 500, 1434, 40, "", 9, "000" })
  end
  W.run(10)
  print("  guild shown now: " .. tostring(a.ns.Realm.Get("Taeter-Lamm").guild))
  eq(a.ns.Realm.Get("Taeter-Lamm").guild, "Nacht")
end)

M.done("fehler_03_gildentext")
