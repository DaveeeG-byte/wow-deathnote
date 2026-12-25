-- Most Wanted, board of the avengers: the switch, the saved table (repair, 1.10.0 and back), secret values, a full board.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local N = require("_net200_ehre")
local M, test, eq, ok, no, G = N.M, N.test, N.eq, N.ok, N.no, N.G
local HERE = (arg[0]:match("^(.*)/") or ".")
local GitBase = dofile(HERE .. "/git_base.lua")
local ROOT = (arg[0]:match("^(.*)/tests/") or ".")

local function copy(v)
  if type(v) ~= "table" then return v end
  local o = {}
  for k, x in pairs(v) do o[k] = copy(x) end
  return o
end
local function same(a, b, path)
  path = path or "honor"
  if type(a) ~= "table" or type(b) ~= "table" then eq(a, b, path); return end
  for k, v in pairs(a) do same(v, b[k], path .. "." .. tostring(k)) end
  for k in pairs(b) do ok(a[k] ~= nil, path .. "." .. tostring(k)) end
end

local W, c
local A, B = "Anton Wurst", "Berta Senf"
local function filled()
  W = N.world(); c = W.join("Cora", "Klee"); N.toNoon(c); W.wanted("Grimm Zorn"); M.Advance(3600)
  c.ns:Fire("OWN_KILL", G, { t = time() - 60, name = "Grimm Zorn", f = "", mapID = 1 })
  ok((N.A(c, A))); ok((N.W(c, B, A))); ok((N.W(c, B, "Dora Dill"))); ok((N.W(c, B, c.full)))
  ok((c.H.Hear("T", A, { to = c.full, name = "Grimm Zorn", t = time() - 60 }, { level = 60 }))); ok(c.H.Thank(A, G, time() - 60)); W.tell(true)
  return c.env.DeathNoteDB
end

test("off as shipped: the file hears only READY and REALM_STATE; nothing registered, no table, nothing said", function()
  W = N.world(); c = W.join("Cora", "Klee", { off = true })
  c.ns:Fire("OWN_KILL", G, { t = time(), name = "Grimm Zorn", f = "", mapID = 1 }); c.ns:Fire("GROUP_KILL", {}, "x", "party1", time())
  c.ns:Fire("REALM_CLAIM_SETTLED", {})
  no((N.A(c, A))); eq(#c.H.List(), 0); eq(c.H.Mine(), nil); eq(#c.H.Catches(A), 0); eq(#c.H.Witnesses(G, A, time()), 0); eq(c.H.FirstOfWeek(), nil)
  eq(#c.H.OwnStatements(), 0); eq(#c.H.Thanks(), 0); no((c.H.Thank(A, G, time()))); eq(next(c.H.Counters()), nil)
  eq(next(c.net.kinds), nil); eq(c.env.DeathNoteDB.realm, nil); eq(#W.said, 0)
  local reg = {}
  local fake = setmetatable({ On = function(_, ev) reg[#reg + 1] = ev end, RegisterEvent = function(_, ev) reg[#reg + 1] = ev end }, { __index = c.ns })
  assert(loadfile(M.ADDON_DIR .. "RealmHonor.lua"))("DeathNote", fake); eq(table.concat(reg, " "), "READY REALM_STATE")
  -- asked but not answered: still nothing; the kinds and handlers come once
  c.R.SetBeta(true); eq(next(c.net.kinds), nil); eq(c.env.DeathNoteDB.realm.honor, nil)
  c.R.SetJoin(false); eq(next(c.net.kinds), nil)
  c.R.SetJoin(true); c.R.SetJoin(false); c.R.SetJoin(true); M.Advance(1)
  local k = {}; for x in pairs(c.net.kinds) do if not ("BbCQRN"):find(x, 1, true) then k[#k + 1] = x end end; table.sort(k); eq(table.concat(k), "ATW")
  eq(c.net.kinds.T.whisper, true); eq(c.net.kinds.A.whisper, false); ok(c.net.kinds.A.perMinute >= 1 and c.net.kinds.T.perHour >= 1)
end)

test("switched off in between: silent; on again: the board is there", function()
  filled(); eq(#c.H.List(), 2); c.R.SetJoin(false); eq(#c.H.List(), 0); no((N.A(c, "Dora Dill")))
  local said = #W.said; c.ns:Fire("OWN_KILL", G, { t = time(), name = "Grimm Zorn", f = "", mapID = 1 }); eq(#W.said, said)
  c.R.SetJoin(true); M.Advance(1); eq(#c.H.List(), 2)
end)

test("without the channel's file: own kills are kept, nothing breaks", function()
  W = N.world(); c = W.join("Cora", "Klee", { off = true }); c.ns.RealmNet = nil
  c.R.SetBeta(true); c.R.SetJoin(true); M.Advance(1); N.toNoon(c); W.wanted("Grimm Zorn"); M.Advance(3600)
  c.ns:Fire("OWN_KILL", G, { t = time() - 60, name = "Grimm Zorn", f = "", mapID = 1 }); eq(c.H.Mine().open, 1)
  ok((N.A(c, A))); ok((N.W(c, B, A))); local h, why = c.H.Thank(A, G, time() - 60); no(h); eq(why, "off"); eq(#M.errors, 0)
end)

test("a sound table comes through the start unchanged", function()
  local d = filled(); local before = copy(d.realm.honor); c.H.Init(d, true); same(before, d.realm.honor); eq(#c.H.List(), 2); eq(#c.H.Thanks("said"), 1)
end)

test("broken data: every node replaced by rubbish, one after the other; never an error, the rest works", function()
  local d = filled(); local clean = copy(d.realm.honor)
  local rubbish = { 5, "x", false, {}, -1, 0 / 0, 1e300, { 1, 2 } }
  local paths = { {} }
  local function walk(t, p) for k, v in pairs(t) do local q = copy(p); q[#q + 1] = k; paths[#paths + 1] = q; if type(v) == "table" then walk(v, q) end end end
  walk(clean, {})
  for _, p in ipairs(paths) do
    for _, x in ipairs(rubbish) do
      d.realm.honor = copy(clean)
      local t = d.realm
      local last = "honor"
      for _, k in ipairs(p) do t = t[last]; last = k end
      t[last] = copy(x)
      local good, err = pcall(function()
        c.H.Init(d, true); c.H.List("week"); c.H.List("all"); c.H.Mine(); c.H.Catches(A); c.H.Catches(c.key); c.H.Thanks(); c.H.OwnStatements()
        c.H.Witnesses(G, "Dora Dill", time()); N.A(c, "Dora Dill"); N.W(c, "Emil Ente", A)
      end)
      ok(good, table.concat({ tostring(p[1]), tostring(p[2]), tostring(p[3]), tostring(p[4]), tostring(p[5]) }, ".") .. " = " .. tostring(x) .. ": " .. tostring(err))
    end
  end
  ok(#paths > 50, #paths); eq(#M.errors, 0)
end)

test("secret values in the events: no error, nothing said, nothing kept", function()
  filled(); local said = #W.said
  local s, sn, st = M.Secret("x"), M.Secret("n", "number"), M.SecretTable()
  for _, f in ipairs({ "t", "name", "f", "mapID" }) do
    local row = { t = time() + 200, name = "Grimm Zorn", f = "", mapID = 1 }; row[f] = f == "t" and sn or s
    c.ns:Fire("OWN_KILL", G, row)
  end
  c.ns:Fire("OWN_KILL", s, { t = time(), name = "Grimm Zorn", f = "" }); c.ns:Fire("OWN_KILL", G, st)
  M.units.party1 = { exists = true, isPlayer = true, name = s, surname = s, guid = "g1", faction = "Horde" }
  local info = { name = "Grimm", surname = "Zorn" }
  c.ns:Fire("GROUP_KILL", info, "g1", "party1", time()); c.ns:Fire("GROUP_KILL", info, s, "party1", time()); c.ns:Fire("GROUP_KILL", info, "g1", s, time())
  M.units.party1.name, M.units.party1.surname = "Anton", "Wurst"
  c.ns:Fire("GROUP_KILL", { name = s, surname = s }, "g1", "party1", time());
  c.ns:Fire("REALM_CLAIM_SETTLED", st); c.ns:Fire("REALM_CLAIM_SETTLED", { key = s, shooter = s, owner = s, t = sn, confirmed = true })
  c.ns:Fire("REALM_CLAIM_SETTLED", { key = G, shooter = A, owner = B, t = time(), confirmed = M.Secret("bool") })
  c.H.Catches(s); c.H.Witnesses(s, s, sn); c.H.Thank(s, s, sn); eq(c.H.Decode.A({ s, s, s, s, s, s }).name, nil); eq(c.net.kinds.A.decode(st), nil)
  -- the map alone may be secret: the kill goes out without a place
  eq(#W.said, said + 1); eq(W.said[#W.said].text:match("^[^\t]+\t%d+\t(%d+)"), "0"); no(M.ContainsSecret(c.env.DeathNoteDB)); eq(M.errors[1], nil)
end)

local old, why = GitBase.Archive(ROOT, "v1.10.0")
if old then
  local FILES = N.M.FILES
  test("1.10.0 loads the data of the new version, leaves the board alone, and back", function()
    local d = copy(filled()); local before = copy(d.realm)
    M.Load({ db = d, dir = old, files = FILES }); eq(M.ns.RealmHonor, nil); M.FireEvent("PLAYER_LOGOUT"); eq(#M.errors, 0)
    same(before, _G.DeathNoteDB.realm, "realm"); local back = copy(_G.DeathNoteDB)
    W = N.world(); M.now = 2e5; c = W.join("Cora", "Klee", { off = true, db = back }); M.Advance(1); ok(c.R.Enabled()); eq(#c.H.List("all"), 2); eq(#M.errors, 0)
  end)
  test("a book of 1.10.0 in the new version: no table appears until he joins", function()
    M.Load({ dir = old, files = FILES }); local d = copy(_G.DeathNoteDB); eq(d.realm, nil)
    W = N.world(); c = W.join("Cora", "Klee", { off = true, db = d }); eq(c.env.DeathNoteDB.realm, nil)
    c.R.SetBeta(true); c.R.SetJoin(true); M.Advance(1); ok(c.env.DeathNoteDB.realm.honor)
  end)
else
  GitBase.Skip("test_ehre200_daten", why)
end
GitBase.Clean()

test("a full board: figures for the report (EHRE_ZAHLEN=1 prints them); generous limits", function()
  filled(); local at, C = time(), c.H.C
  local av = {}
  for i = 1, C.MAX_AVENGERS do
    local l = {}
    for j = 1, C.MAX_CLAIMS do
      l[j] = { k = "Ziel" .. N.word(j % 9) .. "-Boese", t = at - (C.MAX_CLAIMS - j) * 21600 - i, m = 1434, g = 1 + j % 2, w = {}, sv = true }
      for n = 1, C.WITNESSES do l[j].w["Z" .. N.word((i * 7 + n + j) % 300) .. "-Zeuge"] = 1 end
    end
    av["R" .. N.word(i) .. "-Echt"] = { class = "MAGE", tier = 5, path = "e", last = at, c = l }
  end
  collectgarbage(); local m0 = collectgarbage("count")
  local d = c.env.DeathNoteDB; d.realm.honor = copy({ av = av }); collectgarbage(); local mem = collectgarbage("count") - m0
  local function ms(fn) local t = os.clock(); fn(); return (os.clock() - t) * 1000 end
  local whole = copy(d.realm.honor); local start = ms(function() c.H.Init(d, true) end)
  d.realm.honor = whole; c.H.Init(d); eq(#c.H.List("all"), 0, "in pieces: nobody until the last one")
  local longest = 0;
  for i = 1, 20 do local t = M.timers[#M.timers]; if #c.H.List("all") > 0 then ok(i > 5); break end; table.remove(M.timers); longest = math.max(longest, ms(t.fn)) end
  c.H.Init(d, true); local list = ms(function() eq(#c.H.List("all"), C.MAX_ROWS) end)
  local again = ms(function() c.H.List("week") end)
  local hear = ms(function() N.A(c, "Neu Hier") end); local one = ms(function() N.W(c, B, "Neu Hier") end); local list2 = ms(function() c.H.List("all") end)
  if os.getenv("EHRE_ZAHLEN") then
    print(("full: memory %.1f MB, start %.1f ms (longest piece %.1f), first list %.1f ms, list again %.2f ms, A with making room %.2f ms, W %.3f ms, list after it %.2f ms")
      :format(mem / 1024, start, longest, list, again, hear, one, list2))
  end
  ok(start < 2000 and list < 2000)
end)

M.done("test_ehre200_daten")
