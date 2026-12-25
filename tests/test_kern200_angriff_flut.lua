-- Most Wanted, core: attacks on memory, time and format (plan 4.6).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local K = require("_kern200")
local M, test, eq, ok, no = K.M, K.test, K.eq, K.ok, K.no
local G = "Grimm-Zorn"

test("invented killers in masses: 6 a day per sender, the store stays capped, real entries stay", function()
  local _, R = K.load(); K.toNoon()
  K.gank("Grimm Zorn", 5, 3, 2)
  K.hear("Ehrlich Opfer", { name = "Echter Zorn" })
  local taken, n = 0, 0
  for s = 1, 10 do for d = 0, 13 do for _ = 1, 20 do
    n = n + 1
    if K.hear(K.victim(900 + s), { name = "K" .. K.word(n) .. " Zorn", t = time() - 50 - d * 86400 }) then taken = taken + 1 end
  end end end
  ok(taken < 10 * 14 * 6 + 40, "taken: " .. taken)   -- (2800 sent; a few more than 840, what made room may come again)
  local ks = _G.DeathNoteDB.realm.killers
  local per = {}
  for _, k in pairs(ks) do for vk in pairs(k.victims) do per[vk] = (per[vk] or 0) + 1 end end
  for _, x in pairs(per) do ok(x <= 14 * 6) end
  ok(K.size(ks) <= R.C.MAX_KILLERS); eq(R.Tier(G), 1); ok(ks["Echter-Zorn"], "one honest voice is not pushed out by ten loud ones")
end)

test("loud senders lose their own inventions first: an older single deed of an honest victim stays", function()
  K.load(); K.toNoon()
  K.hear("Ehrlich Opfer", { name = "Echter Zorn", t = time() - 9000 })
  for s = 1, 120 do for i = 1, 6 do K.hear(K.victim(s), { name = "K" .. K.word(s * 10 + i) .. " Zorn", t = time() - 60 }) end end
  ok(_G.DeathNoteDB.realm.killers["Echter-Zorn"])
end)

test("an old message again and again: once, and after 14 days not at all", function()
  local _, R = K.load()
  local t = time() - 60
  ok((K.hear("Aa Bb", { t = t })))
  for _ = 1, 50 do no((K.hear("Aa Bb", { t = t }))) end
  M.Advance(14 * 86400)
  local h, why = K.hear("Aa Bb", { t = t }); no(h); eq(why, "old"); eq(R.Counters().known, 50)
end)

test("the clock of the sender: ahead or far back is dropped", function()
  K.load()
  for _, dt in ipairs({ 3600, 86400, 1e9, -14 * 86400, -1e9 }) do no((K.hear("Aa Bb", { t = time() + dt }))) end
end)

test("OPEN for a newcomer only (others: test_nachzug200_tage): deeds dated back count for their day, 5 heads in one evening make 2 days", function()
  local _, R = K.load(); K.toNoon()
  local t = time()
  K.gank("Grimm Zorn", 5, 3, 2); eq(R.Tier(G), 1)
  M.Advance(60); eq(R.Tier(G, t - 60), 0, "but never for the past: a kill before stays without a claim")
end)

test("my own clock: the server's time counts where the client has it", function()
  local _, R = K.load()
  local real = time()
  rawset(_G, "GetServerTime", function() return real + 5 end)
  M.epoch = M.epoch + 30 * 86400      -- the PC runs a month ahead
  local good, err = pcall(function()
    ok((K.hear("Aa Bb", { t = real }))); K.die()
    local d = M.Fired("REALM_OWN_DEED")[1][2]
    ok(math.abs(d.t - real) < 20, "own statement in the server's time")
  end)
  rawset(_G, "GetServerTime", nil)
  ok(good, err)
end)

test("huge and broken fields: dropped, kept nowhere, after five the sender is muted", function()
  local _, R = K.load()
  local bad = { name = { ("A"):rep(5000) .. " B", "", "A", "A B C", "A\0 B", "A \255\254", 5, {} },
    guild = { ("x"):rep(97), "a|cffff0000b", "http://x.y", "a\nb", 5, false }, vg = { ("x"):rep(97), "a|b", {}, " a", "a  b" },
    class = { "TROTTEL", "rogue" }, guid = { "x", ("Player-1-"):rep(50), 5 },
    level = { -1, 101, 1.5, 0 / 0, 1 / 0, "60" }, vl = { 0, -1, 101, 0 / 0 }, t = { 0 / 0, 1 / 0, -1, 1.5, "x", {} }, map = { -1, 1e9, "x" },
    vk = { -1, 100, 0.5 }, fe = { 2, "1", true }, cr = { 3, -1 } }
  local i = 0
  for f, list in pairs(bad) do for _, v in ipairs(list) do
    i = i + 1
    no((K.hear("S" .. K.word(i) .. " Bb", { [f] = v })), f .. " " .. tostring(v):sub(1, 20))
  end end
  eq(next(_G.DeathNoteDB.realm.killers), nil); eq(#M.errors, 0)
  for _ = 1, 5 do K.hear("Aa Bb", { fe = 9 }) end
  eq(R.Muted("Aa Bb"), "broken"); no((K.hear("Aa Bb")))
end)

test("a random run: no error, the caps hold", function()
  local _, R = K.load(); K.toNoon()
  math.randomseed(200)
  local r = math.random
  for _ = 1, 20000 do
    local o = { name = "K" .. K.word(r(1, 700)) .. " Zorn", vg = r(3) == 1 and "" or "Gilde " .. K.word(r(1, 9)), t = time() - r(-700, 15 * 86400),
      vl = r(1, 60), level = r(0, 70), vk = r(0, 99), fe = r(0, 1), cr = r(0, 2), map = r(0, 2000) }
    K.hear(K.victim(r(1, 900)), o)
    if r(400) == 1 then M.Advance(r(1, 40000)) end
    if r(300) == 1 then R.List() end
    if r(4000) == 1 then R.Init(_G.DeathNoteDB, true) end
  end
  local d = _G.DeathNoteDB.realm
  ok(K.size(d.killers) <= 500 and K.size(d.tiers) <= R.C.MAX_TIERS)
  for key, k in pairs(d.killers) do
    ok(K.size(k.victims) <= 20 and K.size(k.days) <= 16)
    for _, v in pairs(k.victims) do ok(#v >= 3 and #v <= 15); for i = 4, #v, 3 do ok(v[i] >= v[i - 3]) end end
  end
  for _, x in ipairs(R.List()) do ok(x.victims >= 5 and x.guilds >= 3 and x.days >= 2) end
end)

M.done("test_kern200_angriff_flut")
