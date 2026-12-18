-- 1.10.0 debts: shared head of the tests test_de1100_*.lua (bounty debts, the receipt P, mail and trade). All names are
-- made up. require after package.path is set: local D = require("_de1100")
local K = require("_cl170")
local H, M = K.H, K.M
local D = { K = K, H = H, M = M, G = K.G, KEY = K.KEY, KEY2 = K.KEY2 }

D.EVENTS = { "GUILD_KILL", "GUILD_UPDATED", "CLAIM_NEW", "CLAIMS_CHANGED", "CLAIM_SETTLED", "EARNED_NEW",
  "EARNED_CHANGED", "DEBT_PAID", "DEBT_RECEIVED", "DEBT_HEARD", "DEBT_MAIL", "DEBT_TRADE", "PAYDAY_HEARD" }

-- the files of a client: the logic of the stock plus Debt.lua (without = true: the state before a restart, the new file
-- missing)
function D.files(without)
  local out = {}
  for _, f in ipairs(M.Files()) do out[#out + 1] = f end
  if not without then out[#out + 1] = "Debt.lua" end
  return out
end

function D.welt()
  local W = H.welt(D.EVENTS)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = K.GUID })
  M.AddEnemy("nameplate8", { name = "Rabe", surname = "Schwarz", guid = K.GUID2 })
  local client = W.client
  -- every client with Debt.lua unless opts.files says otherwise; opts.ohne = true: without it
  W.client = function(name, surname, guild, opts)
    opts = opts or {}
    if opts.fullSender == nil then opts.fullSender = true end
    if not opts.files and not opts.dir then opts.files = D.files(opts.ohne) end
    local c = client(name, surname, guild, opts)
    -- mail and trade of the client (set per test): money in the letter / in the trade window, the trade partner
    c.env.GetSendMailMoney = function() return c.mailCopper or 0 end
    c.env.GetPlayerTradeMoney = function() return c.tradeCopper or 0 end
    c.env.ERR_TRADE_COMPLETE = "Trade complete."
    local un = c.env.UnitName
    c.env.UnitName = function(t) if t == "NPC" then return c.tradeName, c.tradeSurname end return un(t) end
    return c
  end
  return W
end

-- Anton (shooter), Berta (poster), Cora (third, guild): logged in, Berta posts gold on KEY, Anton kills him
function D.drei(W, gold, opts)
  opts = opts or {}
  local a = W.client("Anton", "Wurst", D.G, opts.a)
  local b = W.client("Berta", "Senf", D.G, opts.b)
  local c = W.client("Cora", "Klee", D.G, opts.c)
  a.login(); b.login(); c.login(); W.run(90)
  b.ns.Guild.SetBounty(D.KEY, gold or 50); W.run(10)
  K.toetet(a); W.run(10)
  return a, b, c
end

D.claims, D.earned, D.msgs = K.claims, K.earned, K.msgs
function D.heard(c) local d = c.env.DeathNoteDB; return d and d.debts and d.debts.heard or {} end
function D.count(c, ev) return H.zaehle(c, ev) end
function D.drops(c) return c.ns.Guild.Bridge.gctx.stats.dropped or 0 end

return D
