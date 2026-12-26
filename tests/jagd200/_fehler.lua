-- Hunt 200 "fehler": shared head of the proofs tests/jagd200/fehler_*.lua. The real channel (mock world), the real
-- Realm.lua, RealmNet.lua, RealmBounty.lua, RealmHonor.lua, Debt.lua, API.lua. All names are made up.
local here = arg[0]:match("^(.*)/") or "."
package.path = here .. "/?.lua;" .. here .. "/../?.lua;" .. package.path
local N = require("_kanal200")
local FILES, have = {}, {}
for _, f in ipairs(N.FILES) do FILES[#FILES + 1] = f; have[f] = true end
for _, f in ipairs({ "RealmBounty.lua", "RealmHonor.lua", "Debt.lua", "API.lua" }) do if not have[f] then FILES[#FILES + 1] = f end end
N.FILES = FILES
local F = { N = N, M = N.M, test = N.test, eq = N.eq, ok = N.ok, no = N.no, DAY = 86400 }

-- n victims (g guilds, d days) name `name` at client c, straight into the core
function F.wanted(c, name, n, g, d, first)
  for i = 1, n or 10 do
    local good, why = c.ns.Realm.Hear("V" .. string.char(96 + (first or 0) + i) .. " Opfer", { name = name or "Taeter Lamm", class = "ROGUE",
      level = 60, guild = "Nacht", t = time() - 60 - (i % (d or 3)) * F.DAY, map = 1434, vl = 40,
      vg = "Gilde " .. string.char(97 + i % (g or 5)), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 })
    if not good then error(tostring(why), 2) end
  end
end
-- a forged message of `sender` as it would come over the channel (or as a whisper): head and fields as text
function F.forge(c, sender, kind, fields, level, way, to)
  local f = {}
  for i = 1, #fields do f[i] = tostring(fields[i]) end
  local head = "1" .. kind .. tostring(level or 60) .. "H" .. (to and (">" .. to) or "")
  N.raw(c, head .. (#f > 0 and ("\t" .. table.concat(f, "\t")) or ""), sender .. "-Forever", way)
end
function F.world(n, opts)
  opts = opts or {}
  local before = opts.before
  opts.before = function(X, cs)
    for _, x in ipairs(cs) do x.env.GetMoney = function() return 1e9 end end
    if before then before(X, cs) end
  end
  return N.world(n, opts)
end
local function copy(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copy(v) end
  return o
end
F.copy = copy
-- the client logs out: his saved table as it is now; the old object goes silent
function F.logout(c, W)
  local db = copy(c.env.DeathNoteDB)
  -- (nothing goes out any more: a player who logs out does not "stop taking part", which takes his bounties back since
  -- the fix of funktion 02)
  c.env.C_ChatInfo.SendAddonMessage = function() return 7 end
  c.ns.Realm.SetJoin(false); c.online = false
  -- (the world finds a character by its name: the old object must not catch the whispers for the new one)
  if W then c.gone = true end
  return db
end
-- the same character logs in again with the saved table
function F.login(W, X, old, db)
  local c = W.client(old.name, old.surname, old.guild, { fullSender = true, files = N.FILES, db = db })
  c.env.GetMoney = function() return 1e9 end
  X.replace(old, c)
  if old.gone then for i = #W.clients, 1, -1 do if W.clients[i] == old then table.remove(W.clients, i) end end end
  c.login()
  return c
end
return F
