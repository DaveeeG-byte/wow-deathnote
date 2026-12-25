-- Hunt 200 "tempo": shared head of the proofs tests/jagd200/tempo_*.lua. Every name is made up.
--   local T = dofile((arg[0]:match("^(.*)/") or ".") .. "/_tempo.lua")
--   T.ROOT            the project folder
--   T.full()          the fullest table DeathNoteDB.realm can hold (every cap of Realm.C reached), and the time it is of:
--                     500 killers x 20 victims x 5 deeds (heard over the real way), 150 avengers x 48 kills x 4 witnesses,
--                     300 bounties heard, 300 posters with 20 words of each kind, 60 claims, 50 records
--   T.word(i)         "aaab", "aaac", ... letters only
--   T.check(name, ok, info), T.done()   red: exit code 1
local T = { pass = 0, fail = 0 }
T.ROOT = (arg[0]:match("^(.*)/tests/jagd200/[^/]*$")) or (arg[0]:find("^tests/jagd200/") and ".") or "../.."
package.path = T.ROOT .. "/tests/?.lua;" .. T.ROOT .. "/tests/ui/?.lua;" .. package.path

function T.word(i)
  local s = ""
  for _ = 1, 4 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end
function T.check(name, ok, info)
  if ok then T.pass = T.pass + 1; print("  ok   " .. name)
  else T.fail = T.fail + 1; print("  ROT  " .. name .. (info and ("   [" .. tostring(info) .. "]") or "")) end
end
function T.done()
  print(("%d ok, %d rot"):format(T.pass, T.fail))
  os.exit(T.fail > 0 and 1 or 0)
end

function T.full()
  package.loaded._kern200, package.loaded.mock_wow = nil, nil
  local K = require("_kern200")
  local M = K.M
  local _, R = K.load()
  K.toNoon()
  local C, word = R.C, K.word
  for i = 1, C.MAX_KILLERS do
    for v = 1, C.MAX_VICTIMS do for d = 0, C.MAX_DEEDS - 1 do
      K.hear(K.victim((i * 20 + v) % 9000), { name = "T" .. word(i) .. " Feind", vg = "Gilde " .. word(v), t = time() - 60 - d * 86400 })
    end end
  end
  local realm = _G.DeathNoteDB.realm
  local at = time()
  local HC, BC = C.HONOR, C.BOUNTY
  local av = {}
  for i = 1, HC.MAX_AVENGERS do
    local l = {}
    for j = 1, HC.MAX_CLAIMS do
      l[j] = { k = "T" .. word(j % 9 + 1) .. "-Feind", t = at - (HC.MAX_CLAIMS - j) * 21600 - i, m = 1434, g = 1 + j % 2, w = {}, sv = true }
      for n = 1, HC.WITNESSES do l[j].w["Z" .. word((i * 7 + n + j) % 300) .. "-Zeuge"] = 1 end
    end
    av["R" .. word(i) .. "-Echt"] = { class = "MAGE", tier = 5, path = "e", last = at, c = l }
  end
  local honor = { av = av, loose = {}, own = {}, got = {}, said = {} }
  for i = 1, HC.MAX_LOOSE do
    honor.loose[i] = { k = "T" .. word(i % 9 + 1) .. "-Feind", s = "L" .. word(i) .. "-Los", p = "Z" .. word(i) .. "-Zeuge", h = 1, t = at - i * 60 }
  end
  for i = 1, HC.MAX_OWN do honor.own[i] = { kind = "A", k = "T" .. word(i % 9 + 1) .. "-Feind", me = "Varorak-Narenmar", t = at - i * 600, m = 1434 } end
  for i = 1, HC.MAX_THANKS do
    honor.got[i] = { p = "D" .. word(i) .. "-Dank", k = "T" .. word(i % 9 + 1) .. "-Feind", me = "Varorak-Narenmar", t = at - i * 600, at = at - i * 600 }
    honor.said[i] = { p = "R" .. word(i) .. "-Echt", k = "T" .. word(i % 9 + 1) .. "-Feind", me = "Varorak-Narenmar", t = at - i * 600, at = at - i * 600 }
  end
  realm.honor = honor
  local b = { own = { ["Varorak Narenmar"] = {} }, ended = {}, claims = {}, earned = {}, heard = {}, morale = {} }
  for i = 1, C.BOUNTY_OPEN_MAX do b.own["Varorak Narenmar"]["T" .. word(i) .. "-Feind"] = { g = 50, t = at - 3600 } end
  for i = 1, BC.ENDED_MAX do b.ended[i] = { key = "T" .. word(i) .. "-Feind", char = "Varorak Narenmar", t = at - 86400 - i, g = 5, e = at - i } end
  for i = 1, BC.CLAIMS_MAX do
    b.claims[i] = { key = "T" .. word(i % 3 + 1) .. "-Feind", by = "S" .. word(i) .. " Schuetze", char = "Varorak Narenmar", t = at - i * 60, g = 50,
      b = at - 3600, state = i <= 10 and "open" or "paid" }
  end
  for i = 1, BC.EARNED_MAX do
    b.earned[i] = { key = "T" .. word(i + 10) .. "-Feind", owner = "P" .. word(i) .. " Zahler", char = "Varorak Narenmar", t = at - i * 60, g = 50,
      b = at - 3600, state = "paid" }
  end
  for i = 1, BC.HEARD_MAX / BC.PER_TARGET do
    local l = {}
    for p = 1, BC.PER_TARGET do
      l["P" .. word(i * 10 + p) .. "-Zahler"] = { by = "P" .. word(i * 10 + p) .. " Zahler", g = 25, t = at - 3600 - p, at = at - 3000, lv = 60,
        was = { { t = at - 9 * 86400, e = at - 8 * 86400 }, { t = at - 12 * 86400, e = at - 11 * 86400 }, { t = at - 15 * 86400, e = at - 14 * 86400 } } }
    end
    b.heard["T" .. word(i) .. "-Feind"] = l
  end
  for i = 1, BC.POSTERS_MAX do
    local m = { by = "P" .. word(i) .. " Zahler", at = at - i, paid = {}, rep = {}, open = {} }
    for s = 1, BC.SHOOTERS_MAX do
      m.paid["S" .. word(i + s) .. "-Schuetze"] = { t = at - s * 600, k = "T" .. word(s) .. "-Feind" }
      m.rep["S" .. word(i + s + 30) .. "-Schuetze"] = { t = at - s * 600, k = "T" .. word(s) .. "-Feind" }
      m.open["S" .. word(i + s + 60) .. "-Schuetze"] = { t = at - s * 600, k = "T" .. word(s) .. "-Feind" }
    end
    b.morale["P" .. word(i) .. "-Zahler"] = m
  end
  realm.bounty = b
  realm.net = nil
  realm.beta, realm.join, realm.v = true, true, 1
  local epoch = M.epoch + M.now
  _G.DeathNoteDB = nil
  return realm, epoch
end

-- the table as the client writes it into the saved file (without its comments), in bytes
function T.text(v)
  local parts = {}
  local function w(x, ind)
    if type(x) == "table" then
      parts[#parts + 1] = "{\n"
      local n = #x
      for k, y in pairs(x) do
        parts[#parts + 1] = ind .. "\t"
        if not (type(k) == "number" and k >= 1 and k <= n and k % 1 == 0) then
          parts[#parts + 1] = type(k) == "number" and ("[" .. k .. "] = ") or (("[%q] = "):format(k))
        end
        w(y, ind .. "\t")
        parts[#parts + 1] = ",\n"
      end
      parts[#parts + 1] = ind .. "}"
    elseif type(x) == "string" then parts[#parts + 1] = ("%q"):format(x)
    else parts[#parts + 1] = tostring(x) end
  end
  w(v, "")
  return #table.concat(parts)
end

-- a logic client (tests/_kern200.lua) that starts with `realm` at `epoch` + 1000 s
function T.logic(realm, epoch)
  package.loaded._kern200, package.loaded.mock_wow = nil, nil
  local K = require("_kern200")
  local M = K.M
  local ns = K.load({ off = true, db = { realm = realm }, before = function() M.epoch = epoch + 1000 - M.now end })
  return ns, M, K
end

-- the book with every drawing file (tests/ui/_reach200.lua), the realm part on, then `realm` put in as the start would
function T.book(realm, epoch)
  arg = { [0] = T.ROOT .. "/tests/ui/x.lua", T.ROOT }
  local Q = dofile(T.ROOT .. "/tests/ui/_reach200.lua")
  local W = Q.world("notebook", "deDE", { join = true })
  local ns, AM = W.ns, W.AM
  if realm then
    AM.epoch = epoch + 1000 - AM.now
    local db = ns.Store.DB()
    for k, v in pairs(realm) do db.realm[k] = v end
    ns.Realm.Init(db, true); ns.RealmHonor.Init(db, true); ns:Fire("REALM_STATE", "alone")
    W.tick(1); W.tick(60); W.settle()
  end
  return W, Q
end

-- counts the calls of t[name] into n[label]
function T.count(n, t, name, label)
  local f = t[name]
  t[name] = function(...) n[label or name] = (n[label or name] or 0) + 1; return f(...) end
  return function() t[name] = f end
end
return T
