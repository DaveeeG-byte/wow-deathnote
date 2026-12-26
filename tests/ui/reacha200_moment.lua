-- 2.0.0 reach avengers: the notice of my own confirmed catch: photo, the stroke of the cover, the stamp, in this order and
-- under two seconds; once; never in combat (it waits), never in an instance, never for somebody else's or an old catch;
-- off with the switch "report hit list news"; the next notice carries no photo.  luajit tests/ui/reacha200_moment.lua .
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reacha200.lua")
local check = B.check
for _, theme in ipairs(B.THEMES) do
  local W = B.world(theme, theme == "harbor" and "ruRU" or "deDE")
  local ns, L = W.ns, W.L
  local T = theme .. ": "
  local function N() return W.frame("DeathNoteBanner") end
  local function up() local b = N(); return b ~= nil and b:IsShown() and b.name._text or nil end
  local function gone() W.settle(); W.tick(1); W.settle(); return up() == nil end
  W.wanted(6); W.pass(); gone()
  local function X(i) return "W" .. B.Q.word(i) .. " Gesucht" end
  local combat = false
  local function fight(v)
    combat = v
    _G.InCombatLockdown = function() return combat end
    rawset(W.G, "InCombatLockdown", _G.InCombatLockdown)
    W.combat(v)
  end

  W.catch(W.ME, X(1), { w = 0 })
  check(T .. "nobody confirmed it: nothing", up() == nil, up())
  W.catch("Anna Berg", X(1), {})
  check(T .. "somebody else's catch: nothing", up() == nil, up())
  W.catch(W.ME, X(2), {})
  local b = N()
  check(T .. "mine: his name, the board over it, the stamp", up() == X(2) and b.kicker._text == ns.Extras.Spaced(L.AV_BOARD) and b.line._text == L.AV_BANNER_LINE
    and b.stampText:IsShown() and b.stampText._text == L.STAMP_CATCH, tostring(up()) .. " / " .. tostring(b.kicker._text))
  local f = b.dnCatch
  check(T .. "his photo with the stroke of the cover", f and f:IsVisible() and f.face.stage == "class" and f.strike._tex == ns.Look.MEDIA .. theme .. "_strike.tga"
    and B.Q.H.same(f.strike._vc, ns.Look.TINT.strike), f and f.face.stage)
  local fl, fb, fr, ft = W.rect(f)
  local nl = W.rect(b.name)
  local sl = W.rect(b.stamp)
  check(T .. "photo, name and stamp side by side", fr <= nl + 0.5 and fr < sl, ("%.0f %.0f %.0f"):format(fr, nl, sl))
  local st = W.hu.STROKE
  check(T .. "the stroke is drawn before the stamp falls (0.6 s)", f.anim:IsPlaying() and b.stampAnim:IsPlaying() and st[1] > 0.2 and st[1] + st[2] < 0.6)
  B.clean(W, T .. "nothing over anything", W.G.UIParent)
  -- a click leads to my sheet
  b._scripts.OnMouseUp(b, "LeftButton"); W.tick(); W.settle()
  check(T .. "a click opens the board with my sheet", W.ru.view == "avengers" and W.hu.shown == ns.RealmHonor.Mine("week").key and W.ru.hosts.avengers.right:IsVisible())
  W.esc(); gone()
  -- another confirmation of the same catch: not again
  local t = ns.RealmHonor.Catches(W.ME)[1].t
  W.H.Hear("W", "Zeuge Zweiter", { name = X(2), by = W.ME, t = t, map = 1434 }, { level = 60 }); W.tick()
  check(T .. "once per catch", up() == nil, up())

  -- in combat it waits
  fight(true)
  W.catch(W.ME, X(3), {}); W.tick(2)
  check(T .. "in combat: nothing on the screen", up() == nil, up())
  fight(false); W.tick(1)
  check(T .. "after the fight it comes", up() == X(3) and N().dnCatch:IsVisible(), up())
  -- the next notice of another kind carries no photo
  W.settle(); gone()
  ns.Extras.Notice("Rang", "Duellant", "Zeile", "promoted"); W.tick()
  check(T .. "another notice: no photo on it", up() == "Duellant" and not N().dnCatch:IsShown(), up())
  gone()
  -- off, in an instance, long ago
  ns.Store.Setting("guild.announceHunt", false)
  W.catch(W.ME, X(4), {}); W.tick()
  check(T .. "switched off in the House Rules: nothing", up() == nil, up())
  ns.Store.Setting("guild.announceHunt", true)
  local open = ns.Util.IsOpenWorld
  ns.Util.IsOpenWorld = function() return false end
  W.catch(W.ME, X(5), {}); W.tick()
  check(T .. "in an instance: nothing", up() == nil, up())
  ns.Util.IsOpenWorld = open
  local t6 = W.catch(W.ME, X(6), { w = 0 })
  W.tick(3600)
  W.H.Hear("W", "Zeuge Spaet", { name = X(6), by = W.ME, t = t6, map = 1434 }, { level = 60 }); W.tick()
  -- (a letter with the gold takes an hour: the moment belongs to the confirmation, not to the kill)
  check(T .. "confirmed an hour later: it pops up then", up() ~= nil and ns.RealmHonor.Mine("week").open == 1, up())
  W.sound(T .. "no error")
end
B.done("reacha200 moment")
