-- 1.8.0 cover: contrast of every role of the parchment cover on the surface it stands on, measured like the contrast
-- guard of tests/ui/gesamtschau.lua (mean of the writing area of the texture times its tint), with the pairs that
-- guard does not hold: the hint tone on the poster, the warning and the hint line of the alarm on the leather, every
-- class colour as ink on the notice slip (not only the two brightest), the stamp ink on the photo, the left page's
-- lines. Prints the table (the report of 1.8.0 quotes it). Small text 4.5:1, text of 16 pt and up 3:1.
-- Optional argument: another theme id (the same table for comparison).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local M = require("mock_wow")
local test, ok = M.test, M.ok
local DIR = M.ADDON_DIR
local ID = arg[1] or "parchment"

local function read(p) local f = io.open(p, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
local cache = {}
-- the same sample as the guard: rows 25..75 %, columns 15..85 %, every fourth pixel
local function tga(file)
  if cache[file] then return cache[file] end
  local s = assert(read(DIR .. "Media/" .. file), file)
  local w, h = s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256
  local off = 18 + s:byte(1)
  local r, g, b, n = 0, 0, 0, 0
  for y = math.floor(h * 0.25), math.floor(h * 0.75), 4 do
    for x = math.floor(w * 0.15), math.floor(w * 0.85), 4 do
      local i = off + (y * w + x) * 4
      b, g, r, n = b + s:byte(i + 1), g + s:byte(i + 2), r + s:byte(i + 3), n + 1
    end
  end
  cache[file] = { r / n / 255, g / n / 255, b / n / 255 }
  return cache[file]
end
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function L(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
local function mix(fg, bg, a) return { fg[1] * a + bg[1] * (1 - a), fg[2] * a + bg[2] * (1 - a), fg[3] * a + bg[3] * (1 - a) } end
local function ratio(a, b) local x, y = L(a), L(b); return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05) end
local function hex(c) return ("#%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) end

-- class colours of the game (Classic and Forever)
local CLASSES = { WARRIOR = "#c79c6e", PALADIN = "#f58cba", HUNTER = "#abd473", ROGUE = "#fff569", PRIEST = "#ffffff",
  SHAMAN = "#0070de", MAGE = "#69ccf0", WARLOCK = "#9482c9", DRUID = "#ff7d0a" }
local share = tonumber((read(DIR .. "Extras.lua") or ""):match("Extras%.SLIP_CLASS_SHARE%s*=%s*([%d%.]+)"))

test(ID .. ": every role holds its contrast on poster, page, slip and leather", function()
  local ns = M.Load()
  local Th = ns.Theme
  ok(Th.Known(ID), ID)
  ok(share and share > 0, "Extras.SLIP_CLASS_SHARE")
  local function col(role) return Th.Color(role, ID) end
  local function tone(role) return Th.Pick(ID, "tone", role) end
  local function surface(key, tintKey)
    local c = tga(Th.Pick(ID, "tex", key))
    local t = Th.ParseColor(Th.Pick(ID, "tint", tintKey or key)) or { 1, 1, 1 }
    return { c[1] * t[1], c[2] * t[2], c[3] * t[3] }
  end
  local page, paper, cover = surface("page"), surface("paper"), surface("cover")
  local slip = surface("slip", Th.Pick(ID, "tint", "slip") and "slip" or "paper")
  local photo = surface("mugshot")
  local tf, bf = col("tabFill"), col("btnFill")
  local tabbg = mix(tf, cover, tf[4] or 1)
  local INK, RED, RED_INK = col("ink"), col("accent"), col("accentSmall")
  local PAIRS = {
    { "ink on the page", INK, page, 4.5 }, { "ink on the poster", INK, paper, 4.5 }, { "ink on the slip", INK, slip, 4.5 },
    { "sub tone on the page", mix(INK, page, tone("sub")), page, 4.5 },
    { "sub tone on the poster", mix(INK, paper, tone("sub")), paper, 4.5 },
    { "label tone on the poster", mix(INK, paper, tone("label")), paper, 4.5 },
    { "label tone on the page", mix(INK, page, tone("label")), page, 4.5 },
    { "hint tone on the page", mix(INK, page, tone("hint")), page, 4.5 },
    { "hint tone on the poster", mix(INK, paper, tone("hint")), paper, 4.5 },
    { "hand tone (16 pt and up) on the page", mix(INK, page, tone("hand")), page, 3 },
    { "off tone (16 pt and up) on the page", mix(INK, page, tone("off")), page, 3 },
    { "small red on the page", RED_INK, page, 4.5 }, { "small red on the poster", RED_INK, paper, 4.5 },
    { "small red on the slip", RED_INK, slip, 4.5 },
    { "large red on the page", RED, page, 3 }, { "large red on the poster", RED, paper, 3 },
    { "text on the leather", col("onCover"), cover, 4.5 }, { "red/gold on the leather", col("accentOnCover"), cover, 4.5 },
    { "gold on a tab", col("accentOnCover"), tabbg, 4.5 }, { "inactive tab", col("tabOff"), tabbg, 4.5 },
    { "alarm hint line on the leather", col("hint"), cover, 4.5 }, { "alarm warning on the leather", col("warn"), cover, 4.5 },
    { "text on an ink button", col("onCover"), mix(bf, page, bf[4] or 1), 4.5 },
    { "stamp ink (16 pt and up) on the photo", col("stampInk"), photo, 3 },
    { "stamp ink (16 pt and up) on the poster", col("stampInk"), paper, 3 },
  }
  for cls, c in pairs(CLASSES) do
    PAIRS[#PAIRS + 1] = { "class ink " .. cls .. " on the slip", mix(Th.ParseColor(c), INK, share), slip, 4.5 }
  end
  table.sort(PAIRS, function(a, b) return a[1] < b[1] end)
  io.write(("  surfaces %s: page %s, poster %s, slip %s, leather %s, tab %s, photo %s\n"):format(ID, hex(page), hex(paper),
    hex(slip), hex(cover), hex(tabbg), hex(photo)))
  local low = {}
  for _, p in ipairs(PAIRS) do
    local r = ratio(p[2], p[3])
    io.write(("  %-46s %6.2f:1 (needs %.1f)%s\n"):format(p[1], r, p[4], r < p[4] and "  LOW" or ""))
    if r < p[4] then low[#low + 1] = ("%s %.2f:1"):format(p[1], r) end
  end
  ok(#low == 0, ID .. ": " .. table.concat(low, ", "))
  -- the left page's lines: visible, not text (alpha per line in the code); reported only
  io.write(("  %-46s %6.2f:1 (lines, not text)\n"):format("rule colour on the page", ratio(col("rule"), page)))
end)

M.done("theme_parchment_kontrast")
