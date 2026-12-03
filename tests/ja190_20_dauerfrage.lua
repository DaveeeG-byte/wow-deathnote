-- ja20: one single book that repeats the question (a G with the mark "a", e.g. a changed client, or a colleague who
-- reloads again and again) makes every honest book answer again and again: the answer is bound to "my last G is older
-- than HEARD", not to the asker. Measured with 40 colleagues and one asker every 40 s for 10 minutes: every honest book
-- sends 14 G (560 in the guild, one message in, forty out, as long as the asker goes on).
-- Expected: an asker gets one answer per book and session (or per several minutes), however often he asks.
-- usage: luajit ja20_dauerfrage.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jn"); local K, H, G = J.K, J.H, J.G
H.lauf("ja20 ein Frager fragt 10 Minuten lang alle 40 s: jedes Buch antwortet ihm hoechstens zweimal", function()
  local W = K.welt()
  local N, cs = 40, {}
  for i = 1, N do
    cs[i] = W.client("Kollege" .. string.char(97 + math.floor((i - 1) / 26)) .. string.char(97 + (i - 1) % 26), "Wurst", G,
      { fullSender = true, db = J.book(100 + i) })
  end
  local z = W.client("Zorn", "Falsch", G, { fullSender = true, db = J.book(50) })
  for i = 1, N do cs[i].login() end
  z.login(); W.run(120)
  local zg
  for _, m in ipairs(W.sent) do if m.sender == z and m.text:find("^1\tG\t") then zg = m end end
  H.erwartet("Vorbedingung: das G des Fragers ging hinaus", zg ~= nil)
  local P = z.ns.Guild.Proto
  local per, total = {}, 0
  for s = 1, 600 do
    if s % 40 == 0 then
      local text = P.EncodeRank("Zorn Falsch", 4, "e", 50, 0, time(), true)
      for i = 1, N do H.gilde(cs[i], text, zg.from) end
    end
    local n0 = #W.sent
    W.run(1)
    for i = n0 + 1, #W.sent do
      local m = W.sent[i]
      if m.sender ~= z and m.text:find("^1\tG\t") then per[m.sender] = (per[m.sender] or 0) + 1; total = total + 1 end
    end
  end
  local most = 0
  for _, n in pairs(per) do most = math.max(most, n) end
  io.write(("  G der 40 ehrlichen Buecher in 10 Minuten: %d, je Buch hoechstens %d\n"):format(total, most))
  H.erwartet("je Buch hoechstens 2 Antworten an denselben Frager in 10 Minuten", most <= 2, most)
end)
H.fertig()
