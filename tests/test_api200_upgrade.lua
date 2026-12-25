-- 1.11.0 api: books of older versions go up to 1.11.0 (the author's book of 1.0.1 from the fixtures, a book written by the
-- real code of v1.10.0), down to 1.10.0 and up again: nothing of the book changes, the interface's memory survives the
-- way back, and an event stays one event. Names made up (the fixture is loaded, never quoted).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_api200")
local H, M, KEY = D.H, D.M, D.KEY
local soll = H.erwartet
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")

-- first path where a and b differ, or nil
local function anders(a, b, path)
  path = path or "db"
  if type(a) ~= "table" or type(b) ~= "table" then
    if a ~= b and not (a ~= a and b ~= b) then return path end
    return nil
  end
  for k, v in pairs(a) do local x = anders(v, b[k], path .. "." .. tostring(k)); if x then return x end end
  for k in pairs(b) do if a[k] == nil then return path .. "." .. tostring(k) end end
  return nil
end
local function ohneApi(db) local c = H.tiefe_kopie(db); c.api = nil; return c end

local OLD, why = GitBase.Archive(H.DIR, "v1.10.0", "Debt.lua")
local OLDFILES = {}
if OLD then
  for _, f in ipairs(D.files()) do
    local h = io.open(OLD .. f, "r")
    if h then h:close(); OLDFILES[#OLDFILES + 1] = f end
  end
end
local function alt(W, db) return W.client("Berta", "Senf", D.G, { db = db, dir = OLD, files = OLDFILES, version = "1.10.0" }) end

H.lauf("(1) das Buch der 1.0.1: hoch, die Schnittstelle legt erst mit dem ersten Ereignis etwas an", function()
  local env = {}
  local f = assert(loadfile(H.DIR .. "/tests/fixtures/sv_1.0.1_autor.lua")); setfenv(f, env); f()
  local W = D.welt()
  local ohne = D.files(); ohne[#ohne] = nil
  local x = W.client("Berta", "Senf", D.G, { db = H.tiefe_kopie(env.DeathNoteDB), files = ohne })
  local b = W.client("Berta", "Senf", D.G, { db = H.tiefe_kopie(env.DeathNoteDB) })
  x.login(); b.login()
  x.env.DeathNoteDB.guild.book = b.env.DeathNoteDB.guild.book      -- a random id per installation
  soll("dasselbe Buch wie ohne API.lua", anders(x.env.DeathNoteDB, b.env.DeathNoteDB) == nil, anders(x.env.DeathNoteDB, b.env.DeathNoteDB))
  soll("nichts angelegt, nichts erfunden", b.env.DeathNoteDB.api == nil and #b.env.RevengeBookAPI.GetAvengers() == 0)
  local w = next(b.ns.Store.All())
  soll("Vorbedingung: das Buch hat Eintraege", w ~= nil)
end)

if OLD then
  H.lauf("(2) 1.10.0 hoch, zurueck, wieder hoch", function()
    local W = D.welt()
    local a = alt(W); a.login()
    soll("Vorbedingung: 1.10.0 kennt keine Schnittstelle", rawget(a.env, "RevengeBookAPI") == nil)
    H.tod(a, "Taeter", "Lamm"); H.tod(a, "Rabe", "Schwarz")
    D.raecht(W, a, KEY, "Anton Wurst"); W.run(200)
    a.fire("PLAYER_LOGOUT")
    local db0 = H.tiefe_kopie(a.env.DeathNoteDB)

    local W2 = D.welt()
    local n = W2.client("Berta", "Senf", D.G, { db = H.tiefe_kopie(db0) }); n.login()
    soll("alte Taten werden nicht nachtraeglich gemeldet", #n.env.RevengeBookAPI.GetAvengers() == 0)
    soll("DB-Version unveraendert", n.env.DeathNoteDB.version == db0.version, n.env.DeathNoteDB.version)
    local got = D.hoert(n)
    local t = D.raecht(W2, n, D.KEY2, "Anton Wurst")
    soll("ein Ereignis", #got == 1, #got)
    n.fire("PLAYER_LOGOUT")
    local db1 = H.tiefe_kopie(n.env.DeathNoteDB)

    local W3 = D.welt()
    local z = alt(W3, H.tiefe_kopie(db1)); z.login()
    soll("1.10.0 laedt es ohne Fehler, die Taten stimmen", #M.errors == 0 and z.ns.Guild.AvengedTotal(KEY) == 1
      and z.ns.Guild.AvengedTotal(D.KEY2) == 1 and z.ns.Store.Get(KEY).kills == 1, M.errors[1])
    soll("1.10.0 liest dasselbe Buch wie ohne unsere Tabelle", (function()
      local W4 = D.welt()
      local y = alt(W4, ohneApi(db1)); y.login()
      return anders(ohneApi(z.env.DeathNoteDB), y.env.DeathNoteDB) end)() == nil)
    z.fire("PLAYER_LOGOUT")
    local db2 = H.tiefe_kopie(z.env.DeathNoteDB)
    soll("das Gedaechtnis ueberlebt 1.10.0", anders(db1.api, db2.api) == nil and #db2.api.log == 1)

    local W5 = D.welt()
    local u = W5.client("Berta", "Senf", D.G, { db = db2 }); u.login()
    got = D.hoert(u)
    u.env.DeathNoteDB.avenged = {}
    D.raecht(W5, u, D.KEY2, "Anton Wurst", t)
    soll("wieder oben: noch da, dieselbe Tat kommt nicht noch einmal", #u.env.RevengeBookAPI.GetAvengers() == 1 and #got == 0, #got)
  end)
else
  io.write("  uebersprungen (1.10.0): " .. tostring(why) .. "\n")
end
GitBase.Clean()
H.fertig()
