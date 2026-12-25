-- 1.11.0 api: shared head of the tests test_api200_*.lua. Every client has Debt.lua and API.lua unless opts.files or
-- opts.dir says otherwise. All names are made up. require after package.path is set: local D = require("_api200")
local B = require("_de1100")
local K, H, M = B.K, B.H, B.M
local D = { K = K, H = H, M = M, G = B.G, KEY = B.KEY, KEY2 = B.KEY2 }

function D.files()
  local out = B.files()
  out[#out + 1] = "API.lua"
  return out
end

function D.welt()
  local W = B.welt()
  local client = W.client
  W.client = function(name, surname, guild, opts)
    opts = opts or {}
    if not opts.files and not opts.dir then opts.files = D.files() end
    return client(name, surname, guild, opts)
  end
  return W
end

-- everything the interface tells an addon in c from now on: { { ev, info } }
function D.hoert(c)
  local got = {}
  for _, ev in ipairs({ "AVENGED", "REVENGE_TAKEN", "BOUNTY_PAID" }) do
    c.env.RevengeBookAPI.RegisterCallback("Test", ev, function(e, info) got[#got + 1] = { ev = e, info = info } end)
  end
  return got
end

-- the message V "who took key down" of a guildmate arrives at c; returns the time of the kill
function D.raecht(W, c, key, who, t)
  t = t or time()
  H.gilde(c, c.ns.Guild.Proto.EncodeAvenged(key, who, t, false), who .. "-Forever")
  W.run(5)
  return t
end

return D
