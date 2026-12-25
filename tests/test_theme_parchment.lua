-- 1.8.0 cover: the fourth cover "parchment" (The Old Parchment). Data and files, sizes like the black book's pictures,
-- /dn theme by id and by name, the words and rank names of the black book, the choice over a reload, and a book
-- that stored "parchment" read by 1.7.1 (silent fallback to the black book, the choice kept for the way back).
package.path = (arg[0]:match("^(.*)/") or ".") .. "/?.lua;" .. package.path
local M = require("mock_wow")
local test, eq, ok, no = M.test, M.eq, M.ok, M.no
local DIR = M.ADDON_DIR
local ROOT = DIR:gsub("/DeathNote/$", "")

local function read(p) local f = io.open(p, "rb"); if not f then return nil end local s = f:read("*a"); f:close(); return s end
-- width, height, bits per pixel of an uncompressed TGA
local function tgaSize(file)
  local s = read(DIR .. "Media/" .. file)
  if not s or #s < 18 then return nil end
  return s:byte(13) + s:byte(14) * 256, s:byte(15) + s:byte(16) * 256, s:byte(17)
end
-- bytes of the file after deflate (gzip -9): what it costs in the zip
local function packed(file)
  local p = io.popen('gzip -9 -c "' .. DIR .. 'Media/' .. file .. '" 2>/dev/null | wc -c')
  local n = p and tonumber((p:read("*a") or ""):match("%d+")) or nil
  if p then p:close() end
  return n
end

test("parchment: registered as the fourth cover, its name key, one word of its own, the black book stays the default", function()
  local ns = M.Load()
  local T = ns.Theme
  ok(T.Known("parchment"))
  local list = T.List()
  eq(#list, 4)
  eq(list[4], "parchment")
  eq(list[1], "notebook")
  local d = T.Get("parchment")
  eq(d.order, 4)
  eq(d.nameKey, "THEME_PARCHMENT")
  -- 2.0.0 reach: only the head of the board of the avengers
  eq(T.Words("parchment"), "parchment")
  ok(read(DIR .. "Locales/Themes/parchment.lua"))
  eq(d.font, nil)
  eq(T.DEFAULT, "notebook")
  eq(ns.Theme.id, "notebook")
  eq(ns.Store.DB().settings.ui.theme, "notebook")
end)

-- the picture of the black book each texture of the cover stands in for (same role, same edges)
local MODEL = { paper = "paper.tga", page = "page.tga", slip = "slip.tga", pin = "pin.tga",
  silhouette = "notebook_face.tga",   -- 2.0.0 face
  board = "notebook_board.tga", strike = "notebook_strike.tga" }   -- 2.0.0 reach
test("parchment: every own texture exists, has the edges of its model and packs no bigger", function()
  local ns = M.Load()
  local T = ns.Theme
  local d = T.Get("parchment")
  local nb = T.Get("notebook")
  local n = 0
  for key, file in pairs(d.tex) do
    if file:find("^parchment_") then
      n = n + 1
      local model = MODEL[key]
      ok(model, "a model for " .. key)
      local w, h, bpp = tgaSize(file)
      local mw, mh = tgaSize(model)
      ok(w and w == mw and h == mh, ("%s %sx%s, model %s %sx%s"):format(file, tostring(w), tostring(h), model, tostring(mw), tostring(mh)))
      eq(bpp, 32, file)
      local a, b = packed(file), packed(model)
      -- another drawing than the black book's, not the same one aged: small limits of their own
      if key == "board" then b = 2600 elseif key == "strike" then b = 1600 end
      ok(a and b and a <= b, ("%s packs to %s, %s to %s"):format(file, tostring(a), model, tostring(b)))
    end
  end
  eq(n, 7, "paper, page, slip, pin, silhouette, board, strike")
  -- stamp frames: the edges and the packed size of the black book's frames without text
  for _, k in ipairs(T.STAMPS) do
    local file = d.stamp.blank[k]
    ok(file and file:find("^parchment_stamp_"), tostring(file))
    local w, h = tgaSize(file)
    local mw, mh = tgaSize(nb.stamp.blank[k])
    ok(w == mw and h == mh, file)
    ok(packed(file) <= packed(nb.stamp.blank[k]), file)
  end
  -- the cover itself is the grey kit, tinted: a tint is there, the texture is the shared one
  eq(d.tex.cover, "g_cover.tga")
  ok(T.ParseColor(d.tint.cover))
end)

test("parchment: stored choice activates it; its pictures, the black book's words, rank names and alarm sound", function()
  local saved = M.locale
  for _, code in ipairs({ "deDE", "enUS" }) do
    M.locale = code
    local base = M.Load({ db = { settings = { ui = { theme = "notebook" } } } })
    local ns = M.Load({ db = { settings = { ui = { theme = "parchment" } } } })
    eq(ns.Theme.id, "parchment", code)
    eq(#M.errors, 0, tostring(M.errors[1]))
    no(ns.Theme.Pending())
    eq(ns.Locale.themeWords, 1, code)
    for k in pairs(ns.Locale.THEME_KEYS) do
      if k == "AV_BOARD" then ok(rawget(ns.L, k) ~= rawget(base.L, k), code .. " " .. k)
      else eq(rawget(ns.L, k), rawget(base.L, k), code .. " " .. k) end
    end
    local Look = { MEDIA = "Interface\\AddOns\\DeathNote\\Media\\" }
    ns.Theme.Fill(Look)
    ok(Look.TEX.paper:find("parchment_paper.tga", 1, true), Look.TEX.paper)
    ok(Look.TEX.page:find("parchment_page.tga", 1, true), Look.TEX.page)
    ok(Look.TEX.slip:find("parchment_slip.tga", 1, true), Look.TEX.slip)
    ok(Look.TEX.pin:find("parchment_seal.tga", 1, true), Look.TEX.pin)
    -- no German picture with burnt-in text: the frame plus the black book's word, in German too
    eq(Look.STAMP_BAKED.nr1, nil)
    ok(Look.STAMP_BLANK.nr1:find("parchment_stamp_nr1.tga", 1, true), Look.STAMP_BLANK.nr1)
    -- paper, page and slip are pictures of their own: no tint over them
    eq(Look.TINT.paper, nil); eq(Look.TINT.page, nil); eq(Look.TINT.slip, nil)
    eq(Look.THEME_SOUND, "warnung")
    -- rank names: the black book's (Ranks.NAMES has no parchment: the fallback of Ranks.Name)
    eq(ns.Ranks.NAMES.parchment, nil)
    for _, p in ipairs({ "r", "e", "j", "s" }) do
      for tier = 1, 10 do
        eq(ns.Ranks.Name(tier, p, "parchment", code), ns.Ranks.Name(tier, p, "notebook", code), code .. " " .. p .. tier)
      end
    end
    ok(ns.Ranks.Title(6, "e") == ns.Ranks.Name(6, "e", "notebook", code))
  end
  M.locale = saved
end)

test("/dn theme finds parchment by id, by its German and English name, in any case; it waits for /reload", function()
  local saved = M.locale
  local cases = { { "deDE", "parchment" }, { "deDE", "Das alte Pergament" }, { "deDE", "das ALTE pergament" },
    { "deDE", "The Old Parchment" }, { "enUS", "the old parchment" }, { "enUS", "  PARCHMENT " },
    { "ruRU", "Старый пергамент" }, { "ruRU", "The Old Parchment" }, { "frFR", "Le Vieux Parchemin" } }
  for _, c in ipairs(cases) do
    M.locale = c[1]
    local ns = M.Load({})
    _G.SlashCmdList.DEATHNOTE("theme trade")
    eq(ns.Theme.StoredChoice(), "trade")
    _G.SlashCmdList.DEATHNOTE("theme " .. c[2])
    eq(ns.Theme.StoredChoice(), "parchment", c[1] .. " " .. c[2])
    ok(ns.Theme.Pending())
    eq(ns.Theme.id, "notebook")
  end
  -- the list names four covers, the parchment with its name and id
  M.locale = "enUS"
  M.Load({})
  M.chat = {}
  _G.SlashCmdList.DEATHNOTE("theme")
  local line = M.chat[#M.chat]
  ok(line:find("The Old Parchment (parchment)", 1, true), line)
  local n = 0
  for _ in line:gmatch("%(%l+%)") do n = n + 1 end
  eq(n, 4, line)
  M.locale = saved
end)

-- 1.8.0 fixer (F7): every cover by its name in every language, typed in small letters and in capitals (also Cyrillic,
-- accented Latin, the Turkish İ); no name of one cover finds another
test("/dn theme: every cover by its name in 21 languages, small and capital letters, no collision", function()
  local saved = M.locale
  local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
    "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
  -- upper case beyond ASCII: the inverse of Locale.Fold for the letters of the names
  local function upper(ns, s)
    local out = s:upper()
    local inv = {}
    for cp = 0xC0, 0x17E do
      local ch = cp < 0x800 and string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64)
      local f = ns.Locale.Fold(ch)
      if f ~= ch and #f == 2 then inv[f] = ch end
    end
    for cp = 0x400, 0x42F do
      local ch = string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64)
      inv[ns.Locale.Fold(ch)] = ch
    end
    inv["i"] = nil
    return (out:gsub("[\195-\209][\128-\191]", function(c) return inv[c] or c end))
  end
  local bad = {}
  for _, code in ipairs(CODES) do
    M.locale = code
    local ns = M.Load({})
    local seen = {}
    for _, id in ipairs(ns.Theme.List()) do
      for _, n in ipairs(ns.Locale.themeNames[id] or {}) do
        if seen[n] and seen[n] ~= id then bad[#bad + 1] = code .. " " .. n .. ": " .. seen[n] .. "/" .. id end
        seen[n] = id
      end
      local name = rawget(ns.L, ns.Theme.Get(id).nameKey)
      for _, typed in ipairs({ name, ns.Locale.Fold(name), upper(ns, name) }) do
        if ns.Theme.FromName(typed) ~= id then bad[#bad + 1] = code .. " " .. typed .. " -> " .. tostring(ns.Theme.FromName(typed)) end
      end
    end
  end
  M.locale = saved
  eq(table.concat(bad, " | "), "")
end)

test("Choice over a reload: /dn theme parchment, the next login has it; back to the black book the same way", function()
  local ns = M.Load({ db = { settings = { ui = { theme = "notebook" } } } })
  _G.SlashCmdList.DEATHNOTE("theme parchment")
  local db = _G.DeathNoteDB
  ns = M.Load({ db = db })
  eq(ns.Theme.id, "parchment")
  no(ns.Theme.Pending())
  _G.SlashCmdList.DEATHNOTE("theme notebook")
  ok(ns.Theme.Pending())
  ns = M.Load({ db = _G.DeathNoteDB })
  eq(ns.Theme.id, "notebook")
end)

test("Without the file of the cover (a client that does not know it): silently the black book, no error", function()
  local files = {}
  for _, f in ipairs(M.FILES) do if f ~= "Themes/parchment.lua" then files[#files + 1] = f end end
  local ns = M.Load({ db = { settings = { ui = { theme = "parchment" } } }, files = files })
  eq(ns.Theme.id, "notebook")
  eq(#M.errors, 0, tostring(M.errors[1]))
  eq(ns.Store.DB().settings.ui.theme, "parchment")     -- the choice is kept (an id only), not overwritten
end)

-- E10: the real 1.7.1 (tag v1.7.1) reads a book that stored "parchment"; afterwards 1.8.0 finds the choice again
do
  local GitBase = dofile(ROOT .. "/tests/git_base.lua")
  local OLD, why = GitBase.Archive(ROOT, "v1.7.1")
  if not OLD then
    GitBase.Skip("theme_parchment 1.7.1", why)
  else
    test("1.7.1 reads ui.theme = parchment: the black book, no error, the id stays; 1.8.0 has the parchment again", function()
      local oldFiles = {}
      for _, f in ipairs(M.FILES) do
        local h = io.open(OLD .. f, "r")
        if h then h:close(); oldFiles[#oldFiles + 1] = f end
      end
      local hasNew = false
      for _, f in ipairs(oldFiles) do if f == "Themes/parchment.lua" then hasNew = true end end
      no(hasNew, "1.7.1 has no parchment file")
      local db = { settings = { ui = { theme = "parchment" } } }
      local ns = M.Load({ db = db, dir = OLD, files = oldFiles, version = "1.7.1" })
      eq(ns.Theme.id, "notebook")
      no(ns.Theme.Known("parchment"))
      eq(#M.errors, 0, tostring(M.errors[1]))
      eq(_G.DeathNoteDB.settings.ui.theme, "parchment")
      local again = M.Load({ db = _G.DeathNoteDB })
      eq(again.Theme.id, "parchment")
    end)
  end
  GitBase.Clean()
end

M.done("theme_parchment")
