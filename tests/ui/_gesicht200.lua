-- 2.0.0 face: shared world of the tests gesicht200_*.lua (the world of _mv164.lua: every file of the addon in TOC order).
-- H.client(W, o) turns the UI mock into a client with race pictures: o.sheet = true (a path that does not exist gets
-- false from SetTexture, the race sheet true), o.atlas = { [name] = true } (C_Texture.GetAtlasInfo). Names made up.
local here = arg[0]:match("^(.*)/") or "."
local J = dofile(here .. "/_mv164.lua")
local H = { J = J, check = J.check, THEMES = { "notebook", "harbor", "trade", "parchment" } }

local function methodsOf(BM)
  local mt = getmetatable(BM.frames[1])
  for i = 1, 60 do
    local n, v = debug.getupvalue(mt.__index, i)
    if not n then break end
    if n == "methods" then return v end
  end
end
function H.client(W, o)
  o = o or {}
  local m, G, Look = methodsOf(W.BM), W.G, W.ns.Look
  m.dnSetTexture = m.dnSetTexture or m.SetTexture
  function m.SetTexture(self, path)
    self._atlas = nil
    if o.sheet and path == Look.RACE_BOGUS then self._tex = nil; return false end
    if o.lostSheet and path == Look.RACE_SHEET and not H.proving then self._tex = nil; return false end
    return m.dnSetTexture(self, path)
  end
  function m.SetAtlas(self, name) self._atlas, self._tex = name, nil end
  rawset(G, "C_Texture", o.atlas and { GetAtlasInfo = function(n) return o.atlas[n] and { width = 128 } or nil end } or nil)
  H.proving = true
  local p = Look.FaceProof(true)
  H.proving = false
  return p
end
function H.world(theme, code, opt)
  opt = opt or {}
  opt.db = opt.db or { version = 5, settings = { welcomed = true, firstRun = "done", ui = { theme = theme } }, enemies = {}, deaths = {} }
  local W = J.world(code or "deDE", opt)
  function W.kill(name, surname, n, extra)
    local t0 = _G.time()
    for i = 1, n do
      local info = { name = name, surname = surname, class = "ROGUE", level = 40, guid = "Player-93-" .. name .. surname }
      for k, v in pairs(extra or {}) do info[k] = v or nil end
      W.ns.Store.ApplyKill(info, { t = t0 - 3000 * i, zone = "Schlingendorntal" }, true)
    end
    return W.ns.Util.KeyFor(name, surname)
  end
  function W.poster(key)
    if not W.shown("DeathNoteFrame") then W.ns:Fire("TOGGLE_UI"); W.tick(); W.settle() end
    W.ns.UI.ShowEnemy(key); W.tick(); W.settle()
    return select(4, W.ns.UI.Kit.Frames()).enemy
  end
  function W.rowOf(key)
    for _, f in ipairs(W.BM.frames) do
      if f._kind == "Button" and f.rank and f.sub and f.item and f.item.key == key and f:IsVisible() then return f end
    end
  end
  return W
end
function H.same(a, b) return a and b and math.abs(a[1] - b[1]) < 0.002 and math.abs(a[2] - b[2]) < 0.002 and math.abs(a[3] - b[3]) < 0.002 end
-- do two shown things overlap (UIParent units, half a unit of grace)?
function H.over(W, a, b)
  local al, ab, ar, at = W.rect(a)
  local bl, bb, br, bt = W.rect(b)
  if not (al and bl) then return nil end
  return al < br - 0.5 and bl < ar - 0.5 and ab < bt - 0.5 and bb < at - 0.5
end
function H.inside(W, a, b)
  local al, ab, ar, at = W.rect(a)
  local bl, bb, br, bt = W.rect(b)
  return al and bl and al >= bl - 0.5 and ar <= br + 0.5 and ab >= bb - 0.5 and at <= bt + 0.5
end
return H
