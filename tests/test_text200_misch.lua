-- 2.0.0 next to 1.10.0 (the real code of v1.10.0 from git; skipped without the repository), everything together:
-- (1) the same evening played by 1.10.0, by 2.0.0 as shipped and by 2.0.0 with Most Wanted on: over the old prefixes go
--     the same kinds of messages, field for field, nothing new; everything new has the prefix RevengeBookNet, and as
--     shipped none of that goes out.
-- (2) a 1.10.0 client that gets every one of those new messages anyway (guild, whisper, channel): no error, no answer, not
--     a trace in his saved data.
-- (3) saved data of 2.0.0 with realm (list, bounty, board), api, probe.net and probe.faces in 1.10.0 and back: no error,
--     the book works, the tables stay as they are.
-- All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_de1100")
local H, M, G, KEY, KEY2 = D.H, D.M, D.G, D.KEY, D.KEY2
local soll, copy = H.erwartet, H.tiefe_kopie
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(H.DIR, "v1.10.0", "Debt.lua")
if not OLD then GitBase.Skip("test_text200_misch", why); GitBase.Clean(); H.fertig(); return end
local NET = "RevengeBookNet"
local OLDFILES = {}
for _, f in ipairs(D.files()) do
  local h = io.open(OLD .. f, "r")
  if h then h:close(); OLDFILES[#OLDFILES + 1] = f end
end
local function alt(W, name, surname, guild, db)
  return W.client(name, surname, guild, { dir = OLD, files = OLDFILES, version = "1.10.0", db = db })
end
-- first path where a and b differ, or nil
local function anders(a, b, path)
  path = path or "db"
  if type(a) ~= "table" or type(b) ~= "table" then
    if a ~= b then return path .. ": " .. tostring(a) .. " / " .. tostring(b) end
    return nil
  end
  for k, v in pairs(a) do local x = anders(v, b[k], path .. "." .. tostring(k)); if x then return x end end
  for k in pairs(b) do if a[k] == nil then return path .. "." .. tostring(k) .. " new" end end
end

-- the measured milliseconds of the probes (initMs, initMaxMs, ...) differ from run to run
local function ohneZeiten(t)
  for k, v in pairs(t) do
    if type(v) == "table" then ohneZeiten(v) elseif type(k) == "string" and k:find("Ms$") then t[k] = nil end
  end
end

local function word(i) return string.char(97 + math.floor(i / 26) % 26, 97 + i % 26) end
local function wanted(c)      -- "Taeter Lamm" becomes most wanted for c
  for i = 1, 10 do
    local ok, no = c.ns.Realm.Hear("V" .. word(i) .. " Opfer", { name = "Taeter Lamm", class = "ROGUE", level = 60, guild = "Nacht",
      t = time() - 60 - (i % 3) * 86400, map = 1434, vl = 40, vg = "Gilde " .. word(i % 5), vk = 9, fe = 0, cr = 0, rp = 0 }, { level = 60 })
    if not ok then error("not heard: " .. tostring(no)) end
  end
end
-- one evening of Anton; Berta (1.10.0, same guild) and Dora (his version, no guild) are there, too
local function abend(neu, on)
  math.randomseed(200)
  local W = D.welt()
  local X = M.NewChannels(W)
  local function client(name, surname, guild)
    local c = neu and W.client(name, surname, guild) or alt(W, name, surname, guild)
    X.attach(c)
    return c
  end
  local a, b, d = client("Anton", "Wurst", G), alt(W, "Berta", "Senf", G), client("Dora", "Kraut")
  a.login(); b.login(); d.login()
  if on then for _, c in ipairs({ a, d }) do c.ns.Realm.SetBeta(true); c.ns.Realm.SetJoin(true) end end
  W.run(90)
  if on then
    wanted(a); wanted(d)
    local ok, no = d.ns.RealmBounty.Post(KEY, 40); if not ok then error("post: " .. tostring(no)) end
    ok, no = a.ns.RealmBounty.Post(KEY, 20); if not ok then error("post: " .. tostring(no)) end
    W.run(120)
  end
  b.ns.Guild.SetBounty(KEY, 50); a.ns.Guild.SetBounty(KEY2, 30); W.run(10)
  M.AddEnemy("target", { name = "Rabe", surname = "Schwarz", guid = D.K.GUID2, level = 60, guild = "Nacht", faction = "Alliance" })
  a.fire("PLAYER_TARGET_CHANGED")
  M.recap = { id = 7, events = { { sourceGUID = D.K.GUID2, sourceName = "Rabe Schwarz", amount = 100, overkill = 5, timestamp = time() } } }
  a.fire("PLAYER_DEAD"); W.run(20)                      -- a death by a player, read from the game
  M.units.target, M.recap = nil, nil
  D.K.toetet(a); W.run(20)                              -- the revenge, with a claim on Berta's bounty
  D.K.toetet(b, D.K.GUID2); W.run(20)                   -- Berta takes Anton's bounty
  for _, c in ipairs(D.claims(a)) do a.ns.Claim.Pay(c, "hand") end
  W.run(1100)
  return W, X, a, b, d
end
-- kinds over the old prefixes sent by c: "prefix kind/number of fields" -> true; and how many with the new prefix
local function arten(W, c)
  local kinds, new, list = {}, 0, {}
  for _, m in ipairs(W.sent) do
    if m.sender == c then
      if m.prefix == NET then new = new + 1
      else
        local f = {}
        for x in (m.text .. "\t"):gmatch("([^\t]*)\t") do f[#f + 1] = x end
        kinds[m.prefix .. " " .. f[1] .. " " .. tostring(f[2]) .. "/" .. #f] = true
      end
    end
  end
  for k in pairs(kinds) do list[#list + 1] = k end
  table.sort(list)
  return table.concat(list, ", "), new
end

local NEU                       -- every message with the new prefix, for (2)
H.lauf("(1) der alte Weg bleibt der alte", function()
  local W0, _, a0 = abend(false)
  local alte = arten(W0, a0)
  soll("Vorbedingung: Tod, Rache, Kopfgeld und Quittung gingen hinaus", alte:find(" K/") and alte:find(" V/") and alte:find(" B/") and alte:find(" P/"), alte)
  soll("Vorbedingung: 1.10.0 ohne Fehler", #M.errors == 0, M.errors[1])
  local W1, X1, a1 = abend(true, false)
  local aus, n1 = arten(W1, a1)
  soll("wie ausgeliefert: dieselben Arten mit denselben Feldern", aus == alte, aus .. "  ||  " .. alte)
  soll("wie ausgeliefert: nichts Neues, kein Kanal", n1 == 0 and #X1.sent == 0 and next(X1.rooms) == nil, n1)
  soll("wie ausgeliefert: keine Tabelle", a1.env.DeathNoteDB.realm == nil and #M.errors == 0, M.errors[1])
  local W2, X2, a2, _, d2 = abend(true, true)
  local an = arten(W2, a2)
  soll("Most Wanted an: ueber die alten Praefixe weiter nur das Alte", an == alte, an .. "  ||  " .. alte)
  NEU = {}
  local kinds = {}
  local function nimm(m)
    if m.prefix == NET then NEU[#NEU + 1] = m; local k = m.text:match("^%d(%a)"); if k then kinds[k] = true end end
  end
  for _, m in ipairs(W2.sent) do nimm(m) end
  for _, m in ipairs(X2.sent) do nimm(m); soll("auf dem Kanal nur das neue Praefix", m.prefix == NET, m.prefix) end
  soll("Vorbedingung: Tod, Kopfgeld, Anspruch, Quittung und Rache gingen neu hinaus", kinds.D and kinds.B and kinds.C and kinds.Q and kinds.A,
    (function() local t = {}; for k in pairs(kinds) do t[#t + 1] = k end; table.sort(t); return table.concat(t) end)())
  soll("der Schuetze steht bei Dora", #d2.ns.RealmBounty.Claims() == 1 and #M.errors == 0, M.errors[1])
end)

H.lauf("(2) 1.10.0 verwirft das Neue still", function()
  local function berta(mit)
    local W = D.welt()
    local b = alt(W, "Berta", "Senf", G)
    b.login(); W.run(90)
    H.tod(b, "Taeter", "Lamm"); W.run(30)
    local n0, chat0 = #W.sent, #M.chat
    if mit then
      for _, m in ipairs(NEU) do
        for _, way in ipairs({ "CHANNEL", "WHISPER", "GUILD" }) do
          b.fire("CHAT_MSG_ADDON", NET, m.text, way, "Anton Wurst-Forever", "", 0, 5, "RevengeBookWanted1", 0)
        end
      end
    end
    W.run(120)
    local sent = {}
    for i = n0 + 1, #W.sent do sent[#sent + 1] = W.sent[i].prefix end
    b.fire("PLAYER_LOGOUT")
    return copy(b.env.DeathNoteDB), sent, #M.chat - chat0
  end
  soll("Vorbedingung: es gibt neue Nachrichten", #NEU >= 5, #NEU)
  local ohne, s0, c0 = berta(false)
  soll("Vorbedingung: ohne Fehler", #M.errors == 0, M.errors[1])
  local mit, s1, c1 = berta(true)
  soll("kein Fehler", #M.errors == 0, M.errors[1])
  soll("keine Antwort, keine Chatzeile", #s0 == #s1 and c0 == c1, #s1 .. " " .. c1)
  ohne.guild.book, mit.guild.book = nil, nil            -- a random id per installation
  ohneZeiten(ohne); ohneZeiten(mit)
  soll("keine Spur in den Daten", anders(ohne, mit) == nil, anders(ohne, mit))
end)

H.lauf("(3) Daten der 2.0.0 in 1.10.0 und zurueck", function()
  local W, _, a = abend(true, true)
  -- the two probes of the testers: what their Sanitize lets through, and the counts of the pictures
  a.env.DeathNoteDB.probe = a.env.DeathNoteDB.probe or {}
  a.env.DeathNoteDB.probe.net = { v = 1, days = { [os.date("%Y-%m-%d", time())] = { s1 = { res = "go", at = time(), why = "answer" } } } }
  a.env.DeathNoteDB.probe.faces = { t = time(), sheet = "id", atlas = 20, guid = { { who = "stranger", first = { race = "nil" } } }, races = { Orc2 = false } }
  -- a guildmate's revenge for the memory of the interface
  a.env.DeathNoteDB.avenged = {}
  a.ns:Fire("AVENGED_HEARD", KEY2, "Berta Senf", time() - 5, "guild")
  a.fire("PLAYER_LOGOUT")
  local db = copy(a.env.DeathNoteDB)
  soll("Vorbedingung: alles da", db.realm and next(db.realm.killers) and next(db.realm.own) and db.realm.bounty and next(db.realm.bounty.own)
    and db.realm.honor and db.api and #db.api.log > 0 and db.probe.net and db.probe.faces)
  soll("Datenversion wie 1.10.0", db.version == 5, db.version)

  local W1 = D.welt()
  local o = alt(W1, "Anton", "Wurst", G, copy(db))
  o.login(); W1.run(90)
  soll("1.10.0 kennt keinen neuen Teil", o.ns.Realm == nil and o.ns.PublicAPI == nil)
  soll("1.10.0: das Buch ist da", o.ns.Store.Get(KEY2) ~= nil and #D.claims(o) == #D.claims(a))
  H.tod(o, "Neuer", "Feind"); D.K.toetet(o); o.ns.Guild.SetBounty(KEY2, 60); W1.run(120)
  o.ns.HandleSlash("friends"); o.ns.HandleSlash("help")
  o.fire("PLAYER_LOGOUT")
  soll("1.10.0: kein Fehler", #M.errors == 0, M.errors[1])
  local back = copy(o.env.DeathNoteDB)
  for _, k in ipairs({ "realm", "api" }) do soll("1.10.0 laesst " .. k .. " stehen", anders(db[k], back[k]) == nil, anders(db[k], back[k])) end
  for _, k in ipairs({ "net", "faces" }) do
    soll("1.10.0 laesst probe." .. k .. " stehen", anders(db.probe[k], (back.probe or {})[k]) == nil, anders(db.probe[k], (back.probe or {})[k]))
  end

  local W2 = D.welt()
  local X2 = M.NewChannels(W2)
  local n = W2.client("Anton", "Wurst", G, { db = back }); X2.attach(n)
  n.login(); W2.run(90)
  soll("wieder oben: kein Fehler, macht noch mit", #M.errors == 0 and n.ns.Realm.Enabled(), M.errors[1])
  soll("die Liste steht", n.ns.Realm.Tier(KEY) == 2 and #n.ns.Realm.List() == 1)
  soll("das eigene Kopfgeld und der Verdienst stehen", #n.ns.RealmBounty.OwnList() == #a.ns.RealmBounty.OwnList() and #n.ns.RealmBounty.Earned() == 1)
  soll("die Schnittstelle erinnert sich", #n.env.RevengeBookAPI.GetAvengers() == #a.env.RevengeBookAPI.GetAvengers() and #n.env.RevengeBookAPI.GetAvengers() > 0)
  soll("was in 1.10.0 dazukam, ist da", n.ns.Store.Get("Neuer-Feind") ~= nil)
  soll("die Messwerte stehen", n.env.DeathNoteDB.probe.net.days and n.env.DeathNoteDB.probe.faces.atlas == 20)
end)
GitBase.Clean()
H.fertig()
