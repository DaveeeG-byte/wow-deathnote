-- 2.0.0 reach: the page of the rules shows the numbers of Realm.C (changed in the core, changed on the page), the manual's
-- chapter (opened by "?" from the tab), and the words the surface must not use.  luajit tests/ui/reach200_regeln.lua .
local Q = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reach200.lua")
local check = Q.check
local function lines(W) local t = {}; for i, l in ipairs(W.ru.rules.lines) do t[i] = l._text end; return t end
for _, lang in ipairs(Q.LANGS) do
  local W = Q.world("notebook", lang, { join = true })
  local ns, L, C = W.ns, W.L, W.R.C
  W.open()
  W.click(W.ru.area.rules); W.settle()
  local a = lines(W)
  local T = lang .. ": "
  local function has(s, n) return (" " .. s:gsub("%D", " ") .. " "):find(" " .. n .. " ", 1, true) ~= nil end
  check(T .. "seven rules, numbered, nothing open", #a == 7 and a[7]:find("^7%. ") and not table.concat(a):find("[{}]"))
  check(T .. "wanted: 5, 3, 2", has(a[1], 5) and has(a[1], 3) and has(a[1], 2), a[1])
  check(T .. "most wanted: 10, 5, 3", has(a[2], 10) and has(a[2], 5) and has(a[2], 3), a[2])
  check(T .. "14 days", has(a[5], 14), a[5])
  local keep = { C.T1, C.T2, C.WINDOW_DAYS }
  C.T1, C.T2, C.WINDOW_DAYS = { victims = 41, guilds = 31, days = 21 }, { victims = 82, guilds = 72, days = 62 }, 93
  ns.UI.Refresh(); W.tick(); W.settle()
  local b = lines(W)
  check(T .. "the numbers come from the core", has(b[1], 41) and has(b[1], 31) and has(b[1], 21) and has(b[2], 82) and has(b[2], 72) and has(b[2], 62) and has(b[5], 93),
    b[1] .. " / " .. b[2] .. " / " .. b[5])
  C.T1, C.T2, C.WINDOW_DAYS = keep[1], keep[2], keep[3]
  W.click(W.ru.area.rules); W.settle()
  check(T .. "the button closes the page again", not W.ru.rules:IsVisible())

  -- the manual: seventeen chapters (2.0.0 reach bounty: one more for the bounties), "?" opens the one of the tab
  local F = W.frame("DeathNoteFrame")
  W.click(F.help); W.settle()
  local Hp, M = W.RP().help, ns.UI.Manual(true)
  local ch
  for _, c in ipairs(M.chapters) do if c.id == "reach" then ch = c end end
  check(T .. "manual: its chapter, opened by ?", #M.chapters == 17 and ch and Hp:IsVisible() and Hp.head.full == ch.title, Hp.head.full)
  local all = ch.title
  for _, p in ipairs(ch.paras) do all = all .. " " .. p[1] .. " " .. p[2] end
  check(T .. "manual: no placeholder open, the tab's word in it", not all:find("[{}]") and all:find(L.TAB_REACH, 1, true) ~= nil)

  -- the rules of the manual's other chapters: at most 150 words, three sentences a paragraph
  local words, long = 0, false
  for _, p in ipairs(ch.paras) do
    for _ in p[2]:gmatch("%S+") do words = words + 1 end
    if select(2, (p[2] .. " "):gsub("[%.!%?] ", "")) > 3 then long = true end
  end
  check(T .. "manual: short", words <= 150 and not long, words)

  -- words: never the realm, never what sounds like a report to the game
  local bad = {}
  for k, v in pairs(L) do
    if type(v) == "string" and (tostring(k):find("REACH", 1, true) or tostring(k):find("^REALM_")) then
      local s = v:lower()
      for _, w in ipairs({ "realm", "toxi", "toxisch", "server", "report him", "quorum", "channel", "kanal ", "prefix", "präfix", "manipulation" }) do
        if s:find(w, 1, true) then bad[#bad + 1] = k .. ": " .. w end
      end
    end
  end
  check(T .. "words", #bad == 0, table.concat(bad, ", "))
end
Q.done("reach200 regeln")
