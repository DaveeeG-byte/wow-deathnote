-- Hunt 200 funktion 04 (niedrig): as shipped (Realm.GATE off, no beta, the probe window never opened) the book listens
-- to three client events more than 1.10.0: CHAT_MSG_CHANNEL_NOTICE, CHAT_MSG_CHANNEL_NOTICE_USER, CHAT_MSG_SYSTEM
-- (NetProbe.lua registers them while it loads, not when /dn probe net opens). CHAT_MSG_SYSTEM comes often.
-- Needs the tag v1.10.0 in the repository (skipped without).   luajit tests/jagd200/funktion_04_ereignisse_aus.lua
local F = dofile((arg[0]:match("^(.*)/") or ".") .. "/_funktion.lua")
local soll, D, H, KEY, G = F.soll, F.D, F.H, F.KEY, F.G
local GitBase = dofile(F.ROOT .. "/tests/git_base.lua")
local OLD, why = GitBase.Archive(F.ROOT, "v1.10.0", "Debt.lua")
if not OLD then GitBase.Skip("funktion_04_ereignisse_aus", why); GitBase.Clean(); F.fertig(); return end
local OLDFILES = {}
for _, f in ipairs(D.files()) do local h = io.open(OLD .. f, "r"); if h then h:close(); OLDFILES[#OLDFILES + 1] = f end end
local function abend(old)
  local W = F.welt()
  local o = { dir = OLD, files = OLDFILES, version = "1.10.0", guild = G }
  local a = W.neu("Anton", "Wurst", old and o or { guild = G })
  local b = W.neu("Berta", "Senf", o)
  a.login(); b.login(); W.run(90)
  H.tod(a, "Taeter", "Lamm"); W.run(30)
  b.ns.Guild.SetBounty(KEY, 50); W.run(10)
  F.toetet(a); W.run(600)
  local ev = {}
  for _, f in ipairs(a.frames) do for e in pairs(f.events or {}) do ev[e] = true end end
  return ev
end
F.lauf("Ereignisse wie 1.10.0", function()
  local e0, e1 = abend(true), abend(false)
  local neu = {}
  for e in pairs(e1) do if not e0[e] then neu[#neu + 1] = e end end
  table.sort(neu)
  soll("wie ausgeliefert kein Client-Ereignis mehr als 1.10.0", #neu == 0, table.concat(neu, ", "))
end)
GitBase.Clean()
F.fertig()
