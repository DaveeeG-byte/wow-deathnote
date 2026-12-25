-- Most Wanted, channel: what comes in. Head, broken and foreign messages, floods, secret values, one direction deaf.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no
local V = "Vera Opfer-Forever"

local function one(over)
  local W, X, a, b = N.world(2)
  N.kind(a, "z", over); N.kind(b, "z", over)
  return W, X, a, b
end

test("another protocol digit, an unknown kind: dropped in silence, the sender stays welcome", function()
  local _, _, a = one()
  for i = 1, 4 do N.raw(a, i % 2 == 0 and "2z40H\tx" or "1q40H\tx\t|", V) end
  N.raw(a, "", V); N.raw(a, "2", V)
  eq(#a.got, 0); eq(N.count(a, "drop.proto"), 4); eq(N.count(a, "drop.kind"), 2); eq(N.count(a, "mutes"), 0)
  N.raw(a, "1z40H\tx", V); eq(#a.got, 1); eq(N.state(a), "live")
end)

test("broken: head, level, side, escape, character 0, over 255 bytes, bad recipient; after five the sender is mute", function()
  local list = { "1z", "1z\tx", "1zH\tx", "1z0H\tx", "1z999H\tx", "1z40X\tx", "1z40Hx\tx", "1z40H>\tx", "1z40H>Nurvorname\tx", "1z40H\t%zz", "1z40H\t%7C",
    "1z40H\ta\0b", "1z40H\t" .. ("x"):rep(150) .. "\t" .. ("x"):rep(100), "1z40H" .. ("\tx"):rep(30), "1z40H\t%00" }
  for i, text in ipairs(list) do
    local _, _, a = one(); N.raw(a, text, V); eq(#a.got, 0, "nr " .. i); eq(N.count(a, "drop.broken"), 1, "nr " .. i)
  end
  local _, _, a = one()
  for _ = 1, 5 do N.raw(a, "1z", V) end
  ok(a.ns.Realm.Muted(V)); _, _, a = one()
  for _ = 1, 5 do N.raw(a, "1z40H\t%zz", V) end
  ok(a.ns.Realm.Muted(V)); N.raw(a, "1z40H\tx", V); eq(#a.got, 0); eq(N.count(a, "drop.muted"), 1)
  -- a module that cannot read it, or fails over it
  for _, f in ipairs({ function() return nil end, function() error("x") end }) do
    _, _, a = one({ decode = f }); for _ = 1, 5 do N.raw(a, "1z40H\tx", V) end; ok(a.ns.Realm.Muted(V)); eq(#a.got, 0)
  end
end)

test("the other side: only dropped and counted, whatever it sends; nobody muted, nothing switched off", function()
  local W, X, a, b = N.world(2, { attach = { nil, { faction = "Alliance" } }, before = function(x) x.crossFaction = true end })
  N.kind(a, "z"); N.kind(b, "z")
  for i = 1, 8 do N.net(b).Send("z", { "x" .. i }) end
  W.run(30); eq(#a.got, 0); eq(N.count(a, "drop.side"), 8); eq(N.count(a, "mutes"), 0); eq(N.state(a), "alone"); eq(X.members(N.ROOM), 2)
end)

test("a flood from one sender: mute for the session, the others are still heard", function()
  local _, _, a = one()
  for _ = 1, 40 do N.raw(a, "1z40H\tx", V) end
  eq(#a.got, a.ns.Realm.C.HEAR_PER_MIN); ok(a.ns.Realm.Muted(V)); eq(N.count(a, "mutes"), 1)
  N.raw(a, "1z40H\tx", "Paul Opfer-Forever"); eq(#a.got, 11)
  -- slowly, but too much in an hour; rubbish counts as well
  local W; W, _, a = one()
  for _ = 1, 61 do N.raw(a, "9", V); W.run(10) end
  ok(a.ns.Realm.Muted(V))
end)

test("a flood from many: at most HEAR_ALL_PER_MIN are read, nobody is muted for it; muted ones do not fill it", function()
  local W, _, a = one()
  for i = 1, 200 do N.raw(a, "1z40H\tx", "N" .. string.char(97 + i % 26, 97 + math.floor(i / 26)) .. " Viel") end
  eq(#a.got, a.ns.Realm.C.HEAR_ALL_PER_MIN); eq(N.count(a, "drop.all"), 80); eq(N.count(a, "mutes"), 0)
  W.run(61); N.raw(a, "1z40H\tx", V); eq(#a.got, 121)
  W, _, a = one()
  for _ = 1, 500 do N.raw(a, "1z40H\tx", "Laut Schreier") end
  N.raw(a, "1z40H\tx", V); eq(a.got[#a.got][1], V)
end)

test("limits of a kind: what is too much is dropped, the sender is not muted", function()
  local _, _, a = one({ perMinute = 2, perHour = 3 })
  for _ = 1, 5 do N.raw(a, "1z40H\tx", V) end
  eq(#a.got, 2); eq(N.count(a, "drop.cap"), 3); no(a.ns.Realm.Muted(V))
end)

test("secret values everywhere, a sender without surname, an empty realm name", function()
  local W, X, a, b = one()
  for i = 1, 5 do
    local v = { "RevengeBookNet", "1z40H\tx", "CHANNEL", V, N.ROOM }
    v[i] = M.Secret("s")
    a.fire("CHAT_MSG_ADDON", v[1], v[2], v[3], v[4], "", 0, 3, v[5], 0)
  end
  eq(#a.got, 1, "only the room's name may be unreadable"); eq(#M.errors, 0)
  N.raw(a, "1z40H\tx", "Vera-Forever"); N.raw(a, "1z40H\tx", nil); eq(#a.got, 1); eq(N.count(a, "drop.sender"), 2)
  X.secretSender(true); N.net(b).Send("z", { "x" }); W.run(3); eq(#a.got, 1); X.secretSender(false)
  X.emptyRealm(true); N.net(b).Send("z", { "y" }); W.run(3); eq(#a.got, 2); eq(a.got[2][1], "Berta Senf")
  a.fire("CHAT_MSG_CHANNEL_NOTICE", M.Secret("s"), "", "", M.Secret("s"), "", "", 0, 3, M.Secret("s"))
  a.fire("CHAT_MSG_CHANNEL_NOTICE_USER", "PLAYER_KICKED", M.Secret("s"), "", "3. " .. N.ROOM, M.Secret("s"), "", 0, 3, N.ROOM)
  a.fire("CHAT_MSG_SYSTEM", M.Secret("s")); eq(#M.errors, 0); eq(N.count(a, "moves"), 1)
  X.emptyRealm(false)
end)

test("one direction deaf: the other one is still heard, nobody moves", function()
  local W, X, a, b = one()
  X.deaf(a, b)
  N.net(a).Send("z", { "x" }); N.net(b).Send("z", { "y" }); W.run(5)
  eq(#a.got, 1); eq(#b.got, 0); eq(N.state(a), "live"); eq(N.state(b), "alone"); W.run(2000); eq(N.count(b, "moves"), 0)
end)

test("REALM_STATE on every change, 'live' runs out", function()
  local W, _, a, b = one()
  local seen = {}
  a.ns:On("REALM_STATE", function(s) seen[#seen + 1] = s end)
  N.net(b).Send("z", { "y" }); W.run(5); eq(a.ns.Realm.Stats().state, "live"); W.run(2600); eq(N.state(a), "alone")
  eq(table.concat(seen, " "), "live alone")
end)

test("the saved line: counters of the last five runs; rubbish in it does no harm", function()
  local W, _, a, b = one()
  N.net(b).Send("z", { "y" }); W.run(5)
  local net = a.env.DeathNoteDB.realm.net
  eq(net.runs[1].c["heard.z"], 1); eq(net.runs[1].name, N.ROOM); eq(#net.times, 0); eq(#b.env.DeathNoteDB.realm.net.times, 1)
  for _ = 1, 8 do a.ns.Realm.SetJoin(false); a.ns.Realm.SetJoin(true) end
  eq(#net.runs, 5)
  local S = N.net(a).Sanitize
  for _, x in ipairs({ 5, "x", {}, { name = 5, idx = 99, times = 5, runs = "x" }, { times = { 5, { "x" }, { time() + 1e6, "D" }, { 1, "D" } }, runs = { 5, {}, { at = 1, c = { a = "x", b = 2 } } } } }) do
    local r = S(x, time()); eq(#r.times, 0); eq(r.idx, nil); eq(r.name, nil)
    if #r.runs > 0 then eq(#r.runs, 1); eq(r.runs[1].c.a, nil); eq(r.runs[1].c.b, 2) end
  end
end)

M.done("test_kanal200_hoeren")
