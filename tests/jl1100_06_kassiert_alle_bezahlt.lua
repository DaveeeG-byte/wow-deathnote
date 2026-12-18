-- jl06: a heard payday is one row with one part: the first poster and the SUM of all posters. Payday.History marks
-- that part "paid" as soon as the receipt P of any one poster came in (Debt.PaidFor without a payer). Two posters
-- (50g and 30g), one pays: at a third party the view Cashed shows 80g as paid out, though this book only knows of 50g.
-- usage: luajit jl1100_06_kassiert_alle_bezahlt.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
package.path = root .. "/tests/?.lua;" .. package.path
local D = require("_de1100")
local H, K = D.H, D.K
H.lauf("jl06 Kassiert bei Dritten: einer von zwei Auslobern zahlt, nicht die ganze Summe gilt als ausgezahlt", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", D.G)
  local b = W.client("Berta", "Senf", D.G)
  local c = W.client("Cora", "Klee", D.G)
  local d = W.client("Dora", "Lind", D.G)
  a.login(); b.login(); c.login(); d.login(); W.run(90)
  b.ns.Guild.SetBounty(D.KEY, 50); W.run(10)
  d.ns.Guild.SetBounty(D.KEY, 30); W.run(10)
  K.toetet(a); W.run(200)
  local cl = D.claims(b)[1]
  H.erwartet("Vorbedingung: Berta und Dora schulden je ihren Teil", cl ~= nil and cl.g == 50 and (D.claims(d)[1] or {}).g == 30)
  b.ns.Claim.Pay(cl, "hand"); W.run(60)
  H.erwartet("Vorbedingung: Cora hoert genau eine Quittung (Berta, 50g)", #D.heard(c) == 1 and D.heard(c)[1].g == 50, #D.heard(c))
  H.erwartet("Vorbedingung: Doras Schuld ist offen", (D.claims(d)[1] or {}).state == "open")
  local rows = c.ns.Payday.History()
  local r
  for _, x in ipairs(rows) do if x.key == D.KEY then r = x end end
  H.erwartet("Vorbedingung: Cora hat die Zeile des Kills (80g)", r ~= nil and r.g == 80, r and r.g)
  local paid = 0
  for _, p in ipairs(r and r.parts or {}) do if p.state == "paid" then paid = paid + (p.g or 0) end end
  H.erwartet("als ausgezahlt gilt hoechstens, was quittiert wurde (50g)", paid <= 50, paid)
end)
H.fertig()
