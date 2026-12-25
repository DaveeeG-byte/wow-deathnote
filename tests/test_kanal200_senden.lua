-- Most Wanted, channel: the queue, the budget, codes and late refusals, whispers, the contract of Register and Send.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no
local ROOM, ROOM2 = N.ROOM, N.ROOM2

local function pair(opts, over)
  local W, X, a, b, c = N.world(opts and opts.n or 2, opts)
  for _, x in ipairs({ a, b, c }) do N.kind(x, "z", over); N.kind(x, "w", { whisper = true }) end
  return W, X, a, b, c
end
local function send(c, text, opt, kind) return N.net(c).Send(kind or "z", { text }, opt) end
local function heard(c) local o = {}; for i, g in ipairs(c.got) do o[i] = g[2][1] end return o end

test("contract: what goes in comes out, sender from the server, level in meta; bad calls give a reason", function()
  local W, X, a, b = pair()
  local t = { "Grimm Zorn", "", "a%09b", "50%", 7, "ü" }
  ok(N.net(a).Send("z", t)); W.run(3)
  local g = b.got[1]
  eq(g[1], "Anton Wurst-Forever"); eq(#g[2], 6); eq(g[2][1], "Grimm Zorn"); eq(g[2][2], ""); eq(g[2][3], "a%09b"); eq(g[2][5], "7"); eq(g[2][6], "ü")
  eq(g[3].level, 40); eq(g[3].whisper, false); eq(#a.got, 0, "not to myself"); eq(N.count(a, "drop.echo"), 1)
  eq(X.calls[1].channel, "CHANNEL"); eq(X.calls[1].target, "3"); eq(X.calls[1].text:sub(1, 6), "1z40H\t")
  local net = N.net(a)
  local function bad(why, ...) local good, w = net.Send(...); no(good, why); eq(w, why) end
  bad("kind", "q", {}); bad("kind", nil, {}); bad("way", "z", { "x" }, { to = "Berta Senf" }); bad("to", "w", { "x" }, { to = "Berta" })
  bad("to", "w", { "x" }, { to = "Anton Wurst" }); bad("long", "z", { ("x"):rep(125), ("x"):rep(124) }); bad("encode", "z", { {} }); bad("encode", "z", { "a|cffb" }); bad("encode", "z", { "a\tb" }); bad("encode", "z", { M.Secret("s") })
  ok(net.Send("z", { ("x"):rep(190) })); W.run(3); eq(#b.got, 2)
  N.kind(a, "y", { encode = function() return nil end }); bad("encode", "y", {})
  no(net.Register("z", { encode = print, decode = print, handle = print })); no(net.Register("zz", {})); no(net.Register("x", {}))
  eq(net.PREFIX, "RevengeBookNet")
end)

test("one at a time, SEND_GAP apart, 8 a minute and 50 an hour; new before repetition, repetitions half at most", function()
  local W, X, a = pair()
  local C = a.ns.Realm.C
  for i = 1, 30 do ok(send(a, "alt" .. i, { prio = "repeat" })) end
  for i = 1, 10 do ok(send(a, "neu" .. i, { prio = "new" })) end
  W.run(62)
  local l = N.calls(X, a, true)
  eq(#l, C.SEND_PER_MIN)
  for i = 1, #l do ok(l[i].text:find("neu", 1, true), "new first") end
  for i = 2, #l do ok(l[i].at - l[i - 1].at >= C.SEND_GAP - 0.001, "gap") end
  -- an hour under pressure
  for _ = 1, 60 do
    for i = 1, 3 do send(a, "mehr" .. i, { prio = "new" }) end
    send(a, "wieder", { prio = "repeat" }); W.run(60)
  end
  l = N.calls(X, a, true)
  ok(N.most(l, 60) <= C.SEND_PER_MIN); ok(N.most(l, 3600) <= C.SEND_PER_HOUR, "hour " .. N.most(l, 3600)); ok(#l >= C.SEND_PER_HOUR)
  -- only repetitions: half
  W, X, a = pair()
  for i = 1, 55 do send(a, "alt" .. i, { prio = "repeat" }) end
  W.run(3500)
  l = N.calls(X, a, true); eq(#l, C.SEND_PER_HOUR / 2); ok(N.most(l, 60) <= C.SEND_PER_MIN / 2)
  ok(send(a, "neu")); W.run(3); eq(#N.calls(X, a, true), #l + 1, "room for something new is left")
end)

test("the budget holds over a /reload", function()
  local W, X, a = pair()
  for i = 1, 8 do send(a, "n" .. i) end
  W.run(30); eq(#N.calls(X, a, true), 8)
  local db = a.env.DeathNoteDB
  a.online = false
  local new = W.client("Anton", "Wurst", "Metzger", { fullSender = true, files = N.FILES, db = db })
  X.replace(a, new); new.login(); N.kind(new, "z"); W.run(16)
  local n = #X.calls; N.net(new).Send("z", { "x" }); W.run(5); eq(#X.calls, n, "the receivers still count")
  W.run(30); eq(#X.calls, n + 1)
end)

test("the sender keeps to perMinute of a kind, so nobody drops him", function()
  local W, _, a, b = pair(nil, { perMinute = 3 })
  for i = 1, 6 do send(a, "n" .. i) end
  W.run(20); eq(#b.got, 3); W.run(120); eq(#b.got, 6); eq(N.count(b, "drop.cap"), 0)
end)

test("delay, and nothing goes out in a fight", function()
  local W, X, a, b = pair()
  send(a, "spaet", { delay = 30 }); W.run(28); eq(#b.got, 0); W.run(4); eq(#b.got, 1)
  a.combat = true; send(a, "kampf"); W.run(100); eq(#b.got, 1); eq(#X.calls, 1)
  a.combat = false; a.fire("PLAYER_REGEN_ENABLED"); W.run(1); eq(#b.got, 2)
  a.env.C_ChatInfo.InChatMessagingLockdown = function() return true end
  send(a, "zu"); W.run(100); eq(#b.got, 2); a.env.C_ChatInfo.InChatMessagingLockdown = nil; W.run(70); eq(#b.got, 3)
end)

test("throttle code: wait and try again, longer each time, nothing lost, no hammering", function()
  for _, code in ipairs({ 3, 8 }) do
    local W, X, a, b = pair()
    X.throttle(a, 1, code)
    for i = 1, 3 do send(a, "n" .. i) end
    W.run(300)
    local n = #N.calls(X, a); ok(n >= 3 and n <= 6, "tries " .. n); eq(#b.got, 0); eq(N.count(a, "moves"), 0); eq(N.state(a), "alone")
    X.throttle(a, nil); W.run(400); eq(table.concat(heard(b), " "), "n1 n2 n3")
  end
end)

test("a late refusal is seen: not counted as sent, sent again; done says what became of it", function()
  local W, X, a, b = pair()
  local said = {}
  X.lateRefusal(a, "NOT_ALLOWED_IN_CHANNEL", 2)
  send(a, "eins", { done = function(good, why) said[#said + 1] = { good, why } end })
  W.run(5); eq(N.count(a, "late"), 1); eq(#said, 0); X.lateRefusal(a, false); W.run(40)
  eq(#b.got, 1); eq(#said, 1); eq(said[1][1], true)
  X.lateRefusal(a, "THROTTLED", 1); send(a, "zwei"); W.run(5); eq(N.count(a, "throttled"), 1); X.lateRefusal(a, false); W.run(60); eq(#b.got, 2)
  -- swallowed without a word: the missing echo shows it
  X.lose(a); send(a, "drei", { done = function(good, why) said[#said + 1] = { good, why } end }); W.run(20)
  eq(said[2][1], false); eq(said[2][2], "lost"); eq(N.count(a, "lost"), 1)
end)

test("refused: blocked and listening, rare tries; only for good another name once, then back; free again", function()
  for _, late in ipairs({ false, true }) do
    local W, X, a, b = pair()
    local function off() if late then X.lateRefusal(a, "NOT_ALLOWED_IN_CHANNEL", 1) else X.refuse(a, 9) end end
    local function on() if late then X.lateRefusal(a, false) else X.refuse(a, nil) end end
    local function feed(sec) for _ = 1, sec / 600 do send(a, "n"); W.run(600) end end
    off(); feed(1800)
    eq(N.state(a), "blocked"); ok(X.isMember(a, ROOM)); eq(N.count(a, "moves"), 0, "a short trouble parts nobody")
    ok(#N.calls(X, a) <= 5, "tries " .. #N.calls(X, a))
    send(b, "hallo"); W.run(5); eq(a.got[1][2][1], "hallo", "still hears")
    on(); feed(1800); ok(#b.got >= 1); ok(N.state(a) ~= "blocked"); ok(X.isMember(a, ROOM))
    off(); feed(6 * 3600)
    eq(N.state(a), "blocked"); ok(X.isMember(a, ROOM)); eq(N.count(a, "moves"), 2, "there and back, once")
    on(); feed(3600); ok(X.isMember(a, ROOM)); ok(N.state(a) ~= "blocked")
    ok(#N.calls(X, a) < 80)
  end
  -- the channel itself refuses: the spare name works, we stay there
  local W, X, a = pair()
  local call = a.env.C_ChatInfo.SendAddonMessage
  a.env.C_ChatInfo.SendAddonMessage = function(p, t, ch, id) if X.isMember(a, ROOM) and ch == "CHANNEL" then return 9 end return call(p, t, ch, id) end
  for _ = 1, 12 do send(a, "n"); W.run(600) end
  ok(X.isMember(a, ROOM2)); eq(N.state(a), "moved"); eq(N.count(a, "moves"), 1)
end)

test("whisper: only to the one, with the full name; refused: over the channel, everybody else drops it", function()
  local W, X, a, b, c = pair({ n = 3 })
  ok(send(a, "geheim", { to = "Berta Senf" }, "w")); W.run(3)
  eq(#b.got, 1); eq(b.got[1][3].whisper, true); eq(b.got[1][1], "Anton Wurst-Forever"); eq(#c.got, 0); eq(#N.calls(X, a), 0); eq(a.whispers, 1)
  a.whisperResult = 12
  send(a, "umweg", { to = "Berta Senf" }, "w"); W.run(6)
  eq(#b.got, 2); eq(b.got[2][2][1], "umweg"); eq(b.got[2][3].whisper, true); eq(#c.got, 0); eq(N.count(c, "drop.other"), 1); eq(#N.calls(X, a), 1)
  a.whisperResult = nil
  -- the game says later that there is no such player: over the channel too, and the line stays out of the chat
  a.env.ERR_CHAT_PLAYER_NOT_FOUND_S = "Kein Spieler mit dem Namen '%s' gefunden."
  local line = "Kein Spieler mit dem Namen 'Berta Senf' gefunden."
  b.online = false; send(a, "weg", { to = "Berta Senf" }, "w"); W.run(1); b.online = true
  eq(N.net(a).Filter(nil, "CHAT_MSG_SYSTEM", line), true); no(N.net(a).Filter(nil, "CHAT_MSG_SYSTEM", "Kein Spieler mit dem Namen 'Curt Brot' gefunden."))
  a.fire("CHAT_MSG_SYSTEM", line); W.run(5); eq(#b.got, 3); eq(b.got[3][2][1], "weg")
  W.run(10); no(N.net(a).Filter(nil, "CHAT_MSG_SYSTEM", line), "the player's own whisper later is not touched")
  -- a kind that is never personal does not come as a whisper
  N.raw(b, "1z40H\tx", "Curt Brot-Forever", "WHISPER"); eq(#b.got, 3); eq(N.count(b, "drop.way"), 1)
end)

test("a crowd stretches the gap", function()
  local W, X, a = pair()
  eq(N.net(a).Brake(), 1)
  for i = 1, 180 do N.raw(a, "1z40H\tx", "Nn" .. string.char(97 + i % 26) .. string.char(97 + math.floor(i / 26)) .. " Viel-Forever") end
  eq(N.net(a).Brake(), 9)
  for i = 1, 3 do send(a, "n" .. i) end
  W.run(100); local l = N.calls(X, a, true); ok(l[2].at - l[1].at >= 17, "gap"); W.run(200); eq(N.net(a).Brake(), 1)
end)

test("a full queue: repetitions give way to new ones", function()
  local _, _, a = pair()
  local lost = 0
  for i = 1, 60 do ok(send(a, "r" .. i, { prio = "repeat", done = function(good) if not good then lost = lost + 1 end end })) end
  local good, why = send(a, "r61", { prio = "repeat" }); no(good); eq(why, "queue"); ok(send(a, "neu")); eq(lost, 1)
end)

M.done("test_kanal200_senden")
