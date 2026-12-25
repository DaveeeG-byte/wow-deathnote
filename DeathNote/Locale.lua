-- DeathNote - Locale.lua
-- Language choice, text table ns.L, formatter with named placeholders, plural rules, font choice.
-- Loads FIRST (before Locales\*.lua and Core.lua).
--
-- How it works (1.2.0):
--   * Every file Locales\xxXX.lua stays in the TOC. It does not build its table at load time, it
--     only registers a builder function: Locale.Register("xxXX", function(L) L.KEY = "..." end).
--   * The choice lives in the SavedVariables (DeathNoteDB.settings.lang: a code; absent = "Automatic" =
--     the client's language, English when DeathNote does not have it), which
--     the client hands over only after all files ran. At ADDON_LOADED (own addon) Locale.Activate()
--     runs exactly one builder (plus English as the fallback) into ns.L and drops all other
--     builders, so the 19 unused languages are garbage after login.
--   * ns.L is one flat table that keeps its identity: `local L = ns.L` at file scope is fine,
--     reading L.KEY at file scope is not (empty until ADDON_LOADED; such reads land in Locale.early).
--   * A missing key returns the key itself (no Lua error) and lands in Locale.missing.
-- Nothing translated is ever written to DeathNoteDB, the sync protocols or the export.

local ADDON, ns = ...
local Locale = {}
ns.Locale = Locale

-- Globals through one door: rawget first, then a normal read inside pcall. Works in the client, in an
-- environment table that inherits from _G (tests: several clients) and in a strict mock that raises on
-- unknown globals (then: nil, and the defaults apply).
local function global(name)
  local ok, v = pcall(function()
    local g = _G
    local r = rawget(g, name)
    if r == nil then r = g[name] end
    return r
  end)
  if ok then return v end
  return nil
end
Locale.Global = global

local issecretvalue = global("issecretvalue")
local function secret(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end

---------------------------------------------------------------------------
-- Languages
---------------------------------------------------------------------------
Locale.DEFAULT = "enUS"
Locale.SETTING = "lang"          -- DeathNoteDB.settings.lang: a code; absent = automatic (the client's language)
Locale.AUTO = "auto"             -- the choice "Automatic" (/dn lang auto, first entry in the House Rules); never stored
-- (settings.langAsked of earlier 1.2.0 builds stays readable in old files; nothing sets or reads it any more)

-- All 21, in the order of the choice in the House Rules (after "Automatic").
Locale.CODES = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW",
  "svSE", "nbNO", "daDK", "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }

-- Languages the client itself can run in (GetLocale()); the others can only be picked by hand.
Locale.CLIENT = { deDE = true, enUS = true, frFR = true, esES = true, itIT = true, ptBR = true,
  ruRU = true, koKR = true, zhCN = true, zhTW = true }

-- Client codes without an own file
Locale.ALIAS = { enGB = "enUS", esMX = "esES", ptPT = "ptBR" }

-- Each language in its own writing. Shown untranslated in every language (needs the language's own
-- font: Locale.FontList("body", code)).
Locale.NATIVE = {
  deDE = "Deutsch", enUS = "English", frFR = "Français", esES = "Español", itIT = "Italiano",
  ptBR = "Português (Brasil)", ruRU = "Русский", koKR = "한국어", zhCN = "中文(简体)", zhTW = "中文(繁體)",
  svSE = "Svenska", nbNO = "Norsk bokmål", daDK = "Dansk", fiFI = "Suomi", nlNL = "Nederlands",
  plPL = "Polski", csCZ = "Čeština", huHU = "Magyar", hrHR = "Hrvatski", ukUA = "Українська", trTR = "Türkçe",
}

local KNOWN = {}
for _, c in ipairs(Locale.CODES) do KNOWN[c] = true end
Locale.KNOWN = KNOWN

-- Short forms for /dn lang: "de" -> deDE ("zh" is ambiguous and stays invalid).
local SHORT = {}
do
  local seen = {}
  for _, c in ipairs(Locale.CODES) do
    local s = c:sub(1, 2):lower()
    if seen[s] then SHORT[s] = false else SHORT[s] = c; seen[s] = true end
  end
end

-- A known code, nil for anything else. Accepts any case, "pl-PL", "pl_pl", "pl" and the aliases.
-- ("auto" is no code: Locale.SetChoice takes it and clears the stored choice.)
function Locale.Normalize(v)
  if type(v) ~= "string" or secret(v) then return nil end
  v = v:gsub("^%s+", ""):gsub("%s+$", "")
  local low = v:lower()
  local a, b = low:match("^(%a%a)[%-_]?(%a%a)$")
  if a then
    local code = a .. b:upper()
    code = Locale.ALIAS[code] or code
    if KNOWN[code] then return code end
    return nil
  end
  if low:match("^%a%a$") then return SHORT[low] or nil end
  return nil
end

-- The client's language as one of the 21 codes (aliases mapped), or nil.
function Locale.ClientCode()
  local gl = global("GetLocale")
  if type(gl) ~= "function" then return nil end
  local ok, v = pcall(gl)
  if not ok or type(v) ~= "string" or secret(v) then return nil end
  v = Locale.ALIAS[v] or v
  if Locale.CLIENT[v] then return v end
  return nil
end

-- choice (code / nil / anything) -> the code that is built: the chosen language, else the client's
-- language (enGB -> enUS, esMX -> esES, ptPT -> ptBR), else English.
function Locale.Resolve(choice)
  return Locale.Normalize(choice) or Locale.ClientCode() or Locale.DEFAULT
end

local function settings()
  local db = global("DeathNoteDB")
  if type(db) ~= "table" then return nil end
  local st = db.settings
  if type(st) ~= "table" then return nil end
  return st
end

-- The stored choice (a code) or nil (nothing chosen). Read straight from the SavedVariables,
-- because Store.Init runs later (PLAYER_LOGIN).
function Locale.StoredChoice()
  local st = settings()
  return st and Locale.Normalize(st[Locale.SETTING]) or nil
end

-- true when v means "Automatic" (any case, surrounding blanks)
function Locale.IsAuto(v)
  return type(v) == "string" and not secret(v) and v:gsub("^%s+", ""):gsub("%s+$", ""):lower() == Locale.AUTO
end

-- Stores a new choice ("auto" clears it: the client's language). Returns the normalized choice ("auto" or a
-- code) and whether a /reload is needed, or nil.
function Locale.SetChoice(v)
  if Locale.IsAuto(v) then
    local Store = ns.Store
    if Store and Store.Setting and Store.DB and Store.DB() then
      Store.Setting(Locale.SETTING, nil)
    else
      local st = settings()
      if st then st[Locale.SETTING] = nil end
    end
    return Locale.AUTO, Locale.Pending()
  end
  local c = Locale.Normalize(v)
  if not c then return nil end
  local Store = ns.Store
  if Store and Store.Setting and Store.DB and Store.DB() then
    Store.Setting(Locale.SETTING, c)
  else
    local db = global("DeathNoteDB")
    if type(db) ~= "table" then
      db = {}
      if not pcall(function() _G.DeathNoteDB = db end) then return nil end
    end
    if type(db.settings) ~= "table" then db.settings = {} end
    db.settings[Locale.SETTING] = c
  end
  return c, Locale.Pending()
end

-- true when the stored choice resolves to another language than the active one (/reload pending).
function Locale.Pending()
  if not Locale.code then return false end
  return Locale.Resolve(Locale.StoredChoice()) ~= Locale.code
end

---------------------------------------------------------------------------
-- Plural rules (CLDR cardinal rules, integers only)
-- A rule returns the index of the form: {count|form1|form2|form3}. Counts in DeathNote are whole
-- numbers >= 0, so the CLDR category for fractions ("other" in ru/uk/pl, "many" in cs) and the
-- "many" for millions (fr/es/it/pt, CLDR 42+) are left out. Non-integers take the last form.
---------------------------------------------------------------------------
local function isInt(n) return n >= 0 and n == math.floor(n) end

Locale.RULES = {
  -- one: 1 | other
  one_other = { forms = 2, names = "one|other", fn = function(n)
    if n == 1 then return 1 end
    return 2
  end },
  -- one: 0, 1 | other (CLDR fr: i = 0,1; pt: i = 0..1)
  one01_other = { forms = 2, names = "one|other", fn = function(n)
    if n == 0 or n == 1 then return 1 end
    return 2
  end },
  -- one: n%10=1, n%100!=11 | few: n%10=2..4, n%100!=12..14 | many/other: rest (ru, uk, hr)
  slavic = { forms = 3, names = "one|few|many", fn = function(n)
    if not isInt(n) then return 3 end
    local m10, m100 = n % 10, n % 100
    if m10 == 1 and m100 ~= 11 then return 1 end
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return 2 end
    return 3
  end },
  -- one: 1 | few: n%10=2..4, n%100!=12..14 | many: rest (pl)
  polish = { forms = 3, names = "one|few|many", fn = function(n)
    if n == 1 then return 1 end
    if not isInt(n) then return 3 end
    local m10, m100 = n % 10, n % 100
    if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14) then return 2 end
    return 3
  end },
  -- one: 1 | few: 2..4 | other: rest (cs)
  czech = { forms = 3, names = "one|few|other", fn = function(n)
    if n == 1 then return 1 end
    if n >= 2 and n <= 4 and isInt(n) then return 2 end
    return 3
  end },
  -- no plural (ko, zh)
  none = { forms = 1, names = "other", fn = function() return 1 end },
}

Locale.PLURAL_OF = {
  deDE = "one_other", enUS = "one_other", esES = "one_other", itIT = "one_other",
  svSE = "one_other", nbNO = "one_other", daDK = "one_other", fiFI = "one_other", nlNL = "one_other",
  huHU = "one_other", trTR = "one_other",
  frFR = "one01_other", ptBR = "one01_other",
  ruRU = "slavic", ukUA = "slavic", hrHR = "slavic",
  plPL = "polish", csCZ = "czech",
  koKR = "none", zhCN = "none", zhTW = "none",
}

local function ruleOf(code)
  return Locale.RULES[Locale.PLURAL_OF[code] or "one_other"] or Locale.RULES.one_other
end
Locale.RuleOf = ruleOf

-- Index of the plural form for n in language `code` (default: the active one).
function Locale.Plural(n, code)
  if type(n) ~= "number" or secret(n) or n ~= n then n = 0 end
  if n < 0 then n = -n end
  return ruleOf(code or Locale.code or Locale.DEFAULT).fn(n)
end

-- Number of plural forms a {count|...} must have in `code`.
function Locale.Forms(code) return ruleOf(code or Locale.code or Locale.DEFAULT).forms end

---------------------------------------------------------------------------
-- Fonts per writing system (one place; Look.FONT takes them at activation)
-- Paths only as found in installed addons: LibSharedMedia's font table
-- (ForeverAuras/DBM-Core), DBM-Core/modules/objects/StandardFont.lua, OpenMap/Map/News.lua.
-- Each list is tried in order; Look.Font ends with STANDARD_TEXT_FONT / GameFontNormal.
---------------------------------------------------------------------------
Locale.SCRIPT_OF = {
  ruRU = "cyrillic", ukUA = "cyrillic",
  koKR = "korean", zhCN = "hans", zhTW = "hant",
  plPL = "latinExt", csCZ = "latinExt", huHU = "latinExt", hrHR = "latinExt", trTR = "latinExt",
}   -- everything else: "latin"

Locale.FONTS = {
  -- as in 1.1.0
  latin = {
    title = { "Fonts\\SKURRI_CYR.TTF", "Fonts\\SKURRI.TTF" },
    hand  = { "Fonts\\MORPHEUS.TTF", "Fonts\\MORPHEUS_CYR.TTF" },
    body  = { "Fonts\\FRIZQT__.TTF" },
    type  = { "Fonts\\NIM_____.ttf" },
  },
  -- the _CYR cuts the addon already knows; Friz Quadrata in its Cyrillic cut (DBM: ruRU)
  cyrillic = {
    title = { "Fonts\\SKURRI_CYR.TTF" },
    hand  = { "Fonts\\MORPHEUS_CYR.TTF" },
    body  = { "Fonts\\FRIZQT___CYR.TTF", "Fonts\\ARIALN.TTF" },
    type  = { "Fonts\\NIM_____.ttf" },
  },
  -- Latin with ł ő ř ş ğ: no ornamental font is shown to cover it; Nimrod MT and Arial Narrow
  -- cover Latin and Cyrillic (LibSharedMedia table), which points to the WGL4 set incl. Latin Ext-A.
  latinExt = {
    title = { "Fonts\\NIM_____.ttf", "Fonts\\ARIALN.TTF" },
    hand  = { "Fonts\\NIM_____.ttf", "Fonts\\ARIALN.TTF" },
    body  = { "Fonts\\ARIALN.TTF", "Fonts\\NIM_____.ttf" },
    type  = { "Fonts\\NIM_____.ttf", "Fonts\\ARIALN.TTF" },
  },
  korean = {
    title = { "Fonts\\2002B.TTF", "Fonts\\2002.TTF" },
    hand  = { "Fonts\\2002.TTF" },
    body  = { "Fonts\\2002.TTF" },
    type  = { "Fonts\\2002.TTF" },
  },
  hans = {
    title = { "Fonts\\ARKai_T.ttf", "Fonts\\ARHei.ttf" },
    hand  = { "Fonts\\ARKai_T.ttf" },
    body  = { "Fonts\\ARKai_T.ttf", "Fonts\\ARHei.ttf" },
    type  = { "Fonts\\ARHei.ttf", "Fonts\\ARKai_T.ttf" },
  },
  hant = {
    title = { "Fonts\\bKAI00M.ttf", "Fonts\\bLEI00D.ttf" },
    hand  = { "Fonts\\bLEI00D.ttf" },
    body  = { "Fonts\\bLEI00D.ttf", "Fonts\\bHEI00M.ttf" },
    type  = { "Fonts\\bHEI00M.ttf", "Fonts\\bLEI00D.ttf" },
  },
}

function Locale.ScriptOf(code) return Locale.SCRIPT_OF[code or Locale.code or Locale.DEFAULT] or "latin" end

-- Font list for a kind ("title", "hand", "head", "body", "type") in `code` (default: active).
-- script (1.6.0, optional): the writing system itself instead of a language (a name in another script).
function Locale.FontList(kind, code, script)
  local set = Locale.FONTS[script or Locale.ScriptOf(code)] or Locale.FONTS.latin
  if kind == "head" then kind = "hand" end
  return set[kind] or set.body
end

-- 1.6.0: the writing system a text needs when the fonts of the active language do not cover it, else nil.
-- A player name can be Cyrillic, Chinese or Korean on any client; the ornamental Latin fonts show boxes for it.
-- Decided by the lead bytes: D0..D4 Cyrillic (U+0400..U+052F), E3..E9 kana and ideographs (U+3000..U+9FFF),
-- EA B0.. to ED Hangul syllables (U+AC00..U+D7A3). The fonts of a script cover Latin as well, so the whole
-- string changes font. Covered already: the same script; Cyrillic by the latinExt, Chinese and Korean sets.
local COVERS = {
  latin = {}, cyrillic = { cyrillic = true }, latinExt = { cyrillic = true },
  korean = { korean = true, cyrillic = true, cjk = true },
  hans = { cjk = true, cyrillic = true }, hant = { cjk = true, cyrillic = true },
}
function Locale.TextScript(s, code)
  if type(s) ~= "string" or not s:find("[\208-\237]") then return nil end
  local need
  if s:find("\234[\176-\191][\128-\191]") or s:find("[\235\236][\128-\191][\128-\191]")
     or s:find("\237[\128-\158][\128-\191]") then need = "korean"
  elseif s:find("[\227-\233][\128-\191][\128-\191]") then need = "cjk"
  elseif s:find("[\208-\212][\128-\191]") then need = "cyrillic"
  else return nil end
  local active = Locale.ScriptOf(code)
  if (COVERS[active] or COVERS.latin)[need] then return nil end
  if need == "cjk" then return "hans" end
  return need
end

---------------------------------------------------------------------------
-- Measuring (fixed fields): code points, for zhCN/zhTW/koKR in cells (wide = 2)
---------------------------------------------------------------------------
Locale.CELLS = { koKR = true, zhCN = true, zhTW = true }

-- East Asian Wide / Fullwidth ranges (Hangul, CJK, kana, fullwidth forms)
local WIDE = {
  { 0x1100, 0x115F }, { 0x2E80, 0x303E }, { 0x3041, 0x33FF }, { 0x3400, 0x4DBF }, { 0x4E00, 0x9FFF },
  { 0xA000, 0xA4CF }, { 0xA960, 0xA97F }, { 0xAC00, 0xD7A3 }, { 0xF900, 0xFAFF }, { 0xFE30, 0xFE4F },
  { 0xFF00, 0xFF60 }, { 0xFFE0, 0xFFE6 }, { 0x20000, 0x2FFFD }, { 0x30000, 0x3FFFD },
}
local function wide(cp)
  for i = 1, #WIDE do
    local r = WIDE[i]
    if cp < r[1] then return false end
    if cp <= r[2] then return true end
  end
  return false
end

-- Iterates code points of a (valid) UTF-8 string; invalid bytes count as one point each.
local function codepoints(s)
  local i, n = 1, #s
  return function()
    if i > n then return nil end
    local b = s:byte(i)
    local len, cp
    if b < 0x80 then len, cp = 1, b
    elseif b >= 0xF0 and b < 0xF8 then len, cp = 4, b - 0xF0
    elseif b >= 0xE0 then len, cp = 3, b - 0xE0
    elseif b >= 0xC0 then len, cp = 2, b - 0xC0
    else len, cp = 1, b end
    if len > 1 then
      for k = 1, len - 1 do
        local c = s:byte(i + k)
        if not c or c < 0x80 or c > 0xBF then len, cp = 1, b; break end
        cp = cp * 64 + (c - 0x80)
      end
    end
    i = i + len
    return cp
  end
end
Locale.Codepoints = codepoints

-- Visible text: color codes and placeholders out ({name} counts as `ph` cells, default 3; a plural
-- {count|a|b} counts as its longest form).
local function visible(s)
  return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function Locale.Measure(s, code, ph)
  if type(s) ~= "string" then return 0 end
  ph = ph or 3
  local cells = Locale.CELLS[code] == true
  local function count(t)
    local w = 0
    for cp in codepoints(t) do
      w = w + ((cells and wide(cp)) and 2 or 1)
    end
    return w
  end
  local extra = 0
  local plain = visible(s):gsub("{([^{}]*)}", function(inner)
    local name, rest = inner:match("^([%a_][%w_]*)(.*)$")
    if name and rest == "" then
      extra = extra + ph
    elseif name and rest:sub(1, 1) == "|" then
      local best = 0
      for f in (rest:sub(2) .. "|"):gmatch("([^|]*)|") do
        local w = count(f)
        if w > best then best = w end
      end
      extra = extra + best
    else
      return nil
    end
    return ""
  end)
  return count(plain) + extra
end

---------------------------------------------------------------------------
-- Formatter: named placeholders {name}, plural {count|one|other}
-- Every text is parsed once; the parts list is kept (cache by text). A text without
-- placeholders is cached as `true` and returned as it is.
---------------------------------------------------------------------------
local cache, cached = {}, 0
local CACHE_MAX = 2000      -- only a safeguard against dynamic strings; DeathNote has a few hundred texts

local function compile(text)
  if not text:find("{", 1, true) then return true end
  local parts, pos = {}, 1
  while true do
    local s, e, inner = text:find("{([^{}]*)}", pos)
    if not s then break end
    if s > pos then parts[#parts + 1] = text:sub(pos, s - 1) end
    local name, rest = inner:match("^([%a_][%w_]*)(.*)$")
    if name and rest == "" then
      parts[#parts + 1] = { name = name }
    elseif name and rest:sub(1, 1) == "|" then
      local forms = {}
      for f in (rest:sub(2) .. "|"):gmatch("([^|]*)|") do forms[#forms + 1] = f end
      parts[#parts + 1] = { name = name, forms = forms }
    else
      parts[#parts + 1] = text:sub(s, e)     -- not a placeholder: keep literally
    end
    pos = e + 1
  end
  if pos <= #text then parts[#parts + 1] = text:sub(pos) end
  if #parts == 1 and type(parts[1]) == "string" then return true end
  return parts
end
Locale.Compile = compile

local buf = {}
local depth = 0

-- Locale.F(text, args[, code]) -> string. args: { name = "Grimm Bart", count = 3 }.
-- Missing or secret values show "?". code only for tests (plural rule of another language).
function Locale.F(text, args, code)
  if type(text) ~= "string" then return "" end
  local parts = cache[text]
  if parts == nil then
    parts = compile(text)
    if cached >= CACHE_MAX then cache, cached = {}, 0 end
    cache[text] = parts
    cached = cached + 1
  end
  if parts == true then return text end
  local rule = ruleOf(code or Locale.code or Locale.DEFAULT).fn
  local out = buf
  depth = depth + 1
  if depth > 1 then out = {} end       -- re-entered through a __tostring: own buffer
  local n = 0
  for i = 1, #parts do
    local p = parts[i]
    local v
    if type(p) == "string" then
      v = p
    else
      local a = args and args[p.name]
      if a == nil or secret(a) then
        v = p.forms and p.forms[#p.forms] or "?"
      elseif p.forms then
        local num = tonumber(a)
        if num and num == num then
          if num < 0 then num = -num end
          v = p.forms[rule(num)] or p.forms[#p.forms]
        else
          v = p.forms[#p.forms]
        end
      else
        v = tostring(a)
      end
    end
    n = n + 1
    out[n] = v
  end
  local s = table.concat(out, "", 1, n)
  depth = depth - 1
  return s
end
ns.F = Locale.F

function Locale.CacheSize() return cached end

---------------------------------------------------------------------------
-- The text table and the builders
---------------------------------------------------------------------------
local L = {}
ns.L = L
Locale.missing = {}     -- key -> true: asked for after activation, but no language has it
Locale.early = {}       -- key -> true: asked for before activation (file scope, a bug)
setmetatable(L, { __index = function(_, k)
  if Locale.code then Locale.missing[k] = true else Locale.early[k] = true end
  return tostring(k)
end })

local registry = {}     -- code -> builder; nil after activation

-- True while the language file should register its builder (before activation, known code).
function Locale.Wants(code)
  return registry ~= nil and KNOWN[code] == true
end

function Locale.Register(code, fn)
  if registry == nil or not KNOWN[code] or type(fn) ~= "function" then return false end
  registry[code] = fn
  return true
end

function Locale.Registered(code) return registry ~= nil and registry[code] ~= nil end

local function report(err)
  local geh = global("geterrorhandler")
  local eh = type(geh) == "function" and geh()
  if eh then pcall(eh, err) end
end

-- The language's own table, without fallback (tests, statistics). nil, err when the builder fails.
function Locale.Raw(code)
  local fn = registry and registry[code]
  if not fn then return nil, "not registered" end
  local t = {}
  local ok, err = pcall(fn, t)
  if not ok then return nil, err end
  return t
end

local function wipe(t) for k in pairs(t) do t[k] = nil end return t end

---------------------------------------------------------------------------
-- Theme words (1.3.0): a theme may set its own SHOW words (titles, tabs, page heads, stamps, alarm titles, the
-- welcome, the currency of the book's value). Control words (buttons, menus, switches, commands) never change,
-- so every button keeps its name in every theme. A file Locales\Themes\<id>.lua registers one builder per
-- language: Locale.RegisterWords("<id>", "deDE", function(T) T.TAB_WANTED = "..." end).
-- A word the theme lacks in a language keeps the base word OF THAT LANGUAGE (never the theme's English word).
---------------------------------------------------------------------------
Locale.THEME_KEYS = {
  BOOK_TITLE = true, POSTER_HEAD = true, POSTER_DOA = true, POSTER_BOUNTY = true,
  POSTER_BOOK_VALUE = true,   -- 1.7.0 claim: the word over the book's own value (the bounty word is only for posted ones)
  TAB_WANTED = true, TAB_DEATHLOG = true, TAB_GUILD = true, TAB_GUILD_FRIENDS = true, TAB_RECORD = true,
  TAB_BOUNTY = true,   -- 1.9.0 bounty: the Privateer's Ledger calls Wanted "bounties" already; its own word here
  TAB_REACH = true,    -- 2.0.0 reach
  AV_BOARD = true,     -- 2.0.0 reach: the head of the board of the avengers
  HEAD_RULES = true, HEAD_HELP = true,
  STAMP_NR1 = true, STAMP_GUILD_NR1 = true, STAMP_REVENGE = true, STAMP_PARDONED = true, STAMP_HUNT = true,
  STAMP_QUITT = true, STAMP_OVERPAID = true,
  STAMP_NR1_DOWN = true,   -- 1.3.0: the stamp of the milestone "rank 1 paid back" (Humor.lua), after the top title
  POSTER_HUNTLIST = true, BANNER_HUNT = true, BANNER_NEW = true, BANNER_REVENGE = true,
  ALERT_SIGHTED = true, ALERT_SIGHTED_NR1 = true, ALERT_TITLE_GUILD = true, ALERT_TITLE_FRIENDS = true,
  ALERT_TITLE_HUNT = true, ALERT_TITLE_VICTIM = true,   -- 1.3.0: the head of the victim alarm (Alert.lua)
  BOUNTY_GOLD = true, BOUNTY_SILVER = true,
  WELCOME = true, EMPTY_WANTED_HEAD = true, EMPTY_WANTED_SUB = true, EMPTY_JOURNAL_HEAD = true, EMPTY_JOURNAL_SUB = true,
  FATE_STAMP = true,   -- 1.6.0 design: the stamp on the cause that killed you most often follows the cover's stamps
}

local words = {}        -- theme -> code -> builder; nil after activation

function Locale.RegisterWords(theme, code, fn)
  if words == nil or type(theme) ~= "string" or not KNOWN[code] or type(fn) ~= "function" then return false end
  words[theme] = words[theme] or {}
  words[theme][code] = fn
  return true
end

-- The theme's own words in `code`, without fallback (tests). nil, err when there are none or the builder fails.
function Locale.RawWords(theme, code)
  local fn = words and words[theme] and words[theme][code]
  if not fn then return nil, "not registered" end
  local t = {}
  local ok, err = pcall(fn, t)
  if not ok then return nil, err end
  return t
end

-- Lays the words of `theme` in `code` over `into` (show keys only, only keys English has, no empty text).
-- Returns the number of words taken.
-- 1.5.0 fixer: also returns the plain words it replaced (key -> the language's own word), so what goes into a chat or
-- the Discord block can use the neutral words of the base theme (Locale.Plain)
function Locale.ApplyWords(theme, code, into)
  local plain = {}
  if not theme then return 0, plain end
  local t, err = Locale.RawWords(theme, code)
  if not t then
    if err ~= "not registered" then report("DeathNote Locale " .. tostring(theme) .. " " .. tostring(code) .. ": " .. tostring(err)) end
    return 0, plain
  end
  local n = 0
  for k, v in pairs(t) do
    if Locale.THEME_KEYS[k] and rawget(into, k) ~= nil and type(v) == "string" and v ~= "" then
      plain[k] = rawget(into, k)
      into[k] = v; n = n + 1
    end
  end
  return n, plain
end

-- 1.5.0 fixer: the word of `key` in the active language without the theme's words (chat lines, the Discord block:
-- readers without the addon or with another cover read the plain word); any other key as ns.L has it
Locale.plainWords = {}
function Locale.Plain(key)
  local v = Locale.plainWords[key]
  if v ~= nil then return v end
  return L[key]
end

-- 1.3.0: the names a player may type for a theme (/dn theme <name>): its name and its book title, in the active
-- language and in English, lower case. Gathered while the builders are there (a few short strings, kept after them).
Locale.themeNames = {}
-- 1.8.0 fixer (F7): lower case beyond ASCII, as the search of the book folds (UI.lua OV.Fold): the two-byte capitals
-- of Latin-1 (À..Þ), Latin Extended-A (Ā..Ž) and Cyrillic (Ѐ..Я), and the Turkish dotted İ as i, so a name typed
-- in capitals or in small letters finds the cover ("старый пергамент", "ESKİ PARŞÖMEN"). Built once.
local FOLD
function Locale.Fold(s)
  if type(s) ~= "string" then return "" end
  s = s:lower()
  if not s:find("[\195-\208]") then return s end
  if not FOLD then
    FOLD = {}
    local function u8(cp) return string.char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64) end
    for cp = 0xC0, 0xDE do if cp ~= 0xD7 then FOLD[u8(cp)] = u8(cp + 32) end end
    for cp = 0x100, 0x17E do
      local up = (cp <= 0x137 and cp % 2 == 0) or (cp >= 0x139 and cp <= 0x148 and cp % 2 == 1)
        or (cp >= 0x14A and cp <= 0x177 and cp % 2 == 0) or (cp >= 0x179 and cp % 2 == 1)
      if up then FOLD[u8(cp)] = u8(cp + 1) end
    end
    FOLD[u8(0x130)] = "i"
    for cp = 0x400, 0x40F do FOLD[u8(cp)] = u8(cp + 80) end
    for cp = 0x410, 0x42F do FOLD[u8(cp)] = u8(cp + 32) end
  end
  return (s:gsub("[\195-\208][\128-\191]", FOLD))
end
local function lowerName(s)
  if type(s) ~= "string" then return nil end
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then return nil end
  return Locale.Fold(s)
end
local function gatherThemeNames(code, en, base)
  local T = ns.Theme
  if not (T and T.List and T.Get) then return end
  local out = {}
  for _, id in ipairs(T.List()) do
    local d = T.Get(id)
    local list, seen = {}, {}
    local function add(s)
      s = lowerName(s)
      if s and not seen[s] then seen[s] = true; list[#list + 1] = s end
    end
    local key = d and d.nameKey
    if type(key) == "string" then add(rawget(base, key)); add(en[key]) end
    local wid = T.Words and T.Words(id)
    if wid then
      for _, c in ipairs({ code, Locale.DEFAULT }) do
        local w = Locale.RawWords(wid, c)
        if w then add(w.BOOK_TITLE) end
      end
    elseif id == T.BASE then
      add(rawget(base, "BOOK_TITLE")); add(en.BOOK_TITLE)
      add("DeathNote")   -- 1.5.0: the title before the rename still names the black book (/dn theme deathnote)
    end
    out[id] = list
  end
  Locale.themeNames = out
end

-- Builds English plus the overlay of `code` into `into` (default a new table); 1.3.0: plus the words of `theme`.
-- Returns into, own (keys the language itself delivered), total (English keys), extra (unknown keys).
function Locale.Build(code, into, theme)
  into = wipe(into or {})
  local en, err = Locale.Raw(Locale.DEFAULT)
  -- 1.2.0: without English the chosen language stands in (below); reported only when nothing is there
  if not en then
    if code == Locale.DEFAULT or not Locale.Raw(code) then report("DeathNote Locale enUS: " .. tostring(err)) end
    en = {}
  end
  local total = 0
  for k, v in pairs(en) do
    if type(v) == "string" then into[k] = v; total = total + 1 end
  end
  if code == Locale.DEFAULT then
    if into == L then gatherThemeNames(code, en, into) end
    local plain
    Locale.themeWords, plain = Locale.ApplyWords(theme, code, into)
    if into == L then Locale.plainWords = plain end
    return into, total, total, 0
  end
  local own, extra = 0, 0
  local t, err2 = Locale.Raw(code)
  if not t and err2 ~= "not registered" then report("DeathNote Locale " .. tostring(code) .. ": " .. tostring(err2)) end
  -- 1.2.0: English missing or broken (incomplete zip, typo): the chosen language is taken as it is,
  -- else even a complete translation would show key names only
  local noEnglish = true
  for _ in pairs(en) do noEnglish = false; break end
  if t then
    for k, v in pairs(t) do
      if noEnglish and type(k) == "string" and type(v) == "string" and v ~= "" then
        into[k] = v
        own = own + 1
      elseif en[k] == nil then
        extra = extra + 1
      elseif type(v) == "string" and v ~= "" then
        into[k] = v
        own = own + 1
      end
    end
  end
  if into == L then gatherThemeNames(code, en, into) end
  local plain
  Locale.themeWords, plain = Locale.ApplyWords(theme, code, into)
  if into == L then Locale.plainWords = plain end
  return into, own, total, extra
end

local listeners = {}

-- fn(code) runs once after activation (at once, when it already happened). For hot paths: fetch
-- the texts there into locals.
function Locale.OnActivate(fn)
  if type(fn) ~= "function" then return end
  if Locale.code then
    local ok, err = pcall(fn, Locale.code)
    if not ok then report(err) end
    if Locale.held then listeners[#listeners + 1] = fn end   -- 1.3.0: runs again on Locale.Reactivate
    return
  end
  listeners[#listeners + 1] = fn
end

-- Builds the active language into ns.L. choice: nil = the stored one. Runs once (later calls
-- return the active code); a change of language takes a /reload.
function Locale.Activate(choice)
  if Locale.code then return Locale.code end
  if choice == nil then choice = Locale.StoredChoice() end
  local code = Locale.Resolve(choice)
  if not (registry and registry[code]) then code = Locale.DEFAULT end
  -- 1.3.0: the theme first (its words are the third layer; it also fills ns.Look with its look)
  local Theme, theme = ns.Theme, nil
  if Theme and Theme.Activate then
    local ok, id = pcall(Theme.Activate)
    if ok then theme = Theme.Words and Theme.Words(id) or nil else report(id) end
  end
  local _, own, total, extra = Locale.Build(code, L, theme)
  Locale.code = code
  Locale.choice = Locale.Normalize(choice)        -- nil: automatic (the client's language)
  Locale.own, Locale.total, Locale.extra = own, total, extra
  Locale.fallback = own < total      -- some texts are English
  -- 1.3.0: a new installation keeps the builders until the first-start dialog has asked (Start.lua); everybody
  -- else drops them here as before (one function call more at ADDON_LOADED, nothing kept)
  local Start = ns.Start
  local hold = false
  if Start and Start.Fresh then
    local ok, v = pcall(Start.Fresh)
    hold = ok and v == true
  end
  Locale.held = hold
  if not hold then
    registry = nil                   -- the other builders (and their strings) go to the GC
    words = nil                      -- likewise the words of the themes
  end
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i], code)
    if not ok then report(err) end
  end
  if not hold then listeners = {} end
  return code
end

---------------------------------------------------------------------------
-- 1.3.0: the first start. Only while the builders are held (a new installation, until the dialog has asked):
-- the dialog reads the texts of any language (Locale.Text) and may switch the language and the theme once
-- without a /reload (Locale.Reactivate), as long as nothing of the book, the alarm or the notice is built yet.
-- Locale.Release drops the builders, the words of the themes and the listeners (as Activate does for everyone else).
---------------------------------------------------------------------------
-- frames whose look and texts are set when they are built: once one of them exists, a switch needs a /reload
Locale.BUILT_FRAMES = { "DeathNoteFrame", "DeathNoteAlert", "DeathNoteBanner", "DeathNoteFlash" }

function Locale.Held() return Locale.held == true and registry ~= nil end

-- true when something with a look or texts is built already (then only a /reload switches)
function Locale.Built()
  -- Start.lua sets Locale.FrameLookup from the drawing side (in the client the same _G; in tests the UI mock)
  local look = Locale.FrameLookup or global
  for _, name in ipairs(Locale.BUILT_FRAMES) do
    if look(name) ~= nil then return true end
  end
  return false
end

-- A full text table of `code` (English below it, plus the words of `theme`, an id of Theme.Words), or nil when the
-- builders are gone. A new table each call; Locale.themeWords stays the one of the active language.
function Locale.Text(code, theme)
  if not Locale.Held() then return nil end
  code = Locale.Normalize(code) or Locale.DEFAULT
  if not registry[code] then code = Locale.DEFAULT end
  local keep = Locale.themeWords
  local t = Locale.Build(code, {}, theme)
  Locale.themeWords = keep
  return t, code
end

-- Builds the language `choice` (a code or nil = automatic) with the theme `theme` (an id or nil = the stored one)
-- into ns.L again and runs the activation listeners once more. Only while held and while nothing is built.
-- Returns the code, or nil and the reason ("released" or "built").
function Locale.Reactivate(choice, theme)
  if not (Locale.code and Locale.Held()) then return nil, "released" end
  if Locale.Built() then return nil, "built" end
  local code = Locale.Resolve(choice)
  if not registry[code] then code = Locale.DEFAULT end
  local Theme, words = ns.Theme, nil
  if Theme and Theme.Reactivate then
    local ok, id = pcall(Theme.Reactivate, theme)
    if ok then words = Theme.Words and Theme.Words(id) or nil else report(id) end
  end
  local _, own, total, extra = Locale.Build(code, L, words)
  Locale.code = code
  Locale.choice = Locale.Normalize(choice)
  Locale.own, Locale.total, Locale.extra = own, total, extra
  Locale.fallback = own < total
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i], code)
    if not ok then report(err) end
  end
  return code
end

-- The dialog has asked: from now on as for everybody (the builders go to the GC, a switch takes a /reload)
function Locale.Release()
  Locale.held = false
  registry = nil
  words = nil
  listeners = {}
end

-- ADDON_LOADED of this addon: the SavedVariables are there. Own small frame, because Core.lua
-- (ns:RegisterEvent) loads after this file; it unregisters itself after the one event.
do
  local CF = global("CreateFrame")
  if type(CF) == "function" then
    local ok, f = pcall(CF, "Frame")
    if ok and f and pcall(f.RegisterEvent, f, "ADDON_LOADED") then
      Locale.frame = f
      f:SetScript("OnEvent", function(self, event, name)
        if event ~= "ADDON_LOADED" or secret(name) or name ~= ADDON then return end
        pcall(self.UnregisterEvent, self, "ADDON_LOADED")
        self:SetScript("OnEvent", nil)
        Locale.Activate()
      end)
    end
  end
end
