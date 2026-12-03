-- jk23: a bounty that only the GUILD knows lies on the target. The shooter's book now whispers V (target, shooter,
-- time) to every friend with the book outside the guild. Such a friend cannot know a guild bounty, keeps nothing,
-- and still learns of the kill. README "Avenged for you" and protocol point 19 still promise "only to the friends
-- affected"; Bounty.lua:726 says "never everybody: the addon does not report every kill".
-- usage: luajit jk23_freund_fremd.lua <project>   (exit 1 while the bug stands)
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local J = require("_jk2x"); local K, H, M, KEY, G = J.K, J.H, J.M, J.KEY, J.G
H.lauf("jk23 Gildenkopfgeld: kein V an einen Freund ausserhalb der Gilde, den es nicht betrifft", function()
  local W = K.welt()
  local a = W.client("Anton", "Wurst", G, { fullSender = true, friends = { "Fritz Frei" } })
  local b = W.client("Berta", "Senf", G, { fullSender = true })
  local f = W.client("Fritz", "Frei", nil, { fullSender = true, friends = { "Anton Wurst" } })
  a.login(); b.login(); f.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  local n0 = #W.sent
  K.toetet(a); W.run(10)
  local wh = 0
  for i = n0 + 1, #W.sent do
    local m = W.sent[i]
    if m.channel == "WHISPER" and m.text:find("^1\tV\t") then wh = wh + 1 end
  end
  H.erwartet("V ging an die Gilde", #K.msgs(W, "V", a) >= 1)
  H.erwartet("Fritz behaelt nichts (kennt das Kopfgeld nicht)", #(J.payday(f).heard or {}) == 0)
  H.erwartet("kein gefluestertes V an Fritz", wh == 0, wh)
end)
H.lauf("jk23 README: Zusage 'only to the friends' steht noch neben Punkt 25", function()
  local fh = io.open((arg[1] or ".") .. "/README.md"); local s = fh:read("*a"); fh:close()
  s = s:gsub("%s+", " ")
  local old = s:find("to the guild, or only to the friends that killer killed", 1, true) ~= nil
    or s:find("to the guild, or only to the friends affected", 1, true) ~= nil
  local new = s:find("also goes to every friend with the book", 1, true) ~= nil
  H.erwartet("README nennt nicht beides zugleich", not (old and new), "alt und neu stehen beide da")
end)
H.fertig()
