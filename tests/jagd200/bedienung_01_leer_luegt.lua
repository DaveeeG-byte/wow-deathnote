-- hunt 200 bedienung 01: the empty page of Wanted says "nobody has enough independent victims yet. Quiet around here.
-- Enjoy it." in cases where that is not true: (a) I hid the only wanted player myself (the way back is only in the menu of
-- the word "All"), (b) the book is not connected yet or cannot send. Run: luajit tests/jagd200/bedienung_01_leer_luegt.lua
-- (changed by the fixer: the word on the poster is the short one now, REACH_HIDE)
local D = dofile((debug.getinfo(1, "S").source:sub(2):match("^(.*)/") or ".") .. "/_bed.lua")
local check = D.check

-- (a) hidden by myself
local W = D.B.world("notebook", "deDE", { plain = true })
local L = W.L
W.most(1); W.pass()
W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
local F = W.frame("DeathNoteFrame")
check("setup: one wanted player, his poster lies open", #W.rows() == 1 and W.button(L.REACH_HIDE) ~= nil)
W.press(L.REACH_HIDE); W.settle()
local all = D.texts(W, F)
check("setup: he is hidden, the list is empty", #W.rows() == 0 and W.R.Hidden(W.ns.Util.KeyFor("Maaab", "Meist")))
check("(a) the page does not claim that nobody is wanted", not all:find(L.EMPTY_REACH_HEAD, 1, true), L.EMPTY_REACH_HEAD .. " / " .. L.EMPTY_REACH_SUB)
local back = false
for _, f in ipairs(W.BM.frames) do
  if f.IsVisible and f:IsVisible() and D.under(f, F) and f._kind == "Button" and f.text and type(f.text._text) == "string"
    and (f.text._text:find(L.REACH_F_HIDDEN, 1, true) or f.text._text:find(L.REACH_UNHIDE, 1, true)) then back = true end
end
check("(a) a visible way back to the hidden one (without opening a menu)", back or all:find(L.REACH_F_HIDDEN, 1, true) ~= nil)

-- (b) not connected: the real channel, nobody answers
for _, st in ipairs({ "waiting", "blocked", "full" }) do
  W = D.Q.world("notebook", "deDE", { join = true })
  W.ns.RealmNet = { State = function() return st end, Register = function() end, Mute = function() end, Send = function() return false, "off" end }
  W.ns:Fire("REALM_STATE", st)
  W.ns:Fire("TOGGLE_UI"); W.tick(); W.click(W.tab("reach")); W.settle()
  all = D.texts(W, W.frame("DeathNoteFrame"))
  check("(b) " .. st .. ": the state has its sentence", all:find(W.L[W.ru.SAY[st]], 1, true) ~= nil)
  check("(b) " .. st .. ": the page does not say 'quiet around here' while nothing can be heard",
    not all:find(W.L.EMPTY_REACH_SUB, 1, true) and not all:find(W.L.EMPTY_REACH_HEAD, 1, true), W.L.EMPTY_REACH_HEAD .. " " .. W.L.EMPTY_REACH_SUB)
end
D.done("bedienung 01 leer luegt")
