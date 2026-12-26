-- Hunt 200 "funktion": shared head. Real modules (Realm, RealmNet, RealmBounty, RealmHonor, Debt, API) on the channel
-- model of mock_wow.lua. All names are made up.
--   local F = dofile(<dir>/_funktion.lua)
local a0 = arg and arg[0] or ""
local root = a0:match("^(.*)/tests/jagd200/") or "."
package.path = root .. "/tests/?.lua;" .. package.path
local D = require("_de1100")
local K, H, M = D.K, D.H, D.M
local F = { D = D, K = K, H = H, M = M, DAY = 86400, KEY = K.KEY, KEY2 = K.KEY2, G = K.G, ROOT = root }
F.EVENTS = { "REALM_BOUNTY_CHANGED", "REALM_CLAIM_NEW", "REALM_CLAIM_SETTLED", "REALM_EARNED_CHANGED", "REALM_REMIND",
  "DEBT_PAID", "DEBT_RECEIVED", "CLAIM_NEW", "DEBT_MAIL", "REALM_HONOR_CATCH", "REALM_HONOR_CHANGED", "REALM_THANKS",
  "REALM_STATE", "REALM_LIST_CHANGED", "REALM_TIER", "AVENGED_HEARD", "EARNED_NEW", "CLAIM_SETTLED", "OWN_KILL" }

local function word(i)
  local s = ""
  for _ = 1, 3 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end
-- key becomes most wanted for client c (10 victims, 5 guilds, 3 days)
function F.wanted(c, key, n, level)
  local name = (key or F.KEY):gsub("%-", " ", 1)
  for i = 1, n or 10 do
    local ok, why = c.ns.Realm.Hear("V" .. word(i) .. " Opfer", { name = name, class = "ROGUE", level = level or 60, guild = "Nacht",
      t = c.ns.Realm.Now() - 60 - (i % 3) * F.DAY, map = 1434, vl = 40, vg = "Gilde " .. word(i % 5), vk = 9, fe = 0, cr = 0, rp = 0 },
      { level = 60 })
    if not ok and why ~= "day" and why ~= "known" then error("not heard: " .. tostring(why), 2) end
  end
end
function F.welt()
  math.randomseed(200)
  local W = H.welt(F.EVENTS)
  M.epoch = 1700000000
  M.AddEnemy("nameplate9", { name = "Taeter", surname = "Lamm", guid = K.GUID, level = 60, faction = "Alliance" })
  M.AddEnemy("nameplate8", { name = "Rabe", surname = "Schwarz", guid = K.GUID2, level = 60, faction = "Alliance" })
  local X = M.NewChannels(W)
  F.W, F.X = W, X
  -- o.db, o.guild, o.on = false (as shipped), o.files, o.dir, o.version, o.friends
  function W.neu(name, surname, o)
    o = o or {}
    local files = o.files
    if not files and not o.dir then files = {}; for _, f in ipairs(M.Files()) do files[#files + 1] = f end; files[#files + 1] = "Debt.lua" end
    local c = W.client(name, surname, o.guild, { db = o.db, files = files, dir = o.dir, version = o.version, fullSender = true,
      friends = o.friends })
    c.full = name .. " " .. surname
    local e = c.env
    e.GetMoney = function() return (o.gold or 100000) * 10000 end
    e.GetSendMailMoney = function() return c.mailCopper or 0 end
    e.GetPlayerTradeMoney = function() return c.tradeCopper or 0 end
    e.GetTargetTradeMoney = function() return c.theirCopper or 0 end
    e.ERR_TRADE_COMPLETE = "Trade complete."
    c.inbox = {}
    e.GetInboxHeaderInfo = function(i) local m = c.inbox[i]; if m then return "icon", "icon", m.from, "", m.copper end end
    e.SendMail = function() end
    e.TakeInboxMoney = function() end
    e.hooksecurefunc = function(fn, post) local old = e[fn]; e[fn] = function(...) old(...); post(...) end end
    local un = e.UnitName
    e.UnitName = function(t) if t == "NPC" then return c.tradeName, c.tradeSurname end return un(t) end
    X.attach(c, o.attach)
    -- a whisper to somebody who is not there: the game says so to the sender a moment later (assumed, as in the head of
    -- funktion_07; not measured for whispers of addons)
    e.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
    local send = e.C_ChatInfo.SendAddonMessage
    e.C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
      if channel == "WHISPER" then
        local x = W.find(target)
        if not (x and x.online ~= false and x.loggedIn) then
          M.timers[#M.timers + 1] = { at = M.now + 0.2, fn = function()
            if c.loggedIn then c.fire("CHAT_MSG_SYSTEM", e.ERR_CHAT_PLAYER_NOT_FOUND_S:format(target)) end
          end }
        end
      end
      return send(prefix, text, channel, target)
    end
    return c
  end
  return W, X
end
function F.an(c) c.ns.Realm.SetBeta(true); c.ns.Realm.SetJoin(true) end
function F.mods(c) c.R, c.N, c.B, c.Ho, c.De = c.ns.Realm, c.ns.RealmNet, c.ns.RealmBounty, c.ns.RealmHonor, c.ns.Debt end
-- n logged-in clients taking part, all in the channel, KEY most wanted for everybody
local NAMES = { { "Anton", "Wurst" }, { "Berta", "Senf" }, { "Cora", "Klee" }, { "Dora", "Kraut" } }
function F.runde(n, o)
  o = o or {}
  local W, X = F.welt()
  local cs = {}
  for i = 1, n do cs[i] = W.neu(NAMES[i][1], NAMES[i][2], o[i]) end
  for i = 1, n do cs[i].login() end
  for i = 1, n do if not (o[i] and o[i].on == false) and cs[i].ns.Realm then F.an(cs[i]) end; F.mods(cs[i]) end
  W.run(o.wait or 30)
  for i = 1, n do if cs[i].R and cs[i].R.Enabled() and not o.plain then F.wanted(cs[i]) end end
  W.run(6)
  return W, X, cs[1], cs[2], cs[3], cs[4]
end
function F.toetet(c, guid, unsure) K.toetet(c, guid, unsure) end
function F.brief(von, an, gold)
  von.mailCopper = gold * 10000
  von.ns.Debt.OnSendMail(an.full)
  von.fire("MAIL_SEND_SUCCESS")
  an.inbox = { { from = von.full, copper = gold * 10000 } }
end
function F.nimmt(c, i) c.env.TakeInboxMoney(i or 1) end
function F.zahl(c, ev) return H.zaehle(c, ev) end
function F.letztes(c, ev) for i = #c.events, 1, -1 do if c.events[i][1] == ev then return c.events[i] end end end
function F.tage(n) M.epoch = M.epoch + math.floor(n * F.DAY) end
-- messages with the new prefix accepted on channel or whisper: kinds as a string
function F.arten(W, X, from)
  local t = {}
  local function nimm(m) if m.prefix == "RevengeBookNet" and (not from or m.sender == from) then t[#t + 1] = m.text:match("^%d(%a)") or "?" end end
  for _, m in ipairs(W.sent) do nimm(m) end
  for _, m in ipairs(X.sent) do nimm(m) end
  return table.concat(t)
end
-- the same account logs out and in again (o.name, o.surname: with another char); saved data stays
function F.relog(c, o)
  o = o or {}
  local W = F.W
  c.fire("PLAYER_LOGOUT")
  local db = H.tiefe_kopie(c.env.DeathNoteDB)
  c.loggedIn = false
  for i = #W.clients, 1, -1 do if W.clients[i] == c then table.remove(W.clients, i) end end
  local n = W.neu(o.name or c.name, o.surname or c.surname, { db = db, guild = o.guild or c.guild, files = o.files, dir = o.dir,
    version = o.version, friends = c.friendNames, attach = o.attach })
  n.login(); F.mods(n)
  return n
end
F.soll, F.lauf, F.fertig = H.erwartet, H.lauf, H.fertig
return F
