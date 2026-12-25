-- 2.0.0 reach avengers: the board: this week and all time, the first three set apart, my own line inside and outside of
-- the list, the rolling, the empty page with its way to Wanted, the switch off.
--   luajit tests/ui/reacha200_tafel.lua .
local B = dofile((arg[0]:match("^(.*)/") or ".") .. "/_reacha200.lua")
local check = B.check
local W = B.world("notebook", "deDE")
local ns, L, hu = W.ns, W.L, W.hu
W.most(1); W.wanted(3); W.pass()
local MOST, T1, T2, T3 = "M" .. B.Q.word(1) .. " Meist", "W" .. B.Q.word(1) .. " Gesucht", "W" .. B.Q.word(2) .. " Gesucht", "W" .. B.Q.word(3) .. " Gesucht"

-- nobody yet
local A, S = W.board()
local X = W.RP().empty
check("empty: its page, no sheet, no row", X:IsVisible() and X.big._text == L.EMPTY_AVENGERS_HEAD and X.small._text == L.EMPTY_AVENGERS_SUB and not S:IsVisible() and #W.lines() == 0)
check("empty: my line stands, without a catch", A.me:IsVisible() and A.me.text._text == L.AV_YOU .. " · " .. L.AV_YOU_NONE, A.me.text._text)
check("empty: the button names Wanted", X.step:IsVisible() and X.step.text._text == L.REACH_V_WANTED)
W.click(A.me); W.settle()
check("empty: my line opens my sheet, it says how to get on the board", S:IsVisible() and S.say:IsVisible() and S.say._text:find(L.REACH_V_WANTED, 1, true) ~= nil and S.say._text:find("Zeuge", 1, true) ~= nil, S.say._text)
W.click(A.spans[2]); W.settle(); hu.asked = nil; hu.sel = nil; ns.UI.Refresh(); W.settle()
check("empty, all time: its own sentence", X:IsVisible() and X.big._text == L.EMPTY_AVENGERSALL_HEAD, X.big._text)
W.click(A.spans[1]); W.settle()
W.click(X.step); W.settle()
check("the button leads to Wanted", W.ru.view == "wanted" and not A:IsVisible() and W.ru.area.list:IsVisible())

-- the board
W.catch("Anna Berg", MOST, { rank = 6, path = "e", class = "MAGE" })
W.catch("Anna Berg", T1, { w = 2, rank = 6, path = "e", class = "MAGE" })
W.catch("Bert Tal", T1, {})
W.catch("Cora See", T2, {})
W.catch("Dora Feld", T3, { rank = 2 })
W.catch("Dora Feld", MOST, { w = 0, rank = 2 })
A, S = W.board()
local r = W.lines()
check("four rows, the most points first", #r == 4 and r[1].name._text == "Anna Berg" and r[1].rank._text == "1.", #r)
check("a row: catches, title by the ranks of the rap sheet, points", r[1].sub._text:find("2 Fänge", 1, true) and r[1].mark._text == "3 Punkte", tostring(r[1].sub._text) .. " / " .. tostring(r[1].mark._text))
local bert
for _, x in ipairs(r) do if x.name._text == "Dora Feld" then bert = x end end
check("an unconfirmed catch of somebody else does not count", bert and bert.sub._text:find("1 Fang", 1, true) ~= nil and bert.mark._text == "1 Punkt", bert and bert.sub._text)
check("the title is a name of Ranks.lua", bert.sub._text:find(ns.Ranks.Name(2, nil), 1, true) ~= nil and r[1].sub._text:find(ns.Ranks.Name(6, "e"), 1, true) ~= nil, bert.sub._text .. " / " .. r[1].sub._text)
check("the first three: star and band, the fourth neither", r[1].star:IsVisible() and r[3].star:IsVisible() and r[1].band:IsVisible() and not r[4].star:IsVisible() and not r[4].band:IsVisible())
check("the first one's sheet stands", S:IsVisible() and S.name._text == "Anna Berg" and r[1].under:IsVisible() and S.sum._text == "Platz 1 · 2 Fänge · 3 Punkte", S.sum._text)
check("the view word carries no number", (function() for _, b in ipairs(W.ru.area.views) do if b.view == "avengers" then return b.text._text == L.REACH_V_AVENGERS end end end)())
W.click(r[3]); W.settle()
check("a click: his sheet, his underline", S.name._text == r[3].item.name and r[3].under:IsVisible() and not r[1].under:IsVisible())

-- me: outside of the list
check("not in the list: my line says so", A.me.text._text == L.AV_YOU .. " · " .. L.AV_YOU_NONE)
W.catch(W.ME, T2, { w = 0 }); W.pass()
check("an unconfirmed one: not on the board, but on my line", #W.lines() == 4 and A.me:IsVisible() and A.me.sub._text == "1 noch ohne Zeugen", A.me.sub._text)
W.catch(W.ME, MOST, {}); W.catch(W.ME, T1, {}); W.pass()
r = W.lines()
local mine
for _, x in ipairs(r) do if x.item.me then mine = x end end
check("in the list: my row says it is me", mine and mine.name._text:find("(du)", 1, true) ~= nil, mine and mine.name._text)
check("in the list: my line has the place, too", A.me:IsVisible() and A.me.text._text:find(L.AV_YOU .. " · Platz " .. mine.item.place, 1, true) == 1, A.me.text._text)

-- week and all time
W.tick(8 * 86400); W.pass()
W.gank(T3, 5, 3, 1); W.pass()
W.catch("Emil Neu", T3, {}); W.pass()
r = W.lines()
check("this week: only the last seven days", #r == 1 and r[1].name._text == "Emil Neu", #r)
W.click(A.spans[2]); W.settle()
r = W.lines()
check("all time: everybody again", #r == 6 and r[1].item.catches == 2 and A.spans[2].mark:IsShown() and not A.spans[1].mark:IsShown(), #r)
W.click(A.spans[1]); W.settle()
check("back: one row", #W.lines() == 1)

-- more than fit
for i = 1, 12 do W.catch("Rae" .. B.Q.word(i) .. " Cher", T3, {}) end
W.pass()
r = W.lines()
check("thirteen: seven rows and a bar", #r == 7 and A.scroll:IsVisible())
A.list._scripts.OnMouseWheel(A.list, -20); W.settle()
r = W.lines()
check("the wheel: to the last one, not beyond", r[7].item.place == 13 and r[1].item.place == 7 and not r[1].star:IsVisible(), r[7].item.place)
check("my line stands all the time", A.me:IsVisible())
W.sound()

-- the switch off: nothing of it is there
local Off = B.Q.world("harbor", "deDE", { off = true })
Off.ns:Fire("TOGGLE_UI"); Off.tick(); Off.settle()
Off.ns:Fire("REALM_HONOR_CHANGED"); Off.ns:Fire("REALM_HONOR_CATCH", { mine = true, fresh = true, key = "A-B", avenger = "C-D" }); Off.tick(); Off.settle()
check("off: no view, no sheet, no photo", Off.ns.RealmHonorUI.sheet == nil and next(Off.ru.hosts) == nil and not (Off.frame("DeathNoteBanner") and Off.frame("DeathNoteBanner").dnCatch))
B.done("reacha200 tafel")
