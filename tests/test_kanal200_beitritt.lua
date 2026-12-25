-- Most Wanted, channel: the switch, the join, the spare names, leaving (RealmNet.lua).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no
local ROOM, ROOM2 = N.ROOM, N.ROOM2

-- counts what a client asks the game for
local function watch(_, cs)
  for _, c in ipairs(cs) do
    c.asked = { prefix = 0, join = 0, leave = 0, filter = 0 }
    local reg, join, leave = c.env.C_ChatInfo.RegisterAddonMessagePrefix, c.env.JoinTemporaryChannel, c.env.LeaveChannelByName
    c.env.C_ChatInfo.RegisterAddonMessagePrefix = function(p) if p == "RevengeBookNet" then c.asked.prefix = c.asked.prefix + 1 end return reg(p) end
    c.env.JoinTemporaryChannel = function(...) c.asked.join = c.asked.join + 1; c.asked.pw = c.asked.pw or select(2, ...); return join(...) end
    c.env.LeaveChannelByName = function(...) c.asked.leave = c.asked.leave + 1; return leave(...) end
    c.env.ChatFrame_AddMessageEventFilter = function(ev, fn) c.asked.filter = c.asked.filter + 1; c.filters = c.filters or {}; c.filters[ev] = fn end
  end
end
local function frames(c, ev) local n = 0; for _, f in ipairs(c.frames) do if f.events[ev] then n = n + 1 end end return n end

test("switch off, and 'guild and friends only': no join, no prefix, no event, no filter, nothing sent", function()
  local W, X, a = N.world(1, { off = true, before = watch, wait = 1 })
  local events = frames(a, "CHAT_MSG_CHANNEL_NOTICE")
  N.die(W, a); W.run(200)
  local function silent(what)
    eq(a.asked.join, 0, what); eq(a.asked.prefix, 0, what); eq(a.asked.filter, 0, what); eq(a.asked.leave, 0, what)
    eq(#X.calls, 0, what); eq(frames(a, "CHAT_MSG_CHANNEL_NOTICE"), events, what)
    local good, why = N.net(a).Send("D", N.deed()); no(good); eq(why, "off")
  end
  silent("shipped"); eq(N.state(a), "off"); eq(a.env.DeathNoteDB.realm, nil, "no table")
  a.ns.Realm.SetBeta(true); W.run(100); silent("not asked yet"); eq(N.state(a), "asking")
  a.ns.Realm.SetJoin(false); N.die(W, a, { name = "Rabe" }); W.run(100); silent("guild and friends only"); eq(N.state(a), "off")
end)

test("join after JOIN_DELAY, /1 and /2 keep their numbers even where a join takes the first one", function()
  for _, shift in ipairs({ false, true }) do
    local W, X, a = N.world(1, { wait = 0, before = function(x, cs) x.shift = shift; watch(x, cs) end })
    eq(N.state(a), "waiting"); W.run(9); eq(a.asked.join, 0, "not before"); eq(a.asked.prefix, 1)
    W.run(8); ok(X.isMember(a, ROOM)); eq(N.state(a), "alone"); eq(a.asked.pw, nil, "never a password")
    if not shift then eq((a.env.GetChannelName("General")), 1); eq((a.env.GetChannelName("Trade")), 2) end
    eq(a.env.DeathNoteDB.realm.net.name, ROOM); eq(a.env.DeathNoteDB.realm.net.idx, 1)
  end
  -- General comes late: we wait for it
  local slots
  local W, X, a = N.world(1, { wait = 12, attach = { { general = false } }, before = function(x, cs) watch(x, cs); slots = x.clients[cs[1]].slots end })
  eq(a.asked.join, 0); slots[1], slots[2] = "General", "Trade"; W.run(8)
  eq((a.env.GetChannelName(ROOM)), 3)
  -- a client without them (it left them): in all the same
  W, X, a = N.world(1, { wait = 40, attach = { { general = false } } }); ok(X.isMember(a, ROOM))
end)

test("the name is not the probe's, holds no '-', and the probe's room is not ours", function()
  local _, _, a, b = N.world(2)
  for _, n in ipairs(N.net(a).C.NAMES) do no(n:find("-", 1, true)); no(n:find("RevengeBookNet", 1, true)) end
  N.kind(b, "z"); N.raw(b, "1z40H\tx", "Anton Wurst-Forever", "CHANNEL", "RevengeBookNet1")
  eq(#b.got, 0); eq(N.count(b, "drop.room"), 1)
  N.raw(b, "P1\tN\t1\t123\tGrimmzahn Probe", "Anton Wurst-Forever"); eq(N.count(b, "drop.proto"), 1); eq(N.count(b, "mutes"), 0)
end)

test("switched off in use: out of the channel at once, the events given back, nothing more sent; on again: back", function()
  local W, X, a, b = N.world(2, { before = watch })
  N.kind(a, "z"); N.kind(b, "z")
  local events = frames(a, "CHAT_MSG_CHANNEL_NOTICE")
  ok(N.net(a).Send("z", { "eins" }, { delay = 5 }))
  a.ns.Realm.SetJoin(false)
  no(X.isMember(a, ROOM)); eq(frames(a, "CHAT_MSG_CHANNEL_NOTICE"), events - 1); eq(N.state(a), "off")
  W.run(100); eq(#N.calls(X, a), 0); no(X.isMember(a, ROOM))
  a.ns.Realm.SetJoin(true); W.run(20); ok(X.isMember(a, ROOM)); ok(N.net(a).Send("z", { "zwei" })); W.run(5)
  eq(#b.got, 1); eq(b.got[1][2][1], "zwei")
  -- in the middle of a join
  local W2, X2, c = N.world(1, { wait = 10.1 }); c.ns.Realm.SetBeta(false); W2.run(30); no(X2.isMember(c, ROOM)); eq(N.state(c), "off")
end)

test("a full channel: the spare name, both late ones meet there, state moved", function()
  local W, X, a, b, c = N.world(3, { wait = 0, before = function(x) x.limit(1) end })
  W.run(10.8); X.limit(2); W.run(60)
  local inFirst = X.members(ROOM, "Horde")
  eq(inFirst, 1); eq(X.members(ROOM2, "Horde"), 2)
  local moved = 0
  for _, x in ipairs({ a, b, c }) do if N.state(x) == "moved" then moved = moved + 1; eq(N.count(x, "move.full"), 1) end end
  eq(moved, 2)
  -- all names full: state full, a pause, and at most ROUNDS rounds
  W, X, a = N.world(1, { wait = 0, before = function(x, cs) x.limit(0); watch(x, cs) end })
  W.run(120); eq(N.state(a), "full"); local n = a.asked.join; eq(n, 5)
  N.kind(a, "z"); local good, why = N.net(a).Send("z", { "x" }); no(good); eq(why, "full")
  W.run(600); eq(a.asked.join, n, "a pause"); W.run(9000); eq(a.asked.join, 15, "three rounds, then rest")
end)

test("kick, ban, password: everybody goes to the same spare name, the one who did it is muted, no ping-pong", function()
  for _, how in ipairs({ "kick", "ban", "password", "takeOver" }) do
    local W, X, a, b, c = N.world(3, { before = watch })
    N.kind(a, "z"); N.kind(b, "z"); N.kind(c, "z")
    if how == "kick" then X.kick(b, ROOM) elseif how == "ban" then X.ban(b, ROOM)
    elseif how == "password" then X.password(ROOM, "zu") else X.takeOver(ROOM) end
    W.run(30)
    eq(X.members(ROOM, "Horde"), 0, how); eq(X.members(ROOM2, "Horde"), 3, how)
    for _, x in ipairs({ a, b, c }) do
      eq(N.state(x), "moved", how); eq(N.count(x, "moves"), 1, how); eq(x.asked.join, 2, how); eq(x.asked.pw, nil)
      eq(x.env.DeathNoteDB.realm.net.idx, 2)
    end
    if how == "kick" or how == "ban" then   -- Anton owns the channel, so the kick bears his name
      ok(b.ns.Realm.Muted("Anton Wurst-Forever")); ok(c.ns.Realm.Muted("Anton Wurst")); no(a.ns.Realm.Muted("Anton Wurst"))
    elseif how == "password" then ok(a.ns.Realm.Muted("Fremder Besitzer")) end
    N.net(b).Send("z", { "x" }); W.run(5); eq(#c.got, 1, how)
  end
  -- chased through all names: it ends
  local W, X, a, b = N.world(2, { before = watch })
  for _ = 1, 40 do for _, n in ipairs(N.net(a).C.NAMES) do X.kick(a, n); X.kick(b, n) end W.run(60) end
  ok(N.count(a, "moves") <= 12, "moves " .. N.count(a, "moves")); ok(a.asked.join <= 15); W.run(4000)
  -- a newcomer finds the password and goes the same way
  local d
  W, X, a, b, d = N.world(3, { off = true, wait = 1 })
  N.on(a); N.on(b); W.run(20); X.password(ROOM, "zu"); W.run(20); N.on(d); W.run(40)
  eq(X.members(ROOM2, "Horde"), 3)
end)

test("out without a kick: once back to the same name, then on; a missing number alone never moves", function()
  local W, X, a = N.world(1)
  X.leave(a, ROOM); W.run(1); eq(N.state(a), "waiting"); W.run(15); ok(X.isMember(a, ROOM)); eq(N.count(a, "moves"), 0)
  X.leave(a, ROOM); W.run(30); ok(X.isMember(a, ROOM2)); eq(N.count(a, "moves"), 1)
  local W2, X2, b = N.world(1); N.kind(b, "z")
  local get = b.env.GetChannelName
  for _ = 1, 4 do
    b.env.GetChannelName = function() return 0 end; N.net(b).Send("z", { "x" }); W2.run(3)
    b.env.GetChannelName = get; W2.run(30)
  end
  eq(N.count(b, "moves"), 0); eq(N.state(b), "alone"); eq(#N.calls(X2, b, true), 4, "nothing lost")
  -- one of each: the missing number neither counts as leaving nor is it taken for the second time
  for _, order in ipairs({ "leave", "gone" }) do
    W2, X2, b = N.world(1); N.kind(b, "z"); get = b.env.GetChannelName
    local function gone() b.env.GetChannelName = function() return 0 end; N.net(b).Send("z", { "x" }); W2.run(3); b.env.GetChannelName = get; W2.run(30) end
    local function leave() X2.leave(b, ROOM); W2.run(30) end
    if order == "leave" then leave(); gone() else gone(); leave() end
    eq(N.count(b, "left"), 2, order); eq(N.count(b, "moves"), 0, order); ok(X2.isMember(b, ROOM), order)
  end
end)

test("no answer to the join: tried again on the same name first; without the game's functions: blocked, no error", function()
  local W, X, a = N.world(1, { wait = 0, before = function(x, cs)
    watch(x, cs)
    local join, n = cs[1].env.JoinTemporaryChannel, 0
    cs[1].env.JoinTemporaryChannel = function(...) n = n + 1; if n > 2 then return join(...) end end
  end })
  W.run(70); ok(X.isMember(a, ROOM)); eq(N.count(a, "moves"), 0)
  for _, name in ipairs({ "join", "number" }) do
    W, X, a = N.world(1, { before = function(_, cs)
      if name == "number" then cs[1].env.GetChannelName = nil else cs[1].env.JoinTemporaryChannel, cs[1].env.JoinChannelByName = nil, nil end
    end, wait = 60 })
    eq(N.state(a), "blocked"); eq(#X.calls, 0)
  end
end)

test("after a /reload: stays in the channel it stands in", function()
  local W, X, a = N.world(1); X.kick(a, ROOM); W.run(20); ok(X.isMember(a, ROOM2))
  local db = a.env.DeathNoteDB
  local new = W.client("Anton", "Wurst", "Metzger", { fullSender = true, files = N.FILES, db = db })
  local slots = X.clients[a].slots
  X.replace(a, new); a.online = false
  X.clients[new].slots = slots; X.rooms[ROOM2:lower() .. "/Horde"].members[new] = true; slots[3] = ROOM2
  new.login(); W.run(20); eq(N.net(new).Counters().name, ROOM2); eq(N.count(new, "moves"), 0); eq(X.members(ROOM, "Horde"), 0)
end)

test("the channel out of the chat windows and its lines out of the chat; other lines pass", function()
  local gone
  local W, X, a = N.world(1, { before = function(x, cs)
    watch(x, cs); x.shown = true
    cs[1].env.ChatFrame1 = {}
    cs[1].env.ChatFrame_RemoveChannel = function(f, n) gone = { f, n }; x.shown = false end
  end })
  ok(gone and gone[1] == a.env.ChatFrame1); eq(gone[2], ROOM); eq(a.env.DeathNoteDB.realm.net.runs[1].shown, false)
  local f = a.filters.CHAT_MSG_CHANNEL_NOTICE
  ok(f(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "3. " .. ROOM, "", "", 0, 3, ROOM))
  no(f(nil, "CHAT_MSG_CHANNEL_NOTICE", "YOU_CHANGED", "", "", "1. General", "", "", 0, 1, "General"))
  no(f(nil, "CHAT_MSG_CHANNEL_NOTICE", M.Secret("s"), "", "", M.Secret("s"), "", "", 0, 1, M.Secret("s")))
  no(f(nil, "CHAT_MSG_SYSTEM", "irgendwas")); no(f(nil, "CHAT_MSG_SYSTEM", M.Secret("s")))
  -- without a way to take it out: only noted
  W, X, a = N.world(1, { before = function(x) x.shown = true end })
  eq(a.env.DeathNoteDB.realm.net.runs[1].shown, true); ok(X.isMember(a, ROOM))
end)

M.done("test_kanal200_beitritt")
