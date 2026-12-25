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
  check(T .. "twelve rules, numbered, nothing open", #a == 12 and a[12]:find("^12%. ") and not table.concat(a):find("[{}]"))
  check(T .. "wanted: 5, 3, 2", has(a[1], 5) and has(a[1], 3) and has(a[1], 2), a[1])
  check(T .. "most wanted: 10, 5, 3", has(a[2], 10) and has(a[2], 5) and has(a[2], 3), a[2])
  check(T .. "14 days", has(a[7], 14), a[7])
  check(T .. "level 10", has(a[5], 10), a[5])
  check(T .. "heard on 2 days", has(a[6], 2), a[6])
  check(T .. "points 1 and 2", has(a[8], 1) and has(a[8], 2), a[8])
  check(T .. "bounty: 3 at a time, 7 days", has(a[9], 3) and has(a[9], 7), a[9])
  check(T .. "gold: 7 days, 7 days, 3 shooters", has(a[10], 7) and has(a[10], 3), a[10])
  local keep = { C.T1, C.T2, C.WINDOW_DAYS }
  local names = { "MIN_VICTIM_LEVEL", "BOUNTY_DAYS", "BOUNTY_OPEN_MAX", "DEBT_BLOCK_DAYS", "UNPAID_SHOOTERS" }
  local old = { C.HONOR.POINTS, C.BOUNTY.UNPAID_DAYS }
  for i, k in ipairs(names) do old[k] = C[k]; C[k] = 100 + i end
  C.HONOR.POINTS, C.BOUNTY.UNPAID_DAYS = { 111, 112 }, 113
  C.T1, C.T2, C.WINDOW_DAYS = { victims = 41, guilds = 31, days = 21 }, { victims = 82, guilds = 72, days = 62 }, 93
  ns.UI.Refresh(); W.tick(); W.settle()
  local b = lines(W)
  check(T .. "the numbers come from the core", has(b[1], 41) and has(b[1], 31) and has(b[1], 21) and has(b[2], 82) and has(b[2], 72) and has(b[2], 62) and has(b[7], 93),
    b[1] .. " / " .. b[2] .. " / " .. b[7])
  check(T .. "the other numbers too", has(b[5], 101) and has(b[6], 21) and has(b[8], 111) and has(b[8], 112) and has(b[9], 102)
    and has(b[9], 103) and has(b[10], 104) and has(b[10], 113) and has(b[10], 105), table.concat(b, " / ", 5, 10))
  do      -- the manual takes the same sentences
    local said = {}
    for _, c in ipairs(ns.UI.Manual(true).chapters) do for _, p in ipairs(c.paras) do said[#said + 1] = p[2] end end
    said = table.concat(said, " ")
    local miss = {}
    for _, i in ipairs({ 1, 2, 4, 5, 6, 7, 8, 9, 10 }) do
      if not said:find((b[i]:gsub("^%d+%. ", "")), 1, true) then miss[#miss + 1] = i end
    end
    check(T .. "the manual says the same with the same numbers", #miss == 0, table.concat(miss, ", "))
  end
  for _, k in ipairs(names) do C[k] = old[k] end
  C.HONOR.POINTS, C.BOUNTY.UNPAID_DAYS = old[1], old[2]
  C.T1, C.T2, C.WINDOW_DAYS = keep[1], keep[2], keep[3]
  W.click(W.ru.area.rules); W.settle()
  check(T .. "the button closes the page again", not W.ru.rules:IsVisible())

  -- the manual: eighteen chapters (three of the tab: the list, who is wanted, the bounties), "?" opens the one of the tab
  local F = W.frame("DeathNoteFrame")
  W.click(F.help); W.settle()
  local Hp, M = W.RP().help, ns.UI.Manual(true)
  local ch
  for _, c in ipairs(M.chapters) do if c.id == "reach" then ch = c end end
  check(T .. "manual: its chapter, opened by ?", #M.chapters == 18 and ch and Hp:IsVisible() and Hp.head.full == ch.title, Hp.head.full)
  local all = ch.title
  for _, p in ipairs(ch.paras) do all = all .. " " .. p[1] .. " " .. p[2] end
  check(T .. "manual: no placeholder open, the tab's word in it", not all:find("[{}]") and all:find(L.TAB_REACH, 1, true) ~= nil)

  -- the rules of the manual's other chapters: at most 150 words, three sentences a paragraph, no placeholder left
  local seen = {}
  for _, c in ipairs(M.chapters) do
    if c.id:find("^reach") then
      seen[c.id] = true
      local words, long, open = 0, false, c.title:find("[{}]")
      for _, p in ipairs(c.paras) do
        for _ in p[2]:gmatch("%S+") do words = words + 1 end
        if select(2, (p[2] .. " "):gsub("[%.!%?] ", "")) > 3 then long = true end
        open = open or (p[1] .. p[2]):find("[{}]") or p[1] == "" or p[2] == ""
      end
      check(T .. "manual " .. c.id .. ": short, nothing open", words <= 150 and not long and not open, words)
    end
  end
  check(T .. "manual: the three chapters", seen.reach and seen.reachr and seen.reachb)
  -- "?" from the page of the rules: the chapter with the same sentences
  ns.UI.ClosePanel(); ns.UI.SetFilter("reach"); W.settle()
  W.click(W.ru.area.rules); W.settle(); W.click(F.help); W.settle()
  check(T .. "? from the rules opens Who is wanted", Hp:IsVisible() and Hp.head.full == L.MANUAL_REACHR_TITLE, Hp.head.full)
  -- each of the three pages lies clean: nothing over anything, nothing cut
  for i, c in ipairs(M.chapters) do
    if c.id:find("^reach") then ns.UI.Kit.GF.ShowManual(i); W.settle(); Q.clean(W, T .. "manual " .. c.id, F) end
  end

  -- words: never the realm, never what sounds like a report to the game
  local bad = {}
  for k, v in pairs(L) do
    if type(v) == "string" and (tostring(k):find("REACH", 1, true) or tostring(k):find("^REALM_") or tostring(k):find("^AV_") or k == "CHAT_NEWS_200") then
      local s = v:lower()
      for _, w in ipairs({ "realm", "toxi", "toxisch", "server", "report him", "quorum", "channel", "kanal ", "prefix", "präfix", "manipulation", "schwelle", "threshold",
        "reports of", "segnalazion", "bildirdik", "the avengers", "신고", "举报", "檢舉", "сервер", "канал", "реалм", "서버", "服务器", "伺服器" }) do
        if s:find(w, 1, true) then bad[#bad + 1] = k .. ": " .. w end
      end
    end
  end
  check(T .. "words", #bad == 0, table.concat(bad, ", "))
end
Q.done("reach200 regeln")
