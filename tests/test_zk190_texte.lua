-- 1.9.0 package 3: Unsolved is a view of the Death Log, no tab. In all 21 languages: no text names Unsolved as a place
-- without the Death Log (the notice after a death, the chat line of filed suspicions, the tooltip of "File away old
-- suspicions"); the new view word Deaths is there, short and its own word (not the tab's, not "All" of the foot); the
-- empty view Unsolved says in two sentences what lands there and what you do then; the manual and the news of 1.9.0
-- name the new place (placeholders, so the words follow the language and the cover).
local DIR = ((arg and arg[1]) or "."):gsub("/+$", "")
arg[0] = DIR .. "/tests/test_zk190_texte.lua"
package.path = DIR .. "/tests/?.lua;" .. package.path
local M = require("mock_wow")
local test, ok = M.test, M.ok

local CODES = { "deDE", "enUS", "frFR", "esES", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW", "svSE", "nbNO", "daDK",
  "fiFI", "nlNL", "plPL", "csCZ", "huHU", "hrHR", "ukUA", "trTR" }
local Ls = {}
for _, c in ipairs(CODES) do M.locale = c; Ls[c] = M.Load().L end
M.locale = "deDE"

-- texts that name the place of Unsolved or of Filed away (typed out, not placeholders)
local PLACES = { "BANNER_UNCLEAR_LINE", "FEUD_EXPIRED_CHAT" }
test("Ortsangaben nennen das Todesjournal", function()
  local bad = {}
  for _, c in ipairs(CODES) do
    local L = Ls[c]
    for _, k in ipairs(PLACES) do
      if not L[k]:find(L.TAB_DEATHLOG, 1, true) then bad[#bad + 1] = c .. " " .. k end
    end
    -- the tooltip of the switch names the tab where it names a place (German and English name it)
    if L.OPT_BOOK_EXPIRE_TIP:find(L.TAB_UNSOLVED, 1, true) and not L.OPT_BOOK_EXPIRE_TIP:find(L.TAB_DEATHLOG, 1, true) then
      bad[#bad + 1] = c .. " OPT_BOOK_EXPIRE_TIP"
    end
  end
  ok(#bad == 0, table.concat(bad, ", "))
end)

test("Meldung nach dem Tod: Reiter und Ansicht in der Klammer", function()
  local bad = {}
  for _, c in ipairs(CODES) do
    local L = Ls[c]
    local t = L.BANNER_UNCLEAR_LINE
    local a, b = t:find(L.TAB_DEATHLOG, 1, true), t:find(L.TAB_UNSOLVED, 1, true)
    if not (a and b and a < b) then bad[#bad + 1] = c end
  end
  ok(#bad == 0, table.concat(bad, ", "))
end)

test("Ansichtswort Tode: da, kurz, ein eigenes Wort", function()
  local bad = {}
  for _, c in ipairs(CODES) do
    local L = Ls[c]
    local w = rawget(L, "VIEW_DEATHS")
    local n = w and select(2, w:gsub("[^\128-\191]", "")) or 0
    if not w or n > 13 or w == L.TAB_DEATHLOG or w == L.FATE_VIEW_ALL or w == L.TAB_UNSOLVED or w == L.VIEW_FILED then
      bad[#bad + 1] = c .. " " .. tostring(w)
    end
  end
  ok(#bad == 0, table.concat(bad, ", "))
end)

test("Leere Ansicht Zu klären: zwei Saetze", function()
  local bad = {}
  for _, c in ipairs(CODES) do
    local L = Ls[c]
    local s = rawget(L, "EMPTY_OPEN_SUB")
    local n = s and (select(2, s:gsub("[%.%?!] ", "")) + select(2, s:gsub("[%.!%?]$", "")) + select(2, s:gsub("。", ""))) or 0
    if not s or n ~= 2 then bad[#bad + 1] = c .. " " .. n end
  end
  ok(#bad == 0, table.concat(bad, ", "))
end)

test("Gebrauchsanweisung und Neuigkeit nennen den neuen Ort", function()
  local bad = {}
  for _, c in ipairs(CODES) do
    local L = Ls[c]
    if not (L.MANUAL_UNSOLVED_3:find("{log}", 1, true) and L.MANUAL_UNSOLVED_3:find("{deaths}", 1, true)) then bad[#bad + 1] = c .. " U3" end
    if not (L.MANUAL_UNSOLVED_2:find("{log}", 1, true) and L.MANUAL_UNSOLVED_2:find("{unsolved}", 1, true)) then bad[#bad + 1] = c .. " U2" end
    if not (L.MANUAL_LOG_1:find("{deaths}", 1, true) and L.MANUAL_LOG_1:find("{f_causes}", 1, true)) then bad[#bad + 1] = c .. " L1" end
    if not L.MANUAL_LOG_2:find("{unsolved}", 1, true) then bad[#bad + 1] = c .. " L2" end
    if not (L.CHAT_NEWS_190:find("{unsolved}", 1, true) and L.CHAT_NEWS_190:find("{log}", 1, true)) then bad[#bad + 1] = c .. " news" end
    -- the way in: Unsolved is named together with the Death Log
    local s3 = L.MANUAL_START_3
    if not (s3:find("{log}", 1, true) and s3:find("{unsolved}", 1, true) and s3:find("{log}", 1, true) < s3:find("{unsolved}", 1, true)) then
      bad[#bad + 1] = c .. " S3"
    end
  end
  ok(#bad == 0, table.concat(bad, ", "))
end)

M.done("zk190 texte")
