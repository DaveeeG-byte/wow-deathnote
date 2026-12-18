-- jl01 (reading note P1): TRADE_CLOSED reads the gold of the trade once more before it marks the trade closed. Once the
-- window is gone the client has no gold in the trade any more (0): the amount noted while both accepted is overwritten
-- with 0, and when the client's word "Trade complete." follows the closing, nothing is booked. The builder's test only
-- passes because its mock keeps answering 50g after the window closed.
-- usage: luajit jl1100_01_handel_schluss_null.lua <project>   (exit 1 while the bug stands)
local root = (arg[1] or "."):gsub("/+$", "")
package.path = root .. "/tests/?.lua;" .. package.path
local D = require("_de1100")
local H = D.H
H.lauf("jl01 Handel: Fenster zu (Client meldet 0), dann 'Handel abgeschlossen': die Schuld wird gebucht", function()
  local W = D.welt()
  local a, b = D.drei(W, 50)
  W.run(200)
  local cl = D.claims(b)[1]
  H.erwartet("Vorbedingung: Berta schuldet Anton 50g (offen)", cl ~= nil and cl.state == "open")
  b.tradeName, b.tradeSurname = "Anton", "Wurst"
  b.fire("TRADE_SHOW")
  b.tradeCopper = 50 * 10000; b.fire("TRADE_MONEY_CHANGED")
  b.fire("TRADE_ACCEPT_UPDATE", 1, 1)
  b.tradeCopper = 0                       -- the window is gone: no gold in the trade any more
  b.fire("TRADE_CLOSED")
  b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
  W.run(5)
  H.erwartet("50g im Handel gegeben, Handel zustande gekommen: gebucht", cl.state == "paid" and cl.how == "trade",
    tostring(cl.state) .. "/" .. tostring(cl.how))
end)
H.fertig()
