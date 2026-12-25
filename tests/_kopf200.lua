-- Most Wanted, bounty: shared head of the tests test_kopfgeld200_*.lua. Real clients of the mock world with Realm.lua,
-- RealmBounty.lua, Debt.lua and API.lua on the shared channel of _net200. All names are made up.
local D = require("_de1100")
local Net = require("_net200")
local K, H, M = D.K, D.H, D.M
local T = { M = M, H = H, D = D, test = M.test, eq = M.eq, ok = M.ok, no = M.no, DAY = 86400, KEY = "Taeter-Lamm" }
T.GUID = K.GUID
T.EVENTS = { "REALM_BOUNTY_CHANGED", "REALM_CLAIM_NEW", "REALM_CLAIM_SETTLED", "REALM_EARNED_CHANGED", "REALM_REMIND",
  "DEBT_PAID", "DEBT_RECEIVED", "CLAIM_NEW", "DEBT_MAIL" }

function T.files()
  local out = {}
  for _, f in ipairs(M.Files()) do out[#out + 1] = f end
  for _, f in ipairs({ "Realm.lua", "RealmBounty.lua", "Debt.lua", "API.lua" }) do out[#out + 1] = f end
  return out
end

local function word(i)
  local s = ""
  for _ = 1, 3 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end
T.word = word

-- "Taeter Lamm" becomes most wanted for client c (tier 2: 10 victims, 5 guilds, 3 days); n victims
function T.wanted(c, key, n, level)
  local name = (key or T.KEY):gsub("%-", " ", 1)
  for i = 1, n or 10 do
    local ok, why = c.R.Hear("V" .. word(i) .. " Opfer", { name = name, class = "ROGUE", level = level or 60, guild = "Nacht",
      t = time() - 60 - (i % 3) * T.DAY, map = 1434, vl = 40, vg = "Gilde " .. word(i % 5), vk = 9, fe = 0, cr = 0, rp = 0 },
      { level = 60 })
    if not ok and why ~= "day" and why ~= "known" then error("not heard: " .. tostring(why), 2) end
  end
end

function T.welt()
  local W = H.welt(T.EVENTS)
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = K.GUID })
  local net = Net.new()
  T.W, T.net = W, net
  -- a client; o.db, o.off (the switch as shipped), o.level, o.poor (own gold), o.plain (nobody wanted yet), o.prep(c)
  function W.neu(name, surname, o)
    o = o or {}
    local db = o.db or { realm = not o.off and { v = 1, beta = true, join = true } or nil }
    local c = W.client(name, surname, o.guild, { db = db, files = o.files or T.files(), dir = o.dir, fullSender = true })
    c.full = name .. " " .. surname
    c.R, c.B, c.D = c.ns.Realm, c.ns.RealmBounty, c.ns.Debt
    local e = c.env
    e.GetMoney = function() return (o.poor or 100000) * 10000 end
    e.GetSendMailMoney = function() return c.mailCopper or 0 end
    e.GetPlayerTradeMoney = function() return c.tradeCopper or 0 end
    e.GetTargetTradeMoney = function() return c.theirCopper or 0 end
    e.ERR_TRADE_COMPLETE = "Trade complete."
    c.inbox = {}
    e.GetInboxHeaderInfo = function(i)
      local m = c.inbox[i]
      if m then return "icon", "icon", m.from, "", m.copper end
    end
    e.SendMail = function() end
    e.TakeInboxMoney = function() end
    e.hooksecurefunc = function(fn, post)
      local old = e[fn]
      e[fn] = function(...) old(...); post(...) end
    end
    local un = e.UnitName
    e.UnitName = function(t) if t == "NPC" then return c.tradeName, c.tradeSurname end return un(t) end
    if c.R then c.n = net.join(c.ns, c.full, o.level or 60) end
    if o.prep then o.prep(c) end
    c.login()
    if c.R and not o.off then M.Advance(0.1); if not o.plain then T.wanted(c) end end
    return c
  end
  return W, net
end

-- (Debt.lua hooks SendMail while it loads, before the world's functions stand: the hook is called by hand)
function T.brief(von, an, gold)
  von.mailCopper = gold * 10000
  von.D.OnSendMail(an.full)
  von.fire("MAIL_SEND_SUCCESS")
  an.inbox = { { from = von.full, copper = gold * 10000 } }
end
function T.nimmt(c, i) c.env.TakeInboxMoney(i or 1) end

function T.toetet(c, unsure)
  if not unsure then c.fire("NAME_PLATE_UNIT_ADDED", "nameplate9") end
  c.fire("PARTY_KILL", c.env.UnitGUID("player"), K.GUID)
end
function T.lauf(sec) M.Advance(sec or 1); T.net.deliver() end
-- days pass (the clock and the timers); everybody stays most wanted when asked again with T.wanted
function T.tage(n) M.epoch = M.epoch + math.floor(n * T.DAY) end
function T.zahl(c, ev) return H.zaehle(c, ev) end
function T.letztes(c, ev) for i = #c.events, 1, -1 do if c.events[i][1] == ev then return c.events[i] end end end

-- poster, shooter, onlooker; Berta posts `gold`, everybody hears it
function T.drei(gold, o)
  local W, net = T.welt()
  o = o or {}
  local b, a, c = W.neu("Berta", "Senf", o.b), W.neu("Anton", "Wurst", o.a), W.neu("Cora", "Klee", o.c)
  local ok, why = b.B.Post(T.KEY, gold or 50)
  if not ok then error("not posted: " .. tostring(why), 2) end
  T.lauf()
  return b, a, c, net, W
end
-- a forged message as text fields, straight at the channel
function T.falsch(from, kind, fields, level, to)
  for i = 1, #fields do fields[i] = tostring(fields[i]) end
  T.net.inject(from, kind, fields, level or 60, to)
  T.net.deliver()
end
function T.gruende(c, what) return c.B.Counters()["drop." .. what] or 0 end
return T
