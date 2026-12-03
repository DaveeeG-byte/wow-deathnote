-- jn01: the ranking is filled only by the login G of others and by ONE reply per book and 10 minutes on the guild
-- channel (Ranking.lua REPLY_GAP). Whoever logs in within 10 minutes after a colleague's last G gets no reply from
-- him: three colleagues log in two minutes apart, the third never learns the first two in this session (first
-- evening after the update: no stored rows either). Measured with 40 colleagues 20 s apart: the last one knows 2 of 39.
-- usage: luajit jn01_anmeldewelle.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("jn01 drei Kollegen melden sich im Abstand von 2 Minuten an: jeder kennt am Ende beide anderen", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, db = J.book(194) })
  local b = W.client("Berta", "Senf", G, { fullSender = true, db = J.book(300) })
  local c = W.client("Cora", "Klee", G, { fullSender = true, db = J.book(50) })
  a.login(); W.run(120); b.login(); W.run(120); c.login(); W.run(900)
  H.erwartet("Anton kennt 2", J.count(J.rows(a)) == 2, J.count(J.rows(a)))
  H.erwartet("Berta kennt 2", J.count(J.rows(b)) == 2, J.count(J.rows(b)))
  H.erwartet("Cora kennt 2 (15 Minuten nach ihrem Login)", J.count(J.rows(c)) == 2, J.count(J.rows(c)))
end)
H.lauf("jn01 vierzig Kollegen, je 20 s Abstand: der letzte kennt die anderen", function()
  local W = K.welt()
  local cs = {}
  for i = 1, 40 do
    cs[i] = W.client("Kollege" .. string.char(97 + math.floor((i - 1) / 26)) .. string.char(97 + (i - 1) % 26), "Wurst", G,
      { fullSender = true, db = J.book(100 + i) })
  end
  for i = 1, 40 do cs[i].login(); W.run(20) end
  W.run(900)
  H.erwartet("der letzte kennt 39", J.count(J.rows(cs[40])) == 39, J.count(J.rows(cs[40])))
  H.erwartet("der zwanzigste kennt 39", J.count(J.rows(cs[20])) == 39, J.count(J.rows(cs[20])))
end)
H.fertig()
