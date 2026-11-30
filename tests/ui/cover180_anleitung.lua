-- 1.8.0 cover: the manual names every registered cover (Theme.List, not a fixed number) by its name in the language
-- of the book, in the paragraph on covers (chapter House Rules), in all 21 languages; the paragraph says no number of
-- covers any more. Usage: luajit tests/ui/cover180_anleitung.lua <project>
local J = dofile((arg[0]:match("^(.*)/") or ".") .. "/_mv164.lua")
local check = J.check

local CODES = { "enUS", "deDE", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
-- number words for three and four in the 21 languages (the paragraph of 1.7.1 began with "three covers")
local NUMBERS = { "three", "four", "drei", "vier", "trois", "quatre", "tres", "cuatro", "tre", "quattro", "três", "quatro",
  "три", "четыре", "셋", "넷", "三", "四", "fyra", "fire", "kolme", "neljä", "drie", "trzy", "cztery", "tři", "čtyři",
  "három", "négy", "tri", "četiri", "чотири", "üç", "dört" }

for _, code in ipairs(CODES) do
  local W = J.world(code, { db = { version = 5, settings = { welcomed = true, firstRun = "done", news180 = true },
    enemies = {}, deaths = {} } })
  local ns, L = W.ns, W.ns.L
  local M = ns.UI.Manual(true)
  local para
  for i, c in ipairs(ns.UI.MANUAL_DATA.chapters) do
    if c.id == "rules" then
      for p, k in ipairs(c.paras) do if k[2] == "MANUAL_RULES_4" then para = M.chapters[i].paras[p][2] end end
    end
  end
  check(code .. ": Absatz zu den Einbaenden gefunden", para ~= nil)
  para = para or ""
  local list = ns.Theme.List()
  check(code .. ": vier Einbaende registriert", #list == 4, #list)
  for _, id in ipairs(list) do
    local name = L[ns.Theme.Get(id).nameKey]
    check(code .. ": nennt " .. id .. " (" .. tostring(name) .. ")", type(name) == "string" and para:find(name, 1, true) ~= nil, para)
  end
  local low = para:lower()
  local hit = {}
  for _, w in ipairs(NUMBERS) do
    -- a whole word (CJK: the sign directly before the word for cover)
    local pat = "%f[%w\128-\255]" .. w:gsub("%p", "%%%0") .. "%f[^%w\128-\255]"
    if low:find(pat) or ((code == "zhCN" or code == "zhTW") and low:find(w .. "种", 1, true)) then hit[#hit + 1] = w end
  end
  check(code .. ": keine Zahl der Einbaende im Absatz", #hit == 0, table.concat(hit, ","))
  check(code .. ": keine Fehler", W.errors() == 0)
end

-- the check follows the registry: a fifth cover without a name in the paragraph is found (the proof of the test)
do
  local W = J.world("deDE", { db = { version = 5, settings = { welcomed = true, firstRun = "done", news180 = true },
    enemies = {}, deaths = {} } })
  local ns = W.ns
  ns.Theme.Register("fuenfter", { order = 5, nameKey = "THEME_FUENFTER" })
  rawset(ns.L, "THEME_FUENFTER", "Der fünfte Einband")
  local M = ns.UI.Manual(true)
  local all = {}
  for _, ch in ipairs(M.chapters) do for _, p in ipairs(ch.paras) do all[#all + 1] = p[2] end end
  local text = table.concat(all, " ")
  local missing = 0
  for _, id in ipairs(ns.Theme.List()) do
    if not text:find(ns.L[ns.Theme.Get(id).nameKey], 1, true) then missing = missing + 1 end
  end
  check("ein fuenfter Einband ohne Namen im Absatz wird gefunden", #ns.Theme.List() == 5 and missing == 1, missing)
end
J.done("cover180 anleitung")
