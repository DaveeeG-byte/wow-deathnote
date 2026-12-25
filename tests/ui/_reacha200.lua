-- 2.0.0 reach avengers: shared world of the tests reacha200_*.lua: the world of _reach200.lua with the board
-- (RealmHonor.lua, RealmHonorUI.lua) and avengers heard over a stand-in for the channel. Every name is made up.
--   local B = dofile(... .. "/_reacha200.lua")
--   local W = B.world(theme, code)              joined; W.H = ns.RealmHonor, W.hu = ns.RealmHonorUI, W.ME my full name
--   W.board()                                   the book on the view; returns the left area of the view, the sheet
--   W.catch(by, target, { w = witnesses, rank, path, class, map, paid })  a kill now (the clock goes on 200 s before it)
--   W.sent                                      { { kind, tbl, opt }, ... }; W.refuse = reason: nothing goes out
local here = arg[0]:match("^(.*)/") or "."
local Q = dofile(here .. "/_reach200.lua")
local B = { Q = Q, check = Q.check, THEMES = Q.THEMES, LANGS = Q.LANGS, clean = Q.clean, done = Q.done }

function B.world(theme, code)
  local W = Q.world(theme, code, { join = true })
  local ns = W.ns
  W.errs = {}
  ns.ReportError = function(e) W.errs[#W.errs + 1] = tostring(e) end
  W.H, W.hu, W.sent = ns.RealmHonor, ns.RealmHonorUI, {}
  ns.RealmNet = { State = function() return "live" end, Register = function() end, Mute = function() end,
    Send = function(kind, tbl, opt)
      if W.refuse then return false, W.refuse end
      W.sent[#W.sent + 1] = { kind = kind, tbl = tbl, opt = opt }
      return true
    end }
  ns:Fire("REALM_STATE", "live"); W.tick(1)
  W.ME = ns.Util.PlayerFullName()
  function W.key(name) return ns.Util.KeyFor(name:match("^(%S+) (%S+)$")) end
  local n = 0
  function W.catch(by, target, o)
    o = o or {}
    W.tick(200)
    n = n + 1
    local t, own = _G.time(), by == W.ME
    local ok, why = W.H.Hear("A", by, { name = target, t = t, map = o.map or 1434, class = o.class or "HUNTER", rank = o.rank or 0, path = o.path },
      { level = 60, own = own })
    if not ok then error("A not heard: " .. tostring(why), 2) end
    for i = 1, o.w or 1 do
      ok, why = W.H.Hear("W", (o.who or "Zeuge") .. Q.word(n * 5 + i) .. " Dabei", { name = target, by = by, t = t, map = 1434 }, { level = 60 })
      if not ok then error("W not heard: " .. tostring(why), 2) end
    end
    if o.paid then
      ns:Fire("REALM_CLAIM_SETTLED", { key = W.key(target), shooter = by, owner = "Zahl" .. Q.word(n) .. " Meister", t = t, confirmed = true })
    end
    return t
  end
  function W.thanks(from, target, t) return W.H.Hear("T", from, { to = W.ME, name = target, t = t }, { level = 60 }) end
  function W.board()
    W.open()
    if W.ru.view ~= "avengers" then
      for _, b in ipairs(W.ru.area.views) do if b.view == "avengers" then W.click(b) end end
    end
    W.pass()
    local h = W.ru.hosts.avengers
    return h.left, h.right
  end
  function W.lines()
    local out = {}
    for _, r in ipairs(W.ru.hosts.avengers.left.rows) do if r:IsVisible() then out[#out + 1] = r end end
    return out
  end
  function W.catches()
    local out = {}
    for _, r in ipairs(W.ru.hosts.avengers.right.catches) do if r:IsShown() then out[#out + 1] = r end end
    return out
  end
  W.Q_same = Q.H.same
  function W.sound(what)
    local e, first = W.errors()
    B.check(what or "no error", e == 0 and #W.errs == 0, W.errs[1] or first)
  end
  return W
end
return B
