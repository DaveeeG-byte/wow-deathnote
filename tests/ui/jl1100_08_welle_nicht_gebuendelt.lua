-- jl08: "waves become one notice" holds for "Bounty due" only. (a) The shooter: three posters paid while he was away
-- (or one poster pays three debts with one letter): every record gets its own large notice "Paid out", three in a
-- row with the coin sound. (b) The payer: one letter that covers three debts books three payments, each with its own
-- slip "Debt settled" and its own chat line: one occasion, three notices.
-- usage: luajit jl1100_08_welle_nicht_gebuendelt.lua <project>   (exit 1 while the bug stands)
local DIR = assert(arg and arg[1], "usage: luajit <file> <project>"):gsub("/+$", "")
local X = dofile(DIR .. "/tests/ui/_cu170.lua")
local check = X.check
local W = X.world("deDE")
local ns, BM, AM = W.ns, W.BM, W.AM
for _, f in ipairs({ "Debt.lua", "DebtUI.lua" }) do BM.Load(X.DIR .. "/DeathNote/" .. f, ns) end
local DU, D = ns.DebtUI, ns.Debt
local me = ns.Util.PlayerFullName()
local paidout, slips = 0, 0
do
  local debt, slip = ns.Extras.Debt, ns.Extras.Slip
  ns.Extras.Debt = function(spec, ...) if type(spec) == "table" and spec.kind == "paidout" then paidout = paidout + 1 end; return debt(spec, ...) end
  ns.Extras.Slip = function(...) slips = slips + 1; return slip(...) end
end
-- (a) three records of the shooter turn "paid" in one moment (the receipts of a login)
local t = time()
local recs = {}
for i, owner in ipairs({ "Anna Wurst", "Bert Klee", "Cora Dill" }) do
  recs[i] = { key = "Taeter-Lamm", name = "Taeter Lamm", owner = owner, char = me, t = t - 3600 - i * 300, g = 40 + i,
    via = "guild", state = "sent", at = t }
  table.insert(ns.Claim.Earned(), 1, recs[i])
end
for i = 1, 3 do recs[i].state = "paid"; ns:Fire("EARNED_CHANGED", recs[i], "sent") end
W.tick(DU.PAIDOUT_DELAY + 1); W.settle(); W.tick(30); W.settle()
check("(a) drei Quittungen eines Augenblicks: eine Meldung 'Ausgezahlt'", paidout == 1, paidout)
-- (b) one letter covers three debts to one shooter
local nb = 0
local function claim(by, g, ago, key)
  nb = nb + 1
  return ns.Feud.AddClaim(key, key:gsub("%-", " "), by, time() - ago, g, me, time() - 30 * 86400 + nb)
end
claim("Anna Wurst", 10, 900, "Taeter-Lamm"); claim("Anna Wurst", 20, 800, "Rabe-Schwarz"); claim("Anna Wurst", 30, 700, "Dieb-Grau")
W.tick(DU.DUE_DELAY + 1); W.settle(); W.tick(30); W.settle()
local list = D.OwedTo("Anna Wurst")
check("Vorbedingung: drei offene Schulden an Anna", #list == 3, #list)
slips = 0
local chat0 = #AM.chat
local booked = D.Book("Anna Wurst", 60, "mail")
W.tick(2)
check("Vorbedingung: ein Brief ueber 60g bucht alle drei", #booked == 3, #booked)
check("(b) ein Brief: ein Zettel 'Schuld beglichen'", slips == 1, slips)
check("(b) ein Brief: eine Chatzeile 'gebucht'", #AM.chat - chat0 <= 1, #AM.chat - chat0)
X.done("jl08 welle")
