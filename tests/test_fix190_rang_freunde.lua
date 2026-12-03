-- 1.9.0 final fix G4, G5, G6 (hunts ja22, ja20, ja21): the ranking between friends and the answers to questions.
-- G4: the G of the login reaches a friend also when he became live only after it (the hello to friends comes 22 to 40 s
-- after the login): two friends without a common guild know each other's rank about a minute after the second login,
-- in every one of 20 random starts, also when both log in at the same time.
-- G5: a book that asks again and again gets one answer per book in Ranking.ASK_EVERY (10 minutes); another asker in
-- that time still gets his; after the 10 minutes the same asker gets one again.
-- G6: a new rank right after the whispered answer to a friend reaches him (the window holds it back past his throttle).
-- Names made up. Usage: luajit tests/test_fix190_rang_freunde.lua [project]
local root = arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G

H.lauf("G4 zwei Freunde ohne gemeinsame Gilde: nach etwa einer Minute kennt jeder den anderen (20 Starts)", function()
  local late, same = 0, 0
  for seed = 1, 20 do
    math.randomseed(seed)
    local W = K.welt()
    local a = W.client("Anton", "Wurst", nil, { friends = { "Berta Senf" }, fullSender = true, db = J.book(299) })
    local b = W.client("Berta", "Senf", nil, { friends = { "Anton Wurst" }, fullSender = true, db = J.book(50) })
    a.login(); W.run(200); b.login(); W.run(75)
    if J.rows(a)["berta senf"] and J.rows(b)["anton wurst"] then late = late + 1 end
    math.randomseed(100 + seed)
    W = K.welt()
    a = W.client("Anton", "Wurst", nil, { friends = { "Berta Senf" }, fullSender = true, db = J.book(299) })
    b = W.client("Berta", "Senf", nil, { friends = { "Anton Wurst" }, fullSender = true, db = J.book(50) })
    a.login(); b.login(); W.run(75)
    if J.rows(a)["berta senf"] and J.rows(b)["anton wurst"] then same = same + 1 end
  end
  H.erwartet("zweiter Freund 200 s spaeter: 75 s nach seinem Login kennen sich beide, in 20 von 20", late == 20, late)
  H.erwartet("beide zugleich: 75 s nach dem Login kennen sich beide, in 20 von 20", same == 20, same)
end)

H.lauf("G5 ein Frager bekommt je Buch eine Antwort in 10 Minuten, ein anderer Frager trotzdem seine", function()
  math.randomseed(7)
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = J.book(194) })
  local z = W.client("Zorn", "Falsch", G, { fullSender = true, db = J.book(50) })
  a.login(); W.run(120); z.login(); W.run(120)
  local zg
  for _, m in ipairs(W.sent) do if m.sender == z and m.text:find("^1\tG\t") then zg = m end end
  H.erwartet("Vorbedingung: Zorns G ging hinaus", zg ~= nil)
  local P = a.ns.Guild.Proto
  local function antworten(dauer)
    local n0, n = #W.sent, 0
    W.run(dauer)
    for i = n0 + 1, #W.sent do if W.sent[i].sender == a and W.sent[i].text:find("^1\tG\t") then n = n + 1 end end
    return n
  end
  local count = 0
  for _ = 1, 9 do   -- Zorn asks every 60 s for nine minutes
    H.gilde(a, P.EncodeRank("Zorn Falsch", 4, "e", 50, 0, time(), true), zg.from)
    count = count + antworten(60)
  end
  H.erwartet("Anton antwortet Zorn in 9 Minuten hoechstens einmal", count <= 1, count)
  -- another asker meanwhile gets his answer
  H.gilde(a, P.EncodeRank("Olga Neu", 4, "e", 50, 0, time(), true), "Olga-Neu")
  H.erwartet("eine andere Fragerin bekommt ihre Antwort", antworten(40) == 1)
  W.run(600)
  H.gilde(a, P.EncodeRank("Zorn Falsch", 4, "e", 50, 0, time(), true), zg.from)
  H.erwartet("nach 10 Minuten bekommt Zorn wieder eine Antwort", antworten(40) == 1)
end)
H.fertig()
