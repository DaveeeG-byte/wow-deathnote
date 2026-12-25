-- 2.0.0 reach avengers: the sheet of an avenger: badges, catches with what stands behind them, the way to the poster;
-- "thank" only where the catch hit somebody who had killed me, only once; my own sheet: what an unconfirmed catch needs,
-- who thanked me; nothing pops up.   luajit tests/ui/reacha200_blatt.lua .
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reacha200.lua")
local check = B.check
local W = B.world("trade", "deDE")
local ns, L, hu = W.ns, W.L, W.hu
W.most(1); W.wanted(3); W.pass()
local function T(i) return "W" .. B.Q.word(i) .. " Gesucht" end
local MOST = "M" .. B.Q.word(1) .. " Meist"
W.kill("Waaac", "Gesucht", 2)          -- T(2) killed me twice, T(1) never
local KEY1, KEY2 = W.key(T(1)), W.key(T(2))
check("setup: one of them killed me", ns.Store.Get(KEY2) ~= nil and ns.Store.Get(KEY1) == nil, KEY2)

W.catch("Anna Berg", T(1), { w = 2, map = 1434 })
W.catch("Anna Berg", T(2), { w = 1 })
W.catch("Anna Berg", MOST, { w = 0, paid = true })
W.catch("Anna Berg", T(3), { w = 0 })
W.catch("Bert Tal", T(1), {})
local A, S = W.board()
local c = W.catches()
local function row(i, list) for _, r in ipairs(list or W.catches()) do if r.catch.key == W.key(i) then return r end end end
check("three confirmed catches, newest first, the open one of somebody else stays away", #c == 3 and c[1].catch.key == W.key(MOST) and c[3].catch.key == KEY1, #c)
check("witnesses and payment by sign and word", row(T(1)).sub._text:find("2 Zeugen", 1, true) ~= nil and c[1].sub._text:find(L.AV_PAID, 1, true) ~= nil and c[1].sign._tex:find("sign_gold", 1, true) ~= nil
  and c[3].sign._tex:find("sign_done", 1, true) ~= nil and c[1].subFull:find(L.REACH_MOST, 1, true) ~= nil, c[1].subFull)
check("the zone is in the line or its tooltip", c[3].subFull:find("Zone 1434", 1, true) ~= nil, c[3].subFull)
local words = {}
for _, b in ipairs(S.badges) do if b:IsVisible() then words[b.word] = b end end
check("badges: first of the week, Most Wanted, paid, three different ones", words[L.AV_B_FIRST] and words[L.AV_B_MOST] and words[L.AV_B_PAID] and words[L.AV_B_THREE] ~= nil and words[L.AV_B_FIRST].tip == L.AV_B_FIRST_TIP and true or false)
check("every badge has its sign", (function() for _, b in pairs(words) do if not b.sign:IsVisible() or not b.sign._tex then return false end end return next(words) ~= nil end)())

-- thanks
check("thank only at the one who killed me", row(T(2)).thank:IsVisible() and not row(T(1)).thank:IsVisible() and not row(MOST).thank:IsVisible() and row(T(2)).thank.text._text == L.AV_THANK)
W.refuse = "busy"
W.click(row(T(2)).thank); W.settle()
check("not sent: a sentence, the button stays", row(T(2)).got:IsVisible() and row(T(2)).got._text == L.AV_THANK_FAIL and row(T(2)).thank:IsVisible() and #W.sent == 0)
W.refuse = nil
W.click(row(T(2)).thank); W.settle()
check("one click: one message to the avenger, no text of mine", #W.sent == 1 and W.sent[1].kind == "T" and W.sent[1].opt.to == "Anna Berg" and W.sent[1].tbl.name == T(2), #W.sent)
check("then quiet words in the place of the button", not row(T(2)).thank:IsShown() and row(T(2)).done:IsVisible() and row(T(2)).done._text == L.AV_THANKED and not row(T(2)).got:IsShown())
W.click(row(T(2)).thank); W.settle()
check("a second click sends nothing", #W.sent == 1)
W.hu.fail = nil      -- (the click on the hidden button left it)
W.sent[1].opt.done(false, "stale"); W.pass()
check("the channel gives up later: a sentence, the button is back", row(T(2)).thank:IsVisible() and not row(T(2)).done:IsShown() and row(T(2)).got:IsVisible() and row(T(2)).got._text == L.AV_THANK_FAIL)
W.click(row(T(2)).thank); W.settle(); W.sent[2].opt.done(true); W.pass()
check("once more, this time it went out", #W.sent == 2 and row(T(2)).done:IsVisible() and not row(T(2)).thank:IsShown() and not row(T(2)).got:IsShown())

-- the poster of a target
W.click(row(T(2))); W.settle()
check("a click on a wanted target opens his poster", W.ru.view == "wanted" and W.P().enemy:IsVisible() and W.P().enemy.current.key == KEY2)
A, S = W.board()
check("back: the same avenger", S.name._text == "Anna Berg")
ns.Realm.Hide(KEY1, true); ns.UI.Refresh(); W.settle()
check("one I hid for me leads nowhere", row(T(1)).target == nil and row(T(2)).target == KEY2)
ns.Realm.Hide(KEY1, false)

-- mine
local t1 = W.catch(W.ME, T(1), { w = 0 }); W.pass()
W.click(A.me); W.settle()
check("mine: what is missing, in one sentence", S.say:IsVisible() and S.say._text == ns.F(L.AV_OPEN, { count = 1 }) and S.say._text:find("bestätigt", 1, true) ~= nil, S.say._text)
check("mine: the open catch stands there with an empty circle", #W.catches() == 1 and W.catches()[1].sign._tex:find("sign_open", 1, true) ~= nil and W.catches()[1].sub._text:find(L.AV_NOWITNESS, 1, true) ~= nil, W.catches()[1].sub._text)
check("mine: no thanking myself", not W.catches()[1].thank:IsShown())
local shown = W.shown("DeathNoteBanner")
check("thanks from Bert", W.thanks("Bert Tal", T(1), t1)); W.pass()
check("a quiet line on the board and at the catch", A.me.sub._text:find("Bert Tal dankt dir", 1, true) ~= nil and W.catches()[1].got._text == "Bert Tal dankt dir", A.me.sub._text)
check("nothing pops up", W.shown("DeathNoteBanner") == shown and W.said("dankt") == 0)
W.thanks("Cora See", T(1), t1); W.thanks("Dora Feld", T(1), t1); W.pass()
check("several: one line", W.catches()[1].got._text:find("und 2 weitere danken dir", 1, true) ~= nil, W.catches()[1].got._text)
W.H.Hear("W", "Zeuge Spaet", { name = T(1), by = W.ME, t = t1, map = 1434 }, { level = 60 }); W.pass()
check("confirmed: the sentence goes, the tick comes", not S.say:IsShown() and W.catches()[1].sign._tex:find("sign_done", 1, true) ~= nil)

-- a target that is no longer wanted has no name, an old catch is only counted
W.tick(15 * 86400); W.pass()
W.gank(T(2), 5, 3, 2); W.pass()
W.catch("Anna Berg", T(2), {}); W.pass()
W.click(A.spans[2]); W.settle()
for _, r in ipairs(W.lines()) do if r.name._text == "Anna Berg" then W.click(r) end end
W.settle()
local gone, n = 0, 0
for _, r in ipairs(W.catches()) do
  if r.catch.name == nil then gone = gone + 1; if r.name._text ~= L.AV_GONE or r.target then n = n + 1 end end
end
check("no longer wanted: no name, no way", gone > 0 and n == 0, gone)
W.tick(6 * 86400); W.pass(); W.gank(T(3), 3, 3, 1)      -- heard on two days: a day counts only as it is heard
W.tick(86400); W.pass(); W.gank(T(3), 3, 3, 1); W.pass(); W.catch("Anna Berg", T(3), {}); W.pass()
check("older ones: counted under the list", S.older:IsVisible() and S.older._text == ns.F(L.AV_OLDER, { count = 3 }), S.older._text)
W.sound()

-- halves and quarters
check("points: halves in the writing of the language", hu.Points(1.5) == "1,5 Punkte" and hu.Points(0.25) == "0,25 Punkte" and hu.Points(1) == "1 Punkt" and hu.Points(12) == "12 Punkte", hu.Points(1.5))
B.done("reacha200 blatt")
