-- 1.8.0 band: contrast of every role in the band of every cover, measured where the text stands (B8).
--   Tabs: the text stands in the middle of the tab. A cover with its own band: the middle of its tab picture (x 12..52,
--   y 8..24 of 64 x 32), every cell of 4 x 4 pixels, the worst counts. The black book's band: the glaze tabFill over the
--   leather where the tabs stand. Pairs: inactive tab (tabOff, the number is part of its text), the red number on an
--   inactive tab (accentOnCover), open tab (tabOn), the red number on the open tab (tabOnAccent): 11 pt, 4.5:1.
--   Cover: the leather (texture times its tint) where the title stands (x 22..176, y 9..35 of the book 800 x 548) and
--   where "?", the cog and the cross stand (x 690..792, y 8..34), the worst cell: the title (19 to 26 pt) and "?" (16 pt)
--   and the cross (22 pt) in onCover, their red under the mouse (accentOnCover), and the cog (a picture, tinted
--   onCover): 3:1.
-- Prints the table (the report quotes it). Call from the project root: luajit tests/ui/band180_kontrast.lua .
local ROOT = (arg[1] or "."):gsub("/+$", "")
arg[0] = ROOT .. "/tests/band180.lua"
package.path = ROOT .. "/tests/?.lua;" .. package.path
local M = require("mock_wow")
local DIR = ROOT .. "/DeathNote/"
local bad, good = 0, 0
local function check(name, cond, detail)
  if cond then good = good + 1 else bad = bad + 1; print("ROT   " .. name .. (detail and ("  -> " .. tostring(detail)) or "")) end
end
local function read(p) local f = io.open(p, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function L(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
local function mix(fg, bg, a) return { fg[1] * a + bg[1] * (1 - a), fg[2] * a + bg[2] * (1 - a), fg[3] * a + bg[3] * (1 - a) } end
local function ratio(a, b) local x, y = L(a), L(b); return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) end

-- cells of a TGA (origin bottom left) inside the box u0..u1, v0..v1 (v from the top), cell w x h pixels: r, g, b, a
local function cells(file, u0, v0, u1, v1, cw, ch)
  local s = assert(read(DIR .. "Media/" .. file), file)
  local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
  local off = 18 + s:byte(1)
  local out = {}
  local x0, x1 = math.floor(u0 * w), math.max(math.floor(u0 * w), math.ceil(u1 * w) - 1)
  local y0, y1 = math.floor(v0 * h), math.max(math.floor(v0 * h), math.ceil(v1 * h) - 1)
  cw = math.max(1, math.min(cw, x1 - x0 + 1)); ch = math.max(1, math.min(ch, y1 - y0 + 1))
  for cy = y0, y1 - ch + 1, ch do
    for cx = x0, x1 - cw + 1, cw do
      local r, g, b, a, n = 0, 0, 0, 0, 0
      for yt = cy, cy + ch - 1 do
        local y = h - 1 - yt
        for x = cx, cx + cw - 1 do
          local i = off + (y * w + x) * 4
          b, g, r, a, n = b + s:byte(i + 1), g + s:byte(i + 2), r + s:byte(i + 3), a + s:byte(i + 4), n + 1
        end
      end
      out[#out + 1] = { r / n / 255, g / n / 255, b / n / 255, a / n / 255 }
    end
  end
  return out
end

local ns = M.Load()
local Th = ns.Theme
local rows = {}
for _, id in ipairs(Th.List()) do
  local d = Th.Get(id)
  local band = type(d.band) == "table" and d.band or {}
  local function col(role) return Th.Color(role, id) end
  local t = Th.ParseColor(Th.Pick(id, "tint", "cover")) or { 1, 1, 1 }
  local coverFile = Th.Pick(id, "tex", "cover")
  local function leather(u0, v0, u1, v1)
    local out = {}
    for _, c in ipairs(cells(coverFile, u0, v0, u1, v1, 4, 4)) do out[#out + 1] = { c[1] * t[1], c[2] * t[2], c[3] * t[3] } end
    return out
  end
  -- the band's surfaces: the leather under the title, under the head buttons, and the tabs
  local underTitle = leather(22 / 800, 9 / 548, 176 / 800, 35 / 548)
  local underHead = leather(690 / 800, 8 / 548, 792 / 800, 34 / 548)
  local tabOff, tabOn
  if band.tab then
    local function pic(file)
      local out = {}
      local under = leather(184 / 800, 12 / 548, 704 / 800, 36 / 548)
      for i, c in ipairs(cells(file, 12 / 64, 8 / 32, 52 / 64, 24 / 32, 4, 4)) do
        local u = under[(i - 1) % #under + 1]
        out[#out + 1] = mix(c, u, c[4])
      end
      return out
    end
    tabOff, tabOn = pic(band.tab), pic(band.tabOn or band.tab)
  else
    local tf = col("tabFill")
    tabOff = {}
    for _, c in ipairs(leather(184 / 800, 12 / 548, 704 / 800, 36 / 548)) do tabOff[#tabOff + 1] = mix(tf, c, tf[4] or 1) end
    tabOn = tabOff
  end
  local function worst(fg, surf)
    local r = 99
    for _, c in ipairs(surf) do r = math.min(r, ratio(fg, c)) end
    return r
  end
  local PAIRS = {
    { "inactive tab (word and number)", col("tabOff"), tabOff, 4.5 },
    { "red number on an inactive tab", col("accentOnCover"), tabOff, 4.5 },
    { "open tab (word and number)", col("tabOn"), tabOn, 4.5 },
    { "red number on the open tab", col("tabOnAccent"), tabOn, 4.5 },
    { "title", col("onCover"), underTitle, 3 },
    { "\"?\" and the cross", col("onCover"), underHead, 3 },
    { "\"?\", cog and cross under the mouse", col("accentOnCover"), underHead, 3 },
    { "cog (tinted onCover)", col("onCover"), underHead, 3 },
  }
  for _, p in ipairs(PAIRS) do
    local r = worst(p[2], p[3])
    rows[#rows + 1] = ("  %-10s %-38s %6.2f:1 (needs %.1f)"):format(id, p[1], r, p[4])
    check(("%s %s >= %.1f"):format(id, p[1], p[4]), r >= p[4], ("%.2f:1"):format(r))
  end
end
-- second fix round (M-1): the fallback area under a tab picture (GF.UNDER_INSET units inside the tab, a tab 24 high
-- shows its 32 pixel picture at 4/3 pixels per unit) lies only under opaque pixels of every band picture: no edge of it
-- can show through the picture's round corners or rim
do
  local ui = read(DIR .. "UI.lua") or ""
  local inset = tonumber(ui:match("GF%.UNDER_INSET = (%d+)"))
  check("GF.UNDER_INSET found", inset ~= nil)
  for _, id in ipairs(Th.List()) do
    local band = type(Th.Get(id).band) == "table" and Th.Get(id).band or {}
    for _, k in ipairs({ "tab", "tabOn" }) do
      local file = band[k]
      if type(file) == "string" and inset then
        local s = assert(read(DIR .. "Media/" .. file), file)
        local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
        local off = 18 + s:byte(1)
        local px = math.floor(inset * 4 / 3)        -- pixels of the picture outside the area on each side
        local bad = 0
        for y = px, h - 1 - px do for x = px, w - 1 - px do
          if s:byte(off + (y * w + x) * 4 + 4) < 255 then bad = bad + 1 end
        end end
        check(("%s %s: opaque wherever the fallback area lies under it"):format(id, k), bad == 0, bad .. " pixels not opaque")
      end
    end
  end
end
for _, r in ipairs(rows) do print(r) end
print(("band180 kontrast: %d ok, %d rot"):format(good, bad))
os.exit(bad == 0 and 0 or 1)
