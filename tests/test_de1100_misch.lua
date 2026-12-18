-- 1.10.0 debts next to 1.9.0 (the real code of v1.9.0 from git; skipped without the repository) and the state before a
-- restart (new code in the old files, Debt.lua missing): 1.9.0 drops P as an unknown kind and keeps its data; a 1.9.0
-- poster still pays a 1.10.0 shooter (receipt Q, no way named); the book of 1.10.0 loaded by 1.9.0 and back loses
-- nothing. All names are made up.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local D = require("_de1100")
local H, M, G, KEY = D.H, D.M, D.G, D.KEY
local GitBase = dofile(H.DIR .. "/tests/git_base.lua")

local OLD, why = GitBase.Archive(H.DIR, "v1.9.0")
local OLDFILES = {}
if OLD then
  for _, f in ipairs(M.FILES) do
    local fh = io.open(OLD .. f, "r")
    if fh then fh:close(); OLDFILES[#OLDFILES + 1] = f end
  end
end
local function alt(W, name, surname, opts)
  opts = opts or {}
  opts.dir, opts.files, opts.version = OLD, OLDFILES, "1.9.0"
  return W.client(name, surname, G, opts)
end

if OLD then
  H.lauf("(1) Schuetze 1.9.0, Ausrufer 1.10.0: P still verworfen, Q bucht bezahlt", function()
    local W = D.welt()
    local a = alt(W, "Anton", "Wurst")
    local b = W.client("Berta", "Senf", G)
    local c = alt(W, "Cora", "Klee")
    a.login(); b.login(); c.login(); W.run(90)
    b.ns.Guild.SetBounty(KEY, 50); W.run(10)
    D.K.toetet(a); W.run(10)
    local cl = D.claims(b)[1]
    H.erwartet("Vorbedingung: Anspruch", cl and cl.state == "open")
    local d0 = D.drops(a)
    b.ns.Claim.Pay(cl, "mail"); W.run(10)
    H.erwartet("P ging hinaus", #D.msgs(W, "P", b) == 1)
    H.erwartet("1.9.0: P als 'type' verworfen", D.drops(a) > d0 and a.ns.Guild.Bridge.gctx.stats.lastReason == "type", a.ns.Guild.Bridge.gctx.stats.lastReason)
    H.erwartet("1.9.0: bezahlt ueber Q", (D.earned(a)[1] or {}).state == "paid")
    H.erwartet("1.9.0 Dritter: nichts gespeichert, kein Fehler", c.env.DeathNoteDB.debts == nil and #M.errors == 0, M.errors[1])
  end)

  H.lauf("(2) Ausrufer 1.9.0, Schuetze 1.10.0: bezahlt ohne Weg, kein P", function()
    local W = D.welt()
    local a = W.client("Anton", "Wurst", G)
    local b = alt(W, "Berta", "Senf")
    a.login(); b.login(); W.run(90)
    b.ns.Guild.SetBounty(KEY, 50); W.run(10)
    D.K.toetet(a); W.run(10)
    local cl = D.claims(b)[1]
    b.ns.Feud.SetClaim(cl, "paid"); W.run(10)
    local x = D.earned(a)[1] or {}
    H.erwartet("1.10.0 Schuetze: bezahlt, kein Weg, Zeit gesetzt", x.state == "paid" and x.how == nil and type(x.pa) == "number")
    H.erwartet("kein P", #D.msgs(W, "P") == 0)
    H.erwartet("keine Fehler", #M.errors == 0, M.errors[1])
  end)

  H.lauf("(3) Buch der 1.10.0 in 1.9.0 geladen und zurueck: Felder bleiben, kein Fehler", function()
    local W = D.welt()
    local a, b, c = D.drei(W, 50)
    b.ns.Claim.Pay(D.claims(b)[1], "trade"); W.run(10)
    local b1 = D.K.weg(W, b, {})
    -- the saved data of 1.10.0 in a 1.9.0 client
    local db = H.tiefe_kopie(b1.env.DeathNoteDB)
    local W2 = D.welt()
    local old = alt(W2, "Berta", "Senf", { db = db })
    old.login(); W2.run(30)
    old.fire("PLAYER_LOGOUT")
    local back = H.tiefe_kopie(old.env.DeathNoteDB)
    H.erwartet("1.9.0: kein Fehler", #M.errors == 0, M.errors[1])
    local W3 = D.welt()
    local nb = W3.client("Berta", "Senf", G, { db = back })
    nb.login(); W3.run(10)
    local cl = D.claims(nb)[1] or {}
    H.erwartet("zurueck in 1.10.0: bezahlt, Weg Handel", cl.state == "paid" and cl.how == "trade", cl.how)
    local c1 = D.K.weg(W, c, {})
    local cdb = H.tiefe_kopie(c1.env.DeathNoteDB)
    local oc = alt(W2, "Cora", "Klee", { db = cdb })
    oc.login(); W2.run(10); oc.fire("PLAYER_LOGOUT")
    H.erwartet("Quittungen ueberleben 1.9.0", oc.env.DeathNoteDB.debts and #oc.env.DeathNoteDB.debts.heard == 1
      and #M.errors == 0, M.errors[1])
  end)
else
  io.write("  uebersprungen (Mischbetrieb 1.9.0): " .. tostring(why) .. "\n")
end

H.lauf("(4) Zwischenstand ohne Debt.lua: P still, Bezahlt von Hand wie in 1.9.0", function()
  local W = D.welt()
  local a = W.client("Anton", "Wurst", G, { ohne = true })
  local b = W.client("Berta", "Senf", G, { ohne = true })
  local c = W.client("Cora", "Klee", G)
  a.login(); b.login(); c.login(); W.run(90)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  D.K.toetet(a); W.run(10)
  local cl = D.claims(b)[1]
  H.erwartet("ohne Debt.lua: Pay von Hand geht", b.ns.Debt == nil and b.ns.Claim.Pay(cl, "hand") == true and cl.state == "paid")
  W.run(10)
  H.erwartet("kein P ohne Debt.lua", #D.msgs(W, "P") == 0)
  H.erwartet("Schuetze bezahlt ueber Q", (D.earned(a)[1] or {}).state == "paid")
  local t = cl.t
  H.gilde(a, a.ns.Guild.Proto.EncodePaid(KEY, "Berta Senf", t, "Anton Wurst", 50, "mail"), "Berta Senf-Forever")
  H.erwartet("P ohne Debt.lua: still, kein Fehler", (D.earned(a)[1] or {}).how == nil and #M.errors == 0, M.errors[1])
end)

GitBase.Clean()
H.fertig()
