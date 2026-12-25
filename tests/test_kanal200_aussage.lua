-- Most Wanted, channel: the statement D ("I was killed by X") from a death to the other client's list; the rounds of
-- repetitions.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_kanal200")
local M, test, eq, ok, no = N.M, N.test, N.eq, N.ok, N.no
local G = "Grimm-Zorn"
local function killers(c) return c.env.DeathNoteDB.realm.killers end
local function victims(c, key) local n, k = 0, killers(c)[key or G]; for _ in pairs(k and k.victims or {}) do n = n + 1 end return n end
local function own(c, key) return c.env.DeathNoteDB.realm.own[key or G][1] end

test("the text: all fields there and back, at most 128 bytes in a usual case, never over 255", function()
  local _, _, a = N.world(1)
  local E, D = N.net(a).EncodeDeed, N.net(a).DecodeDeed
  local function str(f) local o = {}; for i, x in ipairs(f) do o[i] = tostring(x) end return o end
  for class in pairs({ WARRIOR = 1, PALADIN = 1, HUNTER = 1, ROGUE = 1, PRIEST = 1, SHAMAN = 1, MAGE = 1, WARLOCK = 1, DRUID = 1, DEATHKNIGHT = 1,
    MONK = 1, DEMONHUNTER = 1, EVOKER = 1 }) do
    local d = N.deed({ class = class, fe = 1, cr = 2, rp = 1, vk = 99, vg = "", guild = "Die Nacht" })
    local e = D(str(E(d)))
    for k, v in pairs(d) do eq(e[k], v, k) end
    for k in pairs(e) do ok(d[k] ~= nil, k) end
  end
  local e = D(str(E(N.deed({ guid = false, class = false }))))
  eq(e.guid, nil); eq(e.class, nil)
  local l = #table.concat(str(E(N.deed({ name = "Zwölfzeichen Nachnamelang", guild = "Vierundzwanzig Buchstabe", vg = "Vierundzwanzig Buchstabe" }))), "\t") + 5
  ok(l <= 140, "length " .. l); ok(#table.concat(str(E(N.deed())), "\t") + 5 <= 90)
  -- Chinese guilds of 24 signs on both sides: the GUID gives way, the rest goes
  local long = ("夜"):rep(24)
  ok(N.net(a).Send("D", N.deed({ name = ("夜"):rep(10) .. " " .. ("夜"):rep(10), guild = long, vg = long })))
  for _, bad in ipairs({ {}, { "a" }, { "Grimm Zorn", "", "", "x", "", "1", "1", "1", "", "1", "000" }, { "Grimm Zorn", "", "", "1", "", "1", "1", "1", "", "1", "00" } }) do
    eq(D(bad), nil)
  end
  eq(E(nil), nil); eq(E({}), nil); eq(E(N.deed({ t = 1.5 })), nil); eq(E(N.deed({ name = M.Secret("s") })), nil); eq(E(M.SecretTable()), nil)
  -- a later version adds a field
  local f = str(E(N.deed())); f[12] = "neu"; eq(D(f).name, "Grimm Zorn")
end)

test("a death reaches the others after 5 to 60 seconds, once, and is marked as sent", function()
  local W, X, a, b, c = N.world(3)
  N.die(W, a); eq(own(a).sent, nil)
  local t0 = M.now - 10
  W.run(75)
  local l = N.calls(X, a, true); ok(#l >= 1); ok(l[1].at - t0 >= 5 and l[1].at - t0 <= 75)
  eq(victims(b), 1); eq(victims(c), 1); eq(victims(a), 1); ok(own(a).sent)
  ok(killers(b)[G].victims["Anton-Wurst"]); eq(killers(b)[G].level, 60)
  eq(N.count(b, "deed.ok"), 1); eq(N.state(b), "live"); eq(N.state(c), "live")
end)

test("a level that fits nobody goes through the core's check: mute", function()
  local _, _, a = N.world(1)
  local f = {}; for i, x in ipairs(N.net(a).EncodeDeed(N.deed({ vl = 60 }))) do f[i] = tostring(x) end
  N.raw(a, "1D40H\t" .. table.concat(f, "\t"), "Vera Opfer-Forever")
  eq(N.count(a, "deed.level"), 1); ok(a.ns.Realm.Muted("Vera Opfer"))
  N.raw(a, "1D61H\t" .. table.concat(f, "\t"), "Paul Opfer-Forever"); eq(N.count(a, "deed.ok"), 1, "the level of the head counts")
end)

test("a newcomer learns it from the round of repetitions; who was offline at his death too", function()
  local W, X, a, b, c = N.world(3, { off = true, wait = 1 })
  N.on(a); N.on(b); W.run(20); N.die(W, a); W.run(70); eq(victims(b), 1)
  N.on(c); W.run(1200); eq(victims(c), 1, "from the round")
  -- sent as a repetition
  local rep = 0
  for _, x in ipairs(N.calls(X, a, true)) do if x.text:sub(-1) == "1" then rep = rep + 1 end end
  ok(rep >= 1); eq(N.count(b, "deed.known"), rep)
  -- a statement that never went out is the first of the next round
  W, X, a, b = N.world(2); X.refuse(a, 9); N.die(W, a); W.run(75); eq(own(a).sent, nil); X.refuse(a, nil)
  W.run(1300); eq(victims(b), 1); ok(own(a).sent)
end)

test("rounds: 60 s after the join, then every 15 minutes give or take 3; the longest unsaid first; budget kept with 200", function()
  local W, X, a, b = N.world(2, { wait = 1 })
  N.fill(a, 200)
  W.run(65); eq(#N.calls(X, a), 0); W.run(60)
  local l = N.calls(X, a, true); ok(#l >= 1 and #l <= 4, "first round " .. #l)
  W.run(4 * 3600)
  l = N.calls(X, a, true)
  ok(N.most(l, 3600) <= a.ns.Realm.C.SEND_PER_HOUR / 2, "hour " .. N.most(l, 3600)); ok(N.most(l, 60) <= 4)
  ok(#l >= 45 and #l <= 80, "sent " .. #l)
  local seen, twice = {}, 0
  for _, x in ipairs(l) do local n = x.text:match("\t([^\t]+)"); if seen[n] then twice = twice + 1 end; seen[n] = true end
  eq(twice, 0, "none twice before all had their turn"); eq(N.count(b, "mutes"), 0)
  local starts = {}
  for i, x in ipairs(l) do if i == 1 or x.at - l[i - 1].at > 300 then starts[#starts + 1] = x.at end end
  for i = 2, #starts do local d = starts[i] - starts[i - 1]; ok(d >= 715 and d <= 1085, "distance " .. d) end
end)

test("what was said a moment ago waits for the next round", function()
  local W, X, a = N.world(1, { wait = 1 })
  N.fill(a, 1)
  for _, l in pairs(a.env.DeathNoteDB.realm.own) do l[1].sent = time() - 100 end
  W.run(300); eq(#X.calls, 0); W.run(900); eq(#X.calls, 1)
end)

test("a new deed goes before the repetitions; a crowd makes the rounds longer and smaller", function()
  local W, X, a = N.world(1, { wait = 1 })
  N.fill(a, 30); W.run(78.5)
  a.ns:Fire("REALM_OWN_DEED", N.deed({ key = "Neu-Zorn", name = "Neu Zorn" })); W.run(120)
  local at; for i, x in ipairs(N.calls(X, a, true)) do if x.text:find("Neu Zorn", 1, true) then at = i end end
  ok(at)
  W, X, a = N.world(1, { wait = 1 }); N.fill(a, 60)
  for m = 1, 240 do
    for i = 1, 240 do N.raw(a, "9", "N" .. string.char(97 + i % 26, 97 + math.floor(i / 26)) .. " Viel") end
    W.run(60)
  end
  ok(#N.calls(X, a, true) <= 2, "in four hours: " .. #N.calls(X, a, true))
end)

test("no own statement of another char, none after switching off", function()
  local W, X, a = N.world(1, { wait = 1 })
  N.fill(a, 5); for _, l in pairs(a.env.DeathNoteDB.realm.own) do l[1].me = "Twink-Wurst" end
  W.run(1200); eq(#X.calls, 0)
  W, X, a = N.world(1); a.ns:Fire("REALM_OWN_DEED", N.deed()); a.ns.Realm.SetJoin(false); W.run(100); eq(#X.calls, 0)
end)

test("a quiet channel is listening, too: the day is noted, so nobody is a newcomer the next evening", function()
  local W, _, a = N.world(1)
  eq(next(a.env.DeathNoteDB.realm.listened), nil); W.run(70)
  ok(a.env.DeathNoteDB.realm.listened[a.ns.Realm.DayOf(time())]); eq(N.state(a), "alone")
end)

M.done("test_kanal200_aussage")
