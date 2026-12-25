-- 2.0.0 face: the five meanings (Theme.MEANINGS). Every meaning has a colour, a sign (its picture is there and drawn)
-- and a word in every cover; the colours are writing: 4.5:1 on the page and on the poster, as mean of the paper and in
-- its darker tenth (cells of 8 x 8 pixels, the outer 6 % left out, where nothing is written). Prints the table.
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local M = require("mock_wow")
local test, eq, ok = M.test, M.eq, M.ok
local DIR = M.ADDON_DIR
local MIN = 4.5

local function read(p) local f = io.open(p, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
local function tga(file)
  local s = assert(read(DIR .. "Media/" .. file), file)
  return s, s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256, 18 + s:byte(1)
end
local function lin(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
local cache = {}
local function cells(file)
  if cache[file] then return cache[file] end
  local s, w, h, off = tga(file)
  local out = {}
  for cy = math.floor(h * 0.06), math.floor(h * 0.94) - 8, 8 do
    for cx = math.floor(w * 0.06), math.floor(w * 0.94) - 8, 8 do
      local r, g, b = 0, 0, 0
      for y = cy, cy + 7 do
        for x = cx, cx + 7 do
          local i = off + (y * w + x) * 4
          b, g, r = b + s:byte(i + 1), g + s:byte(i + 2), r + s:byte(i + 3)
        end
      end
      out[#out + 1] = { r / 64 / 255, g / 64 / 255, b / 64 / 255 }
    end
  end
  cache[file] = out
  return out
end
-- contrast of dark writing c on the paper: mean, darker tenth
local function contrast(T, id, key, c)
  local t = T.ParseColor(T.Pick(id, "tint", key)) or { 1, 1, 1 }
  local ls, sum = {}, 0
  for i, p in ipairs(cells(T.Pick(id, "tex", key))) do
    ls[i] = lum({ p[1] * t[1], p[2] * t[2], p[3] * t[3] })
    sum = sum + ls[i]
  end
  table.sort(ls)
  local d = lum(c) + 0.05
  return (sum / #ls + 0.05) / d, (ls[math.max(1, math.floor(#ls * 0.1))] + 0.05) / d
end

test("Five meanings: colour, sign and word in every cover", function()
  local ns = M.Load()
  local T = ns.Theme
  eq(#T.MEANING_ORDER, 5)
  local n = 0
  for _ in pairs(T.MEANINGS) do n = n + 1 end
  eq(n, 5)
  local signs = {}
  for _, k in ipairs(T.MEANING_ORDER) do
    local m = T.MEANINGS[k]
    ok(m, k)
    ok(not signs[m.sign], k .. ": a sign of its own")
    signs[m.sign] = true
    local w = rawget(ns.L, m.word)
    ok(type(w) == "string" and w ~= "", k .. ": word " .. m.word)
    -- the picture: 32 bit, white, some pixels drawn and some empty
    local s, wd, h, off = tga(m.sign)
    eq(s:byte(17), 32, m.sign); eq(wd, 32, m.sign); eq(h, 32, m.sign)
    local on = 0
    for i = 0, wd * h - 1 do if s:byte(off + i * 4 + 4) > 127 then on = on + 1 end end
    ok(on > 60 and on < 900, m.sign .. ": pixels " .. on)
    for _, id in ipairs(T.List()) do
      local own = (T.Get(id).color or {})[m.color]
      ok(own and T.ParseColor(own), id .. " " .. k .. ": a value of its own")
    end
  end
end)

test("Meanings are readable writing: 4.5:1 on page and poster of every cover", function()
  local ns = M.Load()
  local T = ns.Theme
  local low = {}
  for _, id in ipairs(T.List()) do
    for _, k in ipairs(T.MEANING_ORDER) do
      local c = T.Color(T.MEANINGS[k].color, id)
      local line = ("  %-10s %-6s %s"):format(id, k, T.Hex(c):gsub("|cff", "#"))
      for _, key in ipairs({ "page", "paper" }) do
        local mean, dark = contrast(T, id, key, c)
        line = line .. ("  %s %5.2f:1 (darker tenth %5.2f:1)"):format(key, mean, dark)
        if dark < MIN then low[#low + 1] = ("%s %s on %s %.2f:1"):format(id, k, key, dark) end
      end
      print(line)
    end
  end
  eq(#low, 0, table.concat(low, "; "))
end)

M.done("test_gesicht200_farben")
