-- ja22: friends who share no guild. The G after the login (with the question) goes out 30 s after the login
-- (Ranking.SEND_DELAY), but only to friends who answered a hello in this session (Friends.SendTo), and the hello to
-- friends goes out 22 to 34 s after the login, its answer 2 to 8 s later. In most sessions no friend is "live" at
-- second 30: the G reaches nobody, the standing counts as sent (sent.sig) and is never repeated, the question is never
-- asked. Neither friend learns the other's standing in this session (until a rank changes).
-- usage: luajit ja22_freund_frage_zu_frueh.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("ja22 zwei Freunde ohne gemeinsame Gilde, der zweite kommt 200 s spaeter: nach 10 Minuten kennt jeder den anderen", function()
  local RUNS, both, newcomer, old = 20, 0, 0, 0
  for seed = 1, RUNS do
    math.randomseed(seed)
    local W = K.welt()
    local a = W.client("Anton", "Wurst", nil, { friends = { "Berta Senf" }, fullSender = true, db = J.book(299) })
    local b = W.client("Berta", "Senf", nil, { friends = { "Anton Wurst" }, fullSender = true, db = J.book(50) })
    a.login(); W.run(200); b.login(); W.run(600)
    local ab, ba = J.rows(a)["berta senf"] ~= nil, J.rows(b)["anton wurst"] ~= nil
    if ab then old = old + 1 end
    if ba then newcomer = newcomer + 1 end
    if ab and ba then both = both + 1 end
  end
  io.write(("  von %d Anmeldungen: die Neue kennt den Freund in %d, der Freund die Neue in %d\n"):format(RUNS, newcomer, old))
  H.erwartet("in jedem der " .. RUNS .. " Laeufe kennen sich beide", both == RUNS, both)
end)
H.fertig()
