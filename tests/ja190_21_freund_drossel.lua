-- ja21: the whispered answer to a friend's question does not count for the sender's window (sent.at), but it counts
-- for the receiver's throttle (GAP 20 s). A new rank within 20 s after that answer goes out at once and is dropped by
-- the friend, and never repeated: the friend shows the old rank until the next change or session.
-- Measured: friend logs in, answer at +30 s, kill with promotion 3 s later; 15 minutes later the friend still shows rank 6.
-- usage: luajit ja21_freund_drossel.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("ja21 Aufstieg kurz nach der Fluester-Antwort an einen Freund kommt bei ihm an", function()
  -- the friend's hello must be answered before his G goes (see ja22): try seeds until the precondition holds
  local done = false
  for seed = 1, 40 do
    math.randomseed(seed)
    local W = K.welt()
    local a = W.client("Anton", "Wurst", G, { friends = { "Berta Senf" }, fullSender = true, db = J.book(299) })
    local b = W.client("Berta", "Senf", nil, { friends = { "Anton Wurst" }, fullSender = true, db = J.book(50) })
    a.login(); W.run(200); b.login(); W.run(33)
    local r = J.rows(b)["anton wurst"]
    if r and r.tier == 6 and time() - r.t <= 4 then
      done = true
      K.toetet(a); W.run(900)                    -- 300 points and more: rank 7, 3 s after the whispered answer
      r = J.rows(b)["anton wurst"]
      local mine = a.ns.Ledger.RankCard().tier
      H.erwartet("Vorbedingung: Anton ist aufgestiegen", mine == 7, mine)
      H.erwartet("Berta zeigt 15 Minuten spaeter Antons neuen Rang", r and r.tier == mine, r and r.tier)
      break
    end
  end
  H.erwartet("Vorbedingung: Antwort an die Freundin gemessen", done)
end)
H.fertig()
