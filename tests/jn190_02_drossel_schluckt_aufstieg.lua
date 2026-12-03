-- jn02: the receiver takes one G per sender a minute (Ranking.lua GAP). The sender sends a new standing at once when
-- his rank changes and never the same standing twice. A promotion within 60 s after his last G (login G, a reply to a
-- newcomer) is therefore dropped at every receiver and never sent again: the others show the old rank and sum until
-- the next change or session.
-- usage: luajit jn02_drossel_schluckt_aufstieg.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("jn02 Aufstieg 20 s nach dem Login-G kommt bei der Kollegin an", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = J.book(299) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = J.book(50) })
  a.login(); b.login(); W.run(50)   -- both sent their login G at 30 s
  H.erwartet("Vorbedingung: Berta kennt Anton mit Rang 6", J.rows(b)["anton wurst"] and J.rows(b)["anton wurst"].tier == 6)
  local n0 = #K.msgs(W, "G", a)
  K.toetet(a)                                -- 299 points: any kill brings rank 7 (300)
  W.run(900)
  local g = K.msgs(W, "G", a)
  H.erwartet("Anton hat den neuen Stand gesendet (Rang 7)", #g == n0 + 1 and g[#g].text:find("^1\tG\tAnton Wurst\t7\t") ~= nil, #g - n0)
  local r = J.rows(b)["anton wurst"]
  H.erwartet("Berta zeigt Anton 15 Minuten spaeter mit Rang 7", r and r.tier == 7, r and r.tier)
end)
H.fertig()
