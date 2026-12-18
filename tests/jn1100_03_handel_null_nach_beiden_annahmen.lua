-- jn03: the amount of a trade is "held from the acceptance on" (fix N1), but any TRADE_MONEY_CHANGED or
-- TRADE_ACCEPT_UPDATE 0 0 after BOTH accepted lets go of it again. If the client clears the window before it closes
-- (one of the two events with the gold at 0, then TRADE_CLOSED, then "Trade complete."), nothing is booked: the same
-- end as hunt L1, one event earlier. The order in the real client is not measured; once both accepted a trade cannot
-- change any more, so nothing after it should lower the amount.
-- usage: luajit jn1100_03_handel_null_nach_beiden_annahmen.lua <project>   (exit 1 while it stands)
local root = (arg[1] or "."):gsub("/+$", "")
package.path = root .. "/tests/?.lua;" .. package.path
local D = require("_de1100")
local H = D.H
for _, f in ipairs({ { "TRADE_MONEY_CHANGED mit 0", function(b) b.fire("TRADE_MONEY_CHANGED") end },
  { "TRADE_ACCEPT_UPDATE 0 0 und TRADE_MONEY_CHANGED mit 0", function(b) b.fire("TRADE_ACCEPT_UPDATE", 0, 0); b.fire("TRADE_MONEY_CHANGED") end } }) do
  H.lauf("jn03 Handel: beide nehmen an, der Client raeumt das Fenster (" .. f[1] .. "), zu, abgeschlossen: gebucht", function()
    local W = D.welt()
    local a, b = D.drei(W, 50)
    W.run(200)
    local cl = D.claims(b)[1]
    H.erwartet("Vorbedingung: offen", cl ~= nil and cl.state == "open")
    b.tradeName, b.tradeSurname = "Anton", "Wurst"
    b.fire("TRADE_SHOW")
    b.tradeCopper = 50 * 10000; b.fire("TRADE_MONEY_CHANGED")
    b.fire("TRADE_ACCEPT_UPDATE", 1, 0)
    b.fire("TRADE_ACCEPT_UPDATE", 1, 1)
    b.tradeCopper = 0                       -- the trade went through: the client empties the window
    f[2](b)
    b.fire("TRADE_CLOSED")
    b.fire("UI_INFO_MESSAGE", 0, "Trade complete.")
    W.run(5)
    H.erwartet("gebucht", cl.state == "paid" and cl.how == "trade", tostring(cl.state) .. "/" .. tostring(cl.how))
  end)
end
H.fertig()
