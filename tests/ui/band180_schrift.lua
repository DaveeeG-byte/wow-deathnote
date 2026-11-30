-- 1.8.0 band: the fonts shipped with the addon (Media\Fonts\, the themes' field face).
--   * Coverage per language (B4): a theme's own font is used in a language only when its character table (cmap of the
--     file, read here) has every character of every text the role can show in that theme and language: "band" the book
--     title (the theme's words over the language), "tab" every tab word (with "Guild & Friends") plus the digits, the
--     space and the dot of the client's ellipsis. The list `langs` in the theme must be exactly the covered languages.
--   * Files: each font under Media\Fonts\<folder>\ with its licence text next to it (OFL.txt or LICENSE.txt), at most
--     250 KB each and 700 KB together, unchanged as published (byte size and the full name in the font's name table as
--     recorded below), named by a theme, and named in the README with its licence.
-- Call from the project root: luajit tests/ui/band180_schrift.lua .   Exit 1 on any finding.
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

-- the shipped fonts as published (google/fonts): byte size, full name (name ID 4) and family; any subsetting or
-- renaming shows
local PUBLISHED = {
  ["PirataOne/PirataOne-Regular.ttf"] = { 56316, "Pirata One", "Pirata One" },
  ["MateSC/MateSC-Regular.ttf"] = { 71092, "Mate SC Regular", "Mate SC" },
  ["SpecialElite/SpecialElite-Regular.ttf"] = { 166180, "Special Elite Regular", "Special Elite" },
  ["Metamorphous/Metamorphous-Regular.ttf"] = { 135740, "Metamorphous", "Metamorphous" },
  ["Amarante/Amarante-Regular.ttf"] = { 148116, "Amarante Regular", "Amarante" },
}

---------------------------------------------------------------------------
-- TrueType: the table directory, the character table (cmap 3/10 format 12 or 3/1 format 4) and the full name
---------------------------------------------------------------------------
local function u16(s, i) return s:byte(i) * 256 + s:byte(i + 1) end
local function u32(s, i) return ((s:byte(i) * 256 + s:byte(i + 1)) * 256 + s:byte(i + 2)) * 256 + s:byte(i + 3) end
local function tables(s)
  local out = {}
  for k = 0, u16(s, 5) - 1 do
    local r = 13 + k * 16
    out[s:sub(r, r + 3)] = { off = u32(s, r + 8) + 1, len = u32(s, r + 12) }
  end
  return out
end
local function cmap(s)
  local t = tables(s).cmap
  if not t then return nil end
  local base, best, fmt = t.off, nil, nil
  for k = 0, u16(s, base + 2) - 1 do
    local r = base + 4 + k * 8
    local pid, eid, off = u16(s, r), u16(s, r + 2), u32(s, r + 4)
    local f = u16(s, base + off)
    if pid == 3 and eid == 10 and f == 12 then best, fmt = base + off, 12
    elseif pid == 3 and eid == 1 and f == 4 and fmt ~= 12 then best, fmt = base + off, 4 end
  end
  if not best then return nil end
  local has = {}
  if fmt == 12 then
    for g = 0, u32(s, best + 12) - 1 do
      local r = best + 16 + g * 12
      for c = u32(s, r), u32(s, r + 4) do has[c] = true end
    end
  else
    local n = u16(s, best + 6) / 2
    local ends, starts = best + 14, best + 16 + n * 2
    local deltas, ranges = starts + n * 2, starts + n * 4
    for g = 0, n - 1 do
      local e, st = u16(s, ends + g * 2), u16(s, starts + g * 2)
      local delta, ro = u16(s, deltas + g * 2), u16(s, ranges + g * 2)
      for c = st, e do
        if c ~= 0xFFFF then
          local glyph
          if ro == 0 then glyph = (c + delta) % 65536
          else
            local gi = ranges + g * 2 + ro + (c - st) * 2
            glyph = u16(s, gi)
            if glyph ~= 0 then glyph = (glyph + delta) % 65536 end
          end
          if glyph ~= 0 then has[c] = true end
        end
      end
    end
  end
  return has
end
-- fixer B-4: glyph id of a character (cmap 3/10 format 12 or 3/1 format 4), the outline box of a glyph (loca, glyf),
-- the line of the font (hhea ascent, descent) and its em
local function s16(s, i) local v = u16(s, i); return v >= 32768 and v - 65536 or v end
local function glyphOf(s, cp)
  local t = tables(s).cmap
  local base, best, fmt = t.off, nil, nil
  for k = 0, u16(s, base + 2) - 1 do
    local r = base + 4 + k * 8
    local pid, eid, off = u16(s, r), u16(s, r + 2), u32(s, r + 4)
    local f = u16(s, base + off)
    if pid == 3 and eid == 10 and f == 12 then best, fmt = base + off, 12
    elseif pid == 3 and eid == 1 and f == 4 and fmt ~= 12 then best, fmt = base + off, 4 end
  end
  if fmt == 12 then
    for g = 0, u32(s, best + 12) - 1 do
      local r = best + 16 + g * 12
      local a, b, start = u32(s, r), u32(s, r + 4), u32(s, r + 8)
      if cp >= a and cp <= b then return start + cp - a end
    end
    return nil
  end
  local n = u16(s, best + 6) / 2
  local ends, starts = best + 14, best + 16 + n * 2
  local deltas, ranges = starts + n * 2, starts + n * 4
  for g = 0, n - 1 do
    local e, st = u16(s, ends + g * 2), u16(s, starts + g * 2)
    if cp >= st and cp <= e then
      local delta, ro = u16(s, deltas + g * 2), u16(s, ranges + g * 2)
      if ro == 0 then return (cp + delta) % 65536 end
      local glyph = u16(s, ranges + g * 2 + ro + (cp - st) * 2)
      return glyph ~= 0 and (glyph + delta) % 65536 or nil
    end
  end
  return nil
end
local function outline(s, gid)
  local T = tables(s)
  local long = s16(s, T.head.off + 50) == 1
  local a, b
  if long then a, b = u32(s, T.loca.off + gid * 4), u32(s, T.loca.off + gid * 4 + 4)
  else a, b = u16(s, T.loca.off + gid * 2) * 2, u16(s, T.loca.off + gid * 2 + 2) * 2 end
  if b <= a then return nil end                       -- empty glyph (space)
  local g = T.glyf.off + a
  return s16(s, g + 4), s16(s, g + 8)                 -- yMin, yMax
end
local function line(s)
  local T = tables(s)
  return u16(s, T.head.off + 18), s16(s, T.hhea.off + 4), s16(s, T.hhea.off + 6)   -- em, ascent, descent
end

local function fullName(s)
  local t = tables(s).name
  if not t then return nil end
  local b = t.off
  local strings = b + u16(s, b + 4)
  for k = 0, u16(s, b + 2) - 1 do
    local r = b + 6 + k * 12
    local pid, nid, len, off = u16(s, r), u16(s, r + 6), u16(s, r + 8), u16(s, r + 10)
    if pid == 3 and nid == 4 then
      local o = {}
      for i = 0, len - 2, 2 do o[#o + 1] = string.char(s:byte(strings + off + i + 1)) end
      return table.concat(o)
    end
  end
  return nil
end
local function codepoints(str)
  local out = {}
  for ch in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local b, n = ch:byte(1), #ch
    local cp = n == 1 and b or n == 2 and (b - 0xC0) * 64 + ch:byte(2) - 0x80
      or n == 3 and ((b - 0xE0) * 64 + ch:byte(2) - 0x80) * 64 + ch:byte(3) - 0x80
      or (((b - 0xF0) * 64 + ch:byte(2) - 0x80) * 64 + ch:byte(3) - 0x80) * 64 + ch:byte(4) - 0x80
    out[#out + 1] = cp
  end
  return out
end
-- red probe of the reader: Special Elite has "A" and no Hangul syllable
do
  local s = read(DIR .. "Media/Fonts/SpecialElite/SpecialElite-Regular.ttf")
  local has = s and cmap(s)
  check("reader: cmap of Special Elite has A, not 가", has and has[65] and not has[0xAC00])
end

---------------------------------------------------------------------------
-- The texts per language and theme: every language file, the themes' words, built by Locale.Build
---------------------------------------------------------------------------
local files = { "Locale.lua" }
for l in io.popen('ls "' .. DIR .. 'Locales"'):lines() do if l:match("%.lua$") then files[#files + 1] = "Locales/" .. l end end
for l in io.popen('ls "' .. DIR .. 'Locales/Themes"'):lines() do if l:match("%.lua$") then files[#files + 1] = "Locales/Themes/" .. l end end
files[#files + 1] = "Theme.lua"
for l in io.popen('ls "' .. DIR .. 'Themes"'):lines() do if l:match("%.lua$") then files[#files + 1] = "Themes/" .. l end end
M.Reset()
local ns = {}
for _, f in ipairs(files) do assert(loadfile(DIR .. f))("DeathNote", ns) end
local Lc, Th = ns.Locale, ns.Theme
-- the tab words from UI.lua (UX.FILTERS) plus the wide fourth tab
local ui = read(DIR .. "UI.lua") or ""
local TAB = { "TAB_GUILD_FRIENDS" }
for k in (ui:match("UX%.FILTERS = (%b{})") or ""):gmatch('key = "(TAB_[%u_]+)"') do TAB[#TAB + 1] = k end
check("tab words found in UX.FILTERS", #TAB >= 6, #TAB)
local ROLE_KEYS = { band = { "BOOK_TITLE" }, tab = TAB }
local ROLE_EXTRA = { band = "", tab = "0123456789 ." }

local fonts, total, named = {}, 0, {}
local function font(file)
  if fonts[file] ~= nil then return fonts[file] end
  local s = read(DIR .. "Media/" .. file:gsub("\\", "/"))
  fonts[file] = s and { data = s, has = cmap(s) } or false
  return fonts[file]
end
local table1 = {}   -- report: theme -> role -> covered languages
local heights = {}  -- fixer B-4: report lines
local BAND_LINE = tonumber(ui:match("GF%.BAND_LINE = ([%d%.]+)"))
check("GF.BAND_LINE found in UI.lua", BAND_LINE ~= nil)
-- fixer B-4: nothing in the addon clips its children (a letter above the field would else be cut by a frame)
do
  local clips = {}
  for l in io.popen('grep -rln "SetClipsChildren" "' .. DIR .. '" 2>/dev/null'):lines() do clips[#clips + 1] = l end
  check("no frame of the addon clips its children", #clips == 0, table.concat(clips, " "))
end
for _, id in ipairs(Th.List()) do
  local d = Th.Get(id)
  for role, f in pairs(d.face or {}) do
    named[f.file] = true
    local F = font(f.file)
    check(id .. " " .. role .. ": file there and readable", F and F.has, f.file)
    if F and F.has then
      local want = {}
      for _, code in ipairs(Lc.CODES) do
        local t = {}
        Lc.Build(code, t, Th.Words(id))
        local text = ROLE_EXTRA[role]
        for _, k in ipairs(ROLE_KEYS[role]) do text = text .. (rawget(t, k) or t[k] or "") end
        local miss = {}
        for _, cp in ipairs(codepoints(text)) do if not F.has[cp] then miss[#miss + 1] = cp end end
        if #miss == 0 then
          want[#want + 1] = code
          -- fixer B-4: the real height of every letter this font writes in the band (from the outlines)
          for _, cp in ipairs(codepoints(text)) do
            local gid = glyphOf(F.data, cp)
            local lo, hi = nil, nil
            if gid then lo, hi = outline(F.data, gid) end
            if lo then
              F.top = math.max(F.top or -1e9, hi); F.bottom = math.min(F.bottom or 1e9, lo)
              if hi == F.top then F.topChar = cp end
            end
          end
        end
      end
      if F.top then
        local em, asc, desc = line(F.data)
        local c = (asc + desc) / 2
        local need = 2 * math.max(F.top - c, c - F.bottom) / em
        heights[#heights + 1] = ("%s %s %s: letters %.3f to %.3f em, line %.3f to %.3f, field needs %.2f x size")
          :format(id, role, f.file:match("[^\\]+$"), F.bottom / em, F.top / em, desc / em, asc / em, need)
        check(("%s %s: the band's field (%.2f x size) holds the real letters (%.2f)"):format(id, role, BAND_LINE, need),
          BAND_LINE and need <= BAND_LINE, need)
      end
      local declared = {}
      for c in f.langs:gmatch("%S+") do declared[#declared + 1] = c end
      table.sort(want); table.sort(declared)
      check(("%s %s: langs are exactly the covered languages"):format(id, role), table.concat(want, " ") == table.concat(declared, " "),
        "covered: " .. table.concat(want, " ") .. " | declared: " .. table.concat(declared, " "))
      table1[id] = table1[id] or {}
      table1[id][role] = want
      -- fixer B-2: `chars` (what Theme.Face checks a text against) is exactly the font's character table above space
      local set, okParse = {}, type(f.chars) == "string"
      for tok in tostring(f.chars or ""):gmatch("%S+") do
        local a, b = tok:match("^(%x+)%-(%x+)$")
        if not a then a = tok:match("^(%x+)$"); b = a end
        if not a then okParse = false else for c = tonumber(a, 16), tonumber(b, 16) do set[c] = true end end
      end
      local extra, lack = 0, 0
      for c in pairs(set) do if not F.has[c] then extra = extra + 1 end end
      for c in pairs(F.has) do if c > 32 and not set[c] then lack = lack + 1 end end
      check(("%s %s: chars is the font's character table"):format(id, role), okParse and extra == 0 and lack == 0,
        ("parse %s, %d not in the font, %d of the font missing"):format(tostring(okParse), extra, lack))
    end
  end
end

---------------------------------------------------------------------------
-- Files: licence next to each, size caps, unchanged, named by a theme and in the README
---------------------------------------------------------------------------
local readme = read(ROOT .. "/README.md") or ""
local list = {}
for l in io.popen('cd "' .. DIR .. 'Media" && find Fonts -type f -name "*.[ot]tf" | sort'):lines() do list[#list + 1] = l end
check("fonts shipped", #list >= 1, #list)
for _, rel in ipairs(list) do
  local s = read(DIR .. "Media/" .. rel)
  local size = s and #s or 0
  total = total + size
  local folder, base = rel:match("^Fonts/([^/]+)/([^/]+)$")
  check(rel .. ": in a folder of its own under Fonts", folder ~= nil)
  check(rel .. ": at most 250 KB", size <= 250 * 1024, size)
  local lic = folder and (read(DIR .. "Media/Fonts/" .. folder .. "/OFL.txt") or read(DIR .. "Media/Fonts/" .. folder .. "/LICENSE.txt"))
  check(rel .. ": licence text next to it", lic and (lic:find("SIL Open Font License", 1, true) or lic:find("Apache License", 1, true)))
  local key = folder and (folder .. "/" .. base)
  local pub = key and PUBLISHED[key]
  check(rel .. ": recorded as published", pub ~= nil)
  if pub then
    check(rel .. ": byte size as published", size == pub[1], size)
    check(rel .. ": full name as published", fullName(s) == pub[2], fullName(s))
    check(rel .. ": named in the README", readme:find(pub[3], 1, true) ~= nil and readme:find(base, 1, true) ~= nil)
  end
  check(rel .. ": named by a theme", named["Fonts\\" .. rel:sub(7):gsub("/", "\\")] == true)
end
check("all fonts together at most 700 KB", total <= 700 * 1024, total)

-- the table for the report: per theme the languages without the own font in each role
for _, id in ipairs(Th.List()) do
  if table1[id] then
    for _, role in ipairs({ "band", "tab" }) do
      local have = {}
      for _, c in ipairs(table1[id][role] or {}) do have[c] = true end
      local fall = {}
      for _, c in ipairs(Lc.CODES) do if not have[c] then fall[#fall + 1] = c end end
      print(("  %-10s %-5s client fonts in: %s"):format(id, role, #fall > 0 and table.concat(fall, " ") or "none"))
    end
  end
end
print(("  fonts: %d files, %d bytes"):format(#list, total))
for _, h in ipairs(heights) do print("  " .. h) end
print(("band180 schrift: %d ok, %d rot"):format(good, bad))
os.exit(bad == 0 and 0 or 1)
