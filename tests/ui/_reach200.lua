-- 2.0.0 reach: shared world of the tests reach200_*.lua: the world of _gesicht200.lua with the realm part (Realm.lua,
-- RealmBounty.lua, RealmHonor.lua) and statements of made-up victims. Every name is made up.
--   local Q = dofile(... .. "/_reach200.lua")
--   local W = Q.world(theme, code, { join = true | false | nil, off = true })   off: the switch as shipped
--   W.gank(name, victims, guilds, days, over)   statements against `name`; W.wanted(n), W.most(n): n players of a tier
--   W.open()                                    the book on the tab; W.ru = ns.RealmUI, W.A() the left area
local here = arg[0]:match("^(.*)/") or "."
local H = dofile(here .. "/_gesicht200.lua")
local Q = { H = H, check = H.check, THEMES = H.THEMES, J = H.J }
Q.LANGS = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }

function Q.word(i)
  local s = ""
  for _ = 1, 4 do s = string.char(97 + i % 26) .. s; i = math.floor(i / 26) end
  return s
end

function Q.world(theme, code, o)
  o = o or {}
  -- the logic files stand in M.FILES; the real channel only for o.net (else the tests set ns.RealmNet)
  local drop = not o.net and { ["RealmNet.lua"] = true } or nil
  local W = H.world(theme or "notebook", code or "deDE", { drop = drop,
    db = o.db or { version = 5, settings = { welcomed = true, firstRun = "done", ui = { theme = theme or "notebook" } }, enemies = {},
      deaths = {}, realm = not o.off and { v = 1, beta = true, join = o.join } or nil } })
  local ns = W.ns
  W.R, W.ru, W.L = ns.Realm, ns.RealmUI, ns.L
  _G.C_Map.GetMapInfo = function(id) return { name = "Zone " .. id, mapType = 3 } end
  rawset(W.G, "C_Map", _G.C_Map)
  local count = 0
  function W.gank(name, n, g, d, over)
    for i = 1, n do
      count = count + 1
      local x = { name = name, key = nil, class = "ROGUE", level = 60, guild = "Nacht", guid = nil, t = _G.time() - 60 - ((i - 1) % d) * 86400,
        map = 1434, vl = 40, vg = "Gilde " .. Q.word((i - 1) % g), vk = 9, fe = 0, cr = 0, rp = 0 }
      for k, v in pairs(over or {}) do x[k] = v end
      x.key = ns.Util.KeyFor(name:match("^(%S+) (%S+)$"))
      local ok, why = W.R.Hear("V" .. Q.word(count) .. " Opfer", x, { level = 60 })
      if not ok then error("not heard: " .. tostring(why), 2) end
    end
    return ns.Util.KeyFor(name:match("^(%S+) (%S+)$"))
  end
  function W.wanted(n, over) for i = 1, n do W.gank("W" .. Q.word(i) .. " Gesucht", 5, 3, 2, over) end end
  function W.most(n, over) for i = 1, n do W.gank("M" .. Q.word(i) .. " Meist", 10, 5, 3, over) end end
  function W.pass() W.tick(6); W.tick(1); W.settle() end          -- longer than C.LIST_GAP and the bundled refresh
  function W.open()
    if not W.shown("DeathNoteFrame") then ns:Fire("TOGGLE_UI"); W.tick() end
    ns.UI.SetFilter("reach"); W.tick(); W.settle()
    return W.ru.area
  end
  function W.tab(id)
    local F = W.frame("DeathNoteFrame")
    for _, t in ipairs(F and F.tabs or {}) do if t.id == id then return t end end
  end
  -- the way out: the page Rules, its button (twice while a bounty or gold is open: W.leave(true) presses only once)
  function W.leave(once)
    if not (W.ru.rules and W.ru.rules:IsVisible()) then W.click(W.ru.area.rules); W.settle() end
    W.click(W.ru.rules.leave); W.settle()
    if not once and W.R.Joined() then W.tick(1); W.click(W.ru.rules.leave); W.settle() end
  end
  function W.P() return select(4, ns.UI.Kit.Frames()) end
  function W.RP() return select(3, ns.UI.Kit.Frames()) end
  function W.menu()
    local m = W.frame("DeathNoteMenu")
    local out = {}
    for _, b in ipairs(m and m:IsShown() and m.items or {}) do if b:IsShown() then out[#out + 1] = b end end
    return out
  end
  -- the entry of the open menu whose word contains `text`
  function W.pick(text)
    for _, b in ipairs(W.menu()) do if (b.text._text or ""):find(text, 1, true) then W.click(b); W.settle(); return true end end
    return false
  end
  function W.rows()
    local out = {}
    for _, r in ipairs(W.ru.area.rows) do if r:IsVisible() then out[#out + 1] = r end end
    return out
  end
  return W
end

-- every visible text under `root`: { fs, l, b, r, t }, in the box its letters take
local function box(W, fs)
  local BM = W.BM
  local kw, kh, kws = fs._w, fs._h, fs._wset
  local eff, U, lines = BM.EffWidth(fs), BM.Unbounded(fs) or 0, BM.Lines(fs)
  if fs._maxl and fs._maxl > 0 and lines > fs._maxl then lines = fs._maxl end
  local h = lines * (fs._fontSize or 12) * BM.LINE + math.max(0, lines - 1) * (fs._spacing or 0)
  local w = eff and (lines > 1 and eff or math.min(eff, U)) or U
  local l, b, r, t
  if #fs._points == 1 then
    fs._w, fs._h = eff or w, h
    l, b, r, t = BM.RectUI(fs)
    fs._w, fs._h, fs._wset = kw, kh, kws
  else
    l, b, r, t = BM.RectUI(fs)
  end
  if not l then return nil end
  if eff and w < eff and lines <= 1 then
    local j = fs._jh or "CENTER"
    if j == "LEFT" then r = l + w elseif j == "RIGHT" then l = r - w else local c = (l + r) / 2; l, r = c - w / 2, c + w / 2 end
  end
  return l, b, r, t
end
local function under(f, anc) while f do if f == anc then return true end f = f._parent end return false end
local function clip(f) f = f._parent; while f do if f._kind == "ScrollFrame" then return f end f = f._parent end end
-- nothing lies over anything, nothing leaves its page, nothing is cut without its tooltip
function Q.clean(W, what, root)
  local items, bad = {}, {}
  local pl, pb, pr, pt = W.rect(root)
  for _, f in ipairs(W.BM.frames) do
    local text = f._kind == "FontString" and type(f._text) == "string" and f._text ~= ""
    local ctl = f._kind == "Button" and f._backdrop
    if (text or ctl) and under(f, root) and f:IsVisible() and (f._alpha or 1) > 0.05 and not f._rot then
      local l, b, r, t
      if text then l, b, r, t = box(W, f) else l, b, r, t = W.rect(f) end
      local sf = clip(f)
      if l and sf then
        local _, sb, _, st = W.rect(sf)
        b, t = math.max(b, sb), math.min(t, st)
        if t - b <= 1 then l = nil end
      end
      if l then
        items[#items + 1] = { f, l, b, r, t }
        if math.max(pl - l, r - pr, pb - b, t - pt) > 1 then bad[#bad + 1] = "outside: " .. tostring(f._text or (f.text and f.text._text)) end
      end
      if text and f:IsTruncated() and not (f.tipOwner and f.tipOwner:IsVisible()) then bad[#bad + 1] = "cut: " .. f._text end
    end
  end
  for i = 1, #items do
    for j = i + 1, #items do
      local a, c = items[i], items[j]
      if not under(a[1], c[1]) and not under(c[1], a[1]) then
        local ox, oy = math.min(a[4], c[4]) - math.max(a[2], c[2]), math.min(a[5], c[5]) - math.max(a[3], c[3])
        if ox > 2 and oy > 2 then
          bad[#bad + 1] = ("%s / %s (%.0f x %.0f)"):format(a[1]._text or a[1].text and a[1].text._text or "?", c[1]._text or c[1].text and c[1].text._text or "?", ox, oy)
        end
      end
    end
  end
  H.check(what, #bad == 0, table.concat(bad, " | "):sub(1, 600))
end
function Q.done(title) H.J.done(title) end
return Q
