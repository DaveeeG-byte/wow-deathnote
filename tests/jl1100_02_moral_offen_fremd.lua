-- jl02 (reading note P2, decided): about others the book shows only what it knows for sure ("4 paid out"), never
-- "open". Debt.Morale counts every heard payday (V) without a heard receipt (P) as open for the poster: a poster on
-- 1.9.0 (cannot send P), a refusal, a payment this book did not hear. After MORALE_OPEN_DAYS the sheet says
-- "1 open for 9 days" about a guildmate who may have paid long ago.
-- usage: luajit jl1100_02_moral_offen_fremd.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
package.path = root .. "/tests/?.lua;" .. package.path
local D = require("_de1100")
local H = D.H
H.lauf("jl02 Zahlungsmoral ueber andere: nie 'offen' aus einem gehoerten Zahltag ohne Quittung", function()
  local W = D.welt()
  local a, b, c = D.drei(W, 50)
  W.run(200)
  local Pd = c.ns.Payday
  local heard = Pd and Pd.DB and Pd.DB() and Pd.DB().heard or {}
  H.erwartet("Vorbedingung: Cora hat Antons Zahltag gehoert", #heard >= 1, #heard)
  local m = c.ns.Debt.Morale("Berta Senf")
  H.erwartet("Cora weiss nichts von einer Zahlung: fuer Berta steht nichts 'offen'", m.open == 0, m.open)
  H.erwartet("und kein Alter einer offenen Schuld", m.oldest == nil, m.oldest)
end)
H.fertig()
