-- Most Wanted, core: the one switch. Off = no table, no handler, nothing heard; the hidden command; the first question.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no

test("off as shipped: no table, no handler, a death and a message leave nothing", function()
  local bus, events = {}, {}
  local files = {}      -- the core alone: the channel, the bounty and the board have handlers of their own
  for _, f in ipairs(K.FILES) do if not f:find("^Realm%u") then files[#files + 1] = f end end
  local ns, R = K.load({ off = true, files = files })
  no(R.GATE); no(R.Available()); eq(R.Joined(), nil); no(R.Enabled())
  local on, reg = ns.On, ns.RegisterEvent
  ns.On = function(s, ev, fn) bus[#bus + 1] = ev; return on(s, ev, fn) end
  ns.RegisterEvent = function(s, ev, fn) events[#events + 1] = ev; return reg(s, ev, fn) end
  no(R.SetJoin(true), "without the switch no answer")
  K.die()
  local h, why = K.hear("Anna Apfel")
  no(h); eq(why, "off")
  eq(#R.List(), 0); eq(R.Tier("Grimm-Zorn"), 0); eq(R.Get("Grimm-Zorn"), nil); eq((R.Count()), 0); eq(#R.OwnDeeds(), 0)
  eq(R.Stats().state, "off")
  eq(_G.DeathNoteDB.realm, nil, "no table")
  eq(#bus + #events, 0, "nothing registered")
  eq(#M.Fired("REALM_STATE") + #M.Fired("REALM_OWN_DEED"), 0)
  -- switched on, the handlers come once
  R.SetBeta(true); R.SetJoin(true); R.SetJoin(false); R.SetJoin(true)
  eq(table.concat(bus, ","), "DEATH_RECORDED"); eq(table.concat(events, ","), "PLAYER_REGEN_ENABLED")
end)

test("the file registers only READY while it loads", function()
  local reg = {}
  local src = assert(loadfile(M.ADDON_DIR .. "Realm.lua"))
  local ns = K.load({ off = true })
  local fake = setmetatable({ On = function(_, ev) reg[#reg + 1] = ev end,
    RegisterEvent = function(_, ev) reg[#reg + 1] = ev end }, { __index = ns })
  src("DeathNote", fake)
  eq(table.concat(reg, ","), "READY")
end)

test("asking: available without an answer hears nothing; no = off, the answer can change", function()
  local _, R = K.load({ off = true })
  R.SetBeta(true)
  ok(R.Available()); eq(R.Joined(), nil); no(R.Enabled()); eq(R.Stats().state, "asking")
  no((K.hear("Anna Apfel")))
  R.SetJoin(false); eq(R.Joined(), false); eq(R.Stats().state, "off"); no((K.hear("Anna Apfel")))
  R.SetJoin(true); ok(R.Enabled()); ok((K.hear("Anna Apfel")))
  ok(_G.DeathNoteDB.realm.joinT)
  eq(#M.Fired("REALM_STATE"), 3)
  R.SetBeta(false); no(R.Available()); no((K.hear("Berta Birne")))
end)

test("/dn realm beta on|off; anything else is an unknown command as before", function()
  local ns, R = K.load({ off = true })
  ns.HandleSlash("realm beta on"); ok(R.Available())
  ns.HandleSlash("realm beta off"); no(R.Available())
  M.chat = {}
  ns.HandleSlash("realm"); ns.HandleSlash("realm beta")
  eq(#M.chat, 2); ok(M.chat[1]:find(ns.L.CHAT_UNKNOWN_CMD, 1, true)); no(R.Available())
end)

test("GATE alone switches it on", function()
  local _, R = K.load({ off = true })
  R.GATE = true
  ok(R.Available()); ok(R.SetJoin(true)); ok((K.hear("Anna Apfel")))
end)

M.done("test_kern200_schalter")
