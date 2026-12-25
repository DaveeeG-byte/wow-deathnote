-- 2.0.0 reach bounty: shared world of the tests reachb200_*.lua: the world of _reach200.lua with a stand-in channel
-- (tests/_net200.lua), a named own character, gold, mail window, chat and group. Every name is made up.
--   local B = dofile(... .. "/_reachb200.lua")
--   local W = B.world(theme, lang, { me = "Berta Senf", gold = 500, db = saved data, plain = true })
--   W.out()          what this client has sent since the last call; W.hear(list) hands messages of others to it
--   W.msg(from, kind, { fields }, to)   a message of somebody else, made by hand
--   W.words()        every visible text of the right page in one string; W.press(word) presses the button with it there
--   W.days(n)        the clock goes on n days
--   W.calls          what the client was asked to do: { "tell" | "invite" | "chat" | "gold" | "mail", ... }
local here = arg[0]:match("^(.*)/") or "."
local Q = dofile(here .. "/_reach200.lua")
local B = { Q = Q, check = Q.check, THEMES = Q.THEMES, LANGS = Q.LANGS, done = Q.done, clean = Q.clean, KEY = "Taeter-Lamm", DAY = 86400 }

function B.world(theme, lang, o)
  o = o or {}
  local W = Q.world(theme, lang, { join = true, db = o.db })
  local ns = W.ns
  local me = o.me or "Berta Senf"
  local first, sur = me:match("^(%S+) (%S+)$")
  W.me = me
  W.AM.units.player.name, W.AM.units.player.surname = first, sur
  local function put(n, v) rawset(W.G, n, v); rawset(_G, n, v) end
  W.put = put
  W.calls = {}
  local function call(what) return function(...) W.calls[#W.calls + 1] = { what, ... } end end
  W.gold = o.gold or 500
  put("GetMoney", function() return W.gold and W.gold * 10000 or nil end)
  put("ChatFrameUtil", { SendTell = call("tell"), GetActiveWindow = function() end, InsertLink = function() end })
  put("C_PartyInfo", { InviteUnit = call("invite") })
  put("InviteUnit", nil)
  for _, n in ipairs({ "SendChatMessage", "SendMail", "SetSendMailMoney", "SetTradeMoney", "PickupPlayerMoney", "AcceptTrade", "InitiateTrade" }) do put(n, call(n)) end
  W.field = {}
  for _, n in ipairs({ "SendMailNameEditBox", "SendMailSubjectEditBox", "SendMailMoneyGold" }) do
    put(n, { SetText = function(_, t) W.field[n] = t end })
  end
  put("MailFrameTab2", { Click = function() end })
  put("GetSendMailMoney", function() return W.mailCopper or 0 end)
  put("GetInboxHeaderInfo", function() if W.inbox then return "i", "i", W.inbox[1], "", W.inbox[2] end end)
  -- the channel: this client joins, the rest of the world is the list of messages
  package.loaded._net200 = nil
  local net = require("_net200").new()
  net.join(ns, me, 60)
  W.net = net
  local seen = 0
  function W.out()
    local l = {}
    for i = seen + 1, #net.sent do if net.sent[i].from == me then l[#l + 1] = net.sent[i] end end
    seen = #net.sent
    net.wire = {}
    return l
  end
  function W.hear(list)
    for _, m in ipairs(list) do if m.from ~= me then net.inject(m.from, m.kind, m.fields, 60, m.to) end end
    net.deliver()
    W.pass()
  end
  function W.msg(from, kind, fields, to)
    for i = 1, #fields do fields[i] = tostring(fields[i]) end
    return { from = from, kind = kind, fields = fields, to = to }
  end
  function W.bounty(from, gold, key, t) W.hear({ W.msg(from, "B", { key or B.KEY, gold, t or (_G.time() - 60) }) }) end
  ns:Fire("REALM_STATE", "live")
  W.B, W.ui = ns.RealmBounty, ns.RealmBountyUI
  if not o.db and not o.plain then W.gank("Taeter Lamm", 10, 5, 3); W.pass() end
  function W.days(n) W.AM.epoch = W.AM.epoch + math.floor(n * B.DAY) end
  function W.view()       -- the view Bounties by clicks; returns how many it took from the open book
    if not W.shown("DeathNoteFrame") then ns:Fire("TOGGLE_UI"); W.tick() end
    W.click(W.tab("reach")); W.settle()
    for _, b in ipairs(W.ru.area.views) do if b.view == "bounty" then W.click(b) end end
    W.settle()
    return 2
  end
  function W.items() return W.ui.items end
  function W.brows()
    local out = {}
    local v = W.ru.hosts.bounty
    for _, f in ipairs(W.BM.frames) do
      if f._kind == "Button" and f.moral and f.item and f:IsVisible() and v then out[#out + 1] = f end
    end
    return out
  end
  function W.row(kind, name)
    for _, r in ipairs(W.brows()) do if r.item.kind == kind and (not name or r.name._text == name) then return r end end
  end
  local function visible(root, fn)
    for _, f in ipairs(W.BM.frames) do
      if (f._kind == "FontString" or f._kind == "Button") and f:IsVisible() then
        local p = f
        while p and p ~= root do p = p._parent end
        if p then fn(f) end
      end
    end
  end
  function W.words()
    local t = {}
    visible(W.RP(), function(f) if f._kind == "FontString" and type(f._text) == "string" then t[#t + 1] = f._text end end)
    return table.concat(t, "\n")
  end
  function W.has(text) return W.words():find(text, 1, true) ~= nil end
  function W.button(word)
    local hit
    visible(W.RP(), function(f) if f._kind == "Button" and f.text and f.text._text == word then hit = hit or f end end)
    return hit
  end
  function W.press(word)
    local b = W.button(word)
    if not b then error("no button " .. tostring(word) .. " on:\n" .. W.words(), 2) end
    W.click(b); W.tick(1)
    return b
  end
  -- typing into the gold field, key by key
  function W.type(text)
    local eb = W.ui.post.gold
    for ch in text:gmatch(".") do
      eb:SetText((eb:GetText() or "") .. ch)
      if eb._scripts.OnTextChanged then eb._scripts.OnTextChanged(eb, true) end
    end
    return eb:GetText()
  end
  -- the own killing blow on the target, as the client tells it
  function W.kill9(name)
    local first, sur = (name or "Taeter Lamm"):match("^(%S+) (%S+)$")
    W.AM.AddEnemy("nameplate9", { name = first, surname = sur, guid = "Player-9-" .. first })
    W.AM.FireEvent("NAME_PLATE_UNIT_ADDED", "nameplate9")
    W.AM.FireEvent("PARTY_KILL", W.AM.units.player.guid, "Player-9-" .. first)
    W.tick(0.1)
  end
  function W.count(what) local n = 0; for _, c in ipairs(W.calls) do if c[1] == what then n = n + 1 end end return n end
  function W.save()
    local function copy(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[copy(k)] = copy(v) end return o end
    return copy(_G.DeathNoteDB)
  end
  return W
end
return B
