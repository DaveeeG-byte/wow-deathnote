-- 2.0.0 reach avengers: name, picture and colour of the board per cover on the same places; nothing lies over anything,
-- nothing leaves the book, nothing is cut without its tooltip, in all four covers and all 21 languages with long names;
-- no name of the board is the name of a rank of its cover.   luajit tests/ui/reacha200_platz.lua . [language ...]
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reacha200.lua")
local check = B.check
local langs = {}
for i = 2, #arg do langs[#langs + 1] = arg[i] end
if #langs == 0 then langs = B.LANGS end
local anchors
local heads = {}
for _, theme in ipairs(B.THEMES) do
  for _, lang in ipairs(langs) do
    local W = B.world(theme, lang)
    local ns, L, hu = W.ns, W.L, W.hu
    local Look = ns.Look
    local T = theme .. " " .. lang .. " "
    local F
    local A, S = W.board()
    F = W.frame("DeathNoteFrame")
    B.clean(W, T .. "empty", F)
    W.click(A.me); W.settle(); B.clean(W, T .. "how to get on the board", F)
    W.click(A.spans[2]); hu.asked, hu.sel = nil, nil; ns.UI.Refresh(); W.settle(); B.clean(W, T .. "empty, all time", F)
    W.click(A.spans[1])
    local LONG = "Bartholomaeus Donnerschlag"
    W.gank("Maximilianus Wunderkammer", 10, 5, 3); W.gank(LONG, 10, 5, 3); W.wanted(1); W.pass()
    W.kill("Maximilianus", "Wunderkammer", 1); W.kill("Bartholomaeus", "Donnerschlag", 1)
    local T1 = "W" .. B.Q.word(1) .. " Gesucht"
    for i, tgt in ipairs({ LONG, T1, "Maximilianus Wunderkammer" }) do
      W.catch("Konstantinus Eisenhammer", tgt, { w = 3, rank = 10, path = "r", paid = i == 2, class = "WARLOCK" })
    end
    for i = 1, 8 do W.catch("Rae" .. B.Q.word(i) .. " Langername", LONG, { rank = 8, path = "s" }) end
    local t = W.catch(W.ME, LONG, { w = 0 })
    W.catch(W.ME, T1, {})
    W.thanks("Konstantinus Eisenhammer", LONG, t); W.thanks("Bartholomaeus Wunderkammer", LONG, t)
    W.pass()
    W.click(W.lines()[1]); W.settle()
    check(T .. "all badges of the week", #S.badges >= 4 and S.badges[4]:IsVisible())
    B.clean(W, T .. "board and sheet", F)
    local c = W.catches()
    W.click(c[1].thank); W.settle()
    W.refuse = "busy"; W.click(W.catches()[3].thank); W.settle()
    check(T .. "thanked, refused", W.catches()[1].done:IsVisible() and W.catches()[3].got:IsVisible())
    B.clean(W, T .. "thanked, and one that did not go out", F)
    W.click(A.me); W.settle(); B.clean(W, T .. "mine", F)
    check(T .. "mine: sentence and thanks", S.say:IsVisible() and A.me.sub._text ~= "")
    ns.UI.OpenPanel("help"); W.tick(); W.settle(); B.clean(W, T .. "manual", F); ns.UI.ClosePanel(); W.settle()
    -- the cover: head, picture, tint
    local head = L.AV_BOARD
    heads[lang] = heads[lang] or {}
    heads[lang][theme] = head
    check(T .. "head and picture of the cover", A.head._text == head and A.pic:IsVisible() and A.pic._tex == Look.MEDIA .. theme .. "_board.tga"
      and Look.TINT.board ~= nil and W.Q_same(A.pic._vc, Look.TINT.board), A.head._text)
    for _, p in ipairs({ "r", "e", "j", "s" }) do
      for tier = 1, 10 do
        local n = ns.Ranks.Name(tier, p)
        if n and ns.Locale.Fold(n) == ns.Locale.Fold(head) then check(T .. "no rank is called like the board", false, n) end
      end
    end
    local s = {}
    for _, f in ipairs({ A.pic, A.head, A.list, A.me, A.spans[1], S.photo, S.name, S.page.scroll, W.lines()[1].star }) do
      local l, _, _, top = W.rect(f); local L0, _, _, T0 = W.rect(F)
      s[#s + 1] = ("%.0f/%.0f"):format(l - L0, T0 - top)
    end
    s = table.concat(s, " ")
    anchors = anchors or s
    check(T .. "the same places as everywhere", s == anchors, s .. " / " .. anchors)
    W.sound(T .. "no error")
  end
end
for lang, h in pairs(heads) do
  local seen, twice = {}, nil
  for _, theme in ipairs(B.THEMES) do if seen[h[theme]] then twice = h[theme] end seen[h[theme]] = true end
  check(lang .. ": four covers, four names", twice == nil, twice)
end
B.done("reacha200 platz")
