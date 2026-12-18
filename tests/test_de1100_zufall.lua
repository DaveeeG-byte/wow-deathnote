-- 1.10.0 debts: a random run over claim -> payment (hand, mail, trade) -> open again -> payment on one bounty with two
-- shooters. Invariants: never two paid claims on one bounty, the own tally equals the paid claims, a paid claim always
-- names its way and time, an open one never. Fixed seed. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_de1100")
local H, M, G, KEY = D.H, D.M, D.G, D.KEY

H.lauf("Zufallslauf Anspruch -> Zahlung -> Wieder offen -> Zahlung", function()
  math.randomseed(1100)
  local W = D.welt()
  local a = W.client("Anton", "Wurst", G)
  local e = W.client("Emil", "Eiche", G)
  local b = W.client("Berta", "Senf", G)
  a.login(); e.login(); b.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  D.K.toetet(a); W.run(5)
  M.Advance(70)
  D.K.toetet(e); W.run(10)
  local cs = D.claims(b)
  H.erwartet("Vorbedingung: zwei Ansprueche", #cs == 2, #cs)
  local ways = { "hand", "mail", "trade" }
  local bad, paidTwice, tallyBad = 0, 0, 0
  for step = 1, 300 do
    local c = cs[math.random(#cs)]
    local r = math.random(4)
    if r == 1 then b.ns.Claim.Pay(c, ways[math.random(3)])
    elseif r == 2 then b.ns.Feud.SetClaim(c, "open")
    elseif r == 3 then b.ns.Feud.SetClaim(c, "declined")
    else
      b.mailCopper = math.random(0, 120) * 10000
      b.ns.Debt.OnSendMail(c.by); b.fire(math.random(2) == 1 and "MAIL_SEND_SUCCESS" or "MAIL_FAILED")
    end
    if step % 25 == 0 then W.run(5) end
    local paid, n, g = 0, 0, 0
    for _, y in ipairs(cs) do
      if y.state == "paid" then
        paid = paid + 1; n = n + 1; g = g + y.g
        if not (y.how and type(y.pa) == "number") then bad = bad + 1 end
      elseif y.how ~= nil or y.pa ~= nil then bad = bad + 1 end
    end
    if paid > 1 then paidTwice = paidTwice + 1 end
    local o = b.ns.Debt.OwnTally()
    if o.n ~= n or o.g ~= g then tallyBad = tallyBad + 1 end
  end
  H.erwartet("nie zwei bezahlte auf ein Kopfgeld", paidTwice == 0, paidTwice)
  H.erwartet("Weg und Zeit stimmen", bad == 0, bad)
  H.erwartet("Bilanz stimmt", tallyBad == 0, tallyBad)
  H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
end)

H.fertig()
